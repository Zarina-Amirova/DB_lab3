\timing on
\echo '=== PARTITION ORDERS BY DATE ==='

-- Шаг 1: Создаем партиционированную таблицу
CREATE TABLE orders_new (
    id UUID DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    status TEXT NOT NULL,
    total_amount NUMERIC(10,2) NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);

-- Шаг 2: Создаем партиции по месяцам
CREATE TABLE orders_2024_01 PARTITION OF orders_new FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE orders_2024_02 PARTITION OF orders_new FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
CREATE TABLE orders_2024_03 PARTITION OF orders_new FOR VALUES FROM ('2024-03-01') TO ('2024-04-01');
CREATE TABLE orders_2024_04 PARTITION OF orders_new FOR VALUES FROM ('2024-04-01') TO ('2024-05-01');
CREATE TABLE orders_2024_05 PARTITION OF orders_new FOR VALUES FROM ('2024-05-01') TO ('2024-06-01');
CREATE TABLE orders_2024_06 PARTITION OF orders_new FOR VALUES FROM ('2024-06-01') TO ('2024-07-01');
CREATE TABLE orders_2024_07 PARTITION OF orders_new FOR VALUES FROM ('2024-07-01') TO ('2024-08-01');
CREATE TABLE orders_2024_08 PARTITION OF orders_new FOR VALUES FROM ('2024-08-01') TO ('2024-09-01');
CREATE TABLE orders_2024_09 PARTITION OF orders_new FOR VALUES FROM ('2024-09-01') TO ('2024-10-01');
CREATE TABLE orders_2024_10 PARTITION OF orders_new FOR VALUES FROM ('2024-10-01') TO ('2024-11-01');
CREATE TABLE orders_2024_11 PARTITION OF orders_new FOR VALUES FROM ('2024-11-01') TO ('2024-12-01');
CREATE TABLE orders_2024_12 PARTITION OF orders_new FOR VALUES FROM ('2024-12-01') TO ('2025-01-01');
CREATE TABLE orders_2025_01 PARTITION OF orders_new FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
CREATE TABLE orders_default PARTITION OF orders_new DEFAULT;

-- Шаг 3: Перенос данных
INSERT INTO orders_new (id, user_id, status, total_amount, created_at)
SELECT id, user_id, status, total_amount, created_at FROM orders;

-- Шаг 4: Создаем индексы
CREATE INDEX idx_orders_new_user_id ON orders_new(user_id);
CREATE INDEX idx_orders_new_status_created ON orders_new(status, created_at);
CREATE INDEX idx_orders_new_created ON orders_new(created_at);

-- Шаг 5: Заменяем таблицы
DROP TABLE orders CASCADE;
ALTER TABLE orders_new RENAME TO orders;

-- Восстанавливаем внешние ключи
ALTER TABLE orders ADD CONSTRAINT orders_user_id_fkey 
    FOREIGN KEY (user_id) REFERENCES users(id);
    
ALTER TABLE order_items ADD CONSTRAINT order_items_order_id_fkey 
    FOREIGN KEY (order_id) REFERENCES orders(id);

-- Обновляем статистику
ANALYZE orders;
ANALYZE order_items;

\echo '=== PARTITIONING COMPLETED ==='

-- Проверка partition pruning
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM orders 
WHERE created_at >= '2024-06-01' 
  AND created_at < '2024-07-01';