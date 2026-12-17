EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders
WHERE  status = 'pending'
  AND  created_at >= now() - INTERVAL '30 days';
