CREATE INDEX idx_orders_created_status ON orders(created_at, status);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders
WHERE  status = 'pending'
  AND  created_at >= now() - INTERVAL '30 days';

DROP INDEX idx_orders_created_status;
