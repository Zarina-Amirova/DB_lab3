\timing on
\echo '=== APPLY INDEXES ==='

-- ============================================
-- Индексы для моих запросов из 02_explain_before.sql
-- ============================================

-- Индекс 1: Для Q1 (поиск заказов пользователя с сортировкой по дате)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_orders_user_id_created_at 
ON orders USING BTREE (user_id, created_at DESC);
-- Обоснование: 
-- - Ускоряет Q1: WHERE user_id = ... ORDER BY created_at DESC
-- - Составной B-tree позволяет найти заказы пользователя и сразу получить их в нужном порядке
-- - Без индекса: Seq Scan 100k строк (8.9ms)
-- - С индексом: Index Scan только нужных строк (ожидаем <1ms)

-- Индекс 2: Для Q2 (фильтрация по статусу + диапазону дат)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_orders_status_created_at 
ON orders USING BTREE (status, created_at);
-- Обоснование:
-- - Ускоряет Q2: WHERE status = 'paid' AND created_at BETWEEN ...
-- - Сначала status (равенство), потом created_at (диапазон) - оптимальный порядок
-- - Без индекса: Seq Scan всех 100k строк (8.6ms)
-- - С индексом: Index Scan только ~2000 строк (ожидаем <2ms)

-- Индекс 3: Для Q3 (JOIN и фильтрация по дате)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_orders_created_at_status 
ON orders USING BTREE (created_at, status);
-- Обоснование:
-- - Ускоряет Q3: WHERE created_at >= ... AND created_at < ... AND status IN (...)
-- - Сначала дата (диапазон), потом статус (IN) - оптимально для этого запроса
-- - Помогает быстро отфильтровать заказы за нужный период
-- - Без индекса: Seq Scan 100k, фильтрация 43k строк
-- - С индексом: Index Scan только нужного периода (ожидаем быстрее)

-- Дополнительный индекс для JOIN с order_items (пригодится)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_order_items_order_id 
ON order_items USING BTREE (order_id);
-- Обоснование:
-- - Ускоряет все JOIN между orders и order_items
-- - Стандартный индекс для внешнего ключа

-- Обновляем статистику
ANALYZE orders;
ANALYZE order_items;

\echo '=== INDEXES CREATED ==='