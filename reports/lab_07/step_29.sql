SELECT s.n_live_tup,
       s.n_dead_tup,
       round(50 + 0.2  * c.reltuples) AS threshold_default,
       round(50 + 0.01 * c.reltuples) AS threshold_tuned,
       s.autovacuum_count,
       s.last_autovacuum
FROM   pg_stat_user_tables s
JOIN   pg_class c ON c.oid = s.relid
WHERE  s.relname = 'orders';
