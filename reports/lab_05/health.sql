SELECT now(),version();
SELECT count(*) FILTER(WHERE backend_type='client backend') AS connections,count(*) FILTER(WHERE state='active') AS active,count(*) FILTER(WHERE state='idle in transaction') AS idle_in_transaction FROM pg_stat_activity;
SHOW max_connections;
SELECT relname,
       seq_scan, idx_scan,
       n_live_tup, n_dead_tup,
       ROUND(n_dead_tup::numeric / NULLIF(n_live_tup + n_dead_tup, 0) * 100, 1) AS dead_pct,
       last_vacuum, last_autovacuum, last_autoanalyze
FROM   pg_stat_user_tables
ORDER  BY relname;
SELECT relname      AS table_name,
       indexrelname AS index_name,
       idx_scan,
       pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM   pg_stat_user_indexes
ORDER  BY idx_scan ASC, pg_relation_size(indexrelid) DESC;
SELECT ROUND((SUM(blks_hit)::numeric
       / NULLIF(SUM(blks_hit) + SUM(blks_read), 0) * 100), 2) AS cache_hit_pct
FROM   pg_stat_database
WHERE  datname = 'eshop';
SHOW config_file;          -- путь к postgresql.conf
SHOW data_directory;       -- каталог данных
SHOW logging_collector;    -- на Windows обычно уже on
SELECT pg_current_logfile();  -- текущий лог-файл (путь относительно data_directory);
                              -- NULL, если logging_collector = off

SHOW log_min_duration_statement; SHOW log_lock_waits;
SELECT pg_sleep(0.7),count(*) FROM orders;