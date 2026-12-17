SELECT c.relname AS index_name,
       i.indisvalid,      -- false = индекс не используется планировщиком
       i.indisready
FROM   pg_index i
JOIN   pg_class c ON c.oid = i.indexrelid
WHERE  i.indrelid = 'order_items'::regclass
ORDER  BY 1;
