\timing on
\echo '=== BEFORE OPTIMIZATION ==='

SET max_parallel_workers_per_gather = 0;
SET work_mem = '32MB';
ANALYZE;

-- ============================================
-- 3 запроса для диагностики
-- ============================================

\echo '--- Q1: Фильтрация + сортировка (поиск заказов пользователя) ---'
-- Поиск заказов конкретного пользователя (возьмем первого пользователя)
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.id, o.user_id, o.status, o.total_amount, o.created_at
FROM orders o
WHERE o.user_id = (SELECT id FROM users LIMIT 1)
ORDER BY o.created_at DESC
LIMIT 20;

\echo '--- Q2: Фильтрация по статусу + диапазону дат ---'
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.id, o.user_id, o.status, o.total_amount, o.created_at
FROM orders o
WHERE o.status = 'paid'
  AND o.created_at >= '2024-06-01'
  AND o.created_at < '2024-07-01'
ORDER BY o.created_at;

\echo '--- Q3: JOIN + GROUP BY (анализ продаж) ---'
EXPLAIN (ANALYZE, BUFFERS)
SELECT 
    u.id,
    u.name,
    u.email,
    COUNT(DISTINCT o.id) as orders_count,
    SUM(o.total_amount) as total_spent,
    AVG(o.total_amount) as avg_order_value
FROM users u
INNER JOIN orders o ON u.id = o.user_id
WHERE o.created_at >= '2024-01-01'
  AND o.created_at < '2025-01-01'
  AND o.status IN ('paid', 'completed')
GROUP BY u.id, u.name, u.email
ORDER BY total_spent DESC
LIMIT 10;

-- (Опционально) Q4: полный агрегат по периоду, который сложно ускорить индексами
