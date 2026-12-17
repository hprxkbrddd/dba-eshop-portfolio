EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*), sum(quantity) FROM order_items WHERE product_id = 42;
