SELECT LEFT(regexp_replace(query, '\s+', ' ', 'g'), 60) AS query_preview,
       calls,
       ROUND(total_exec_time::numeric, 2)  AS total_ms,
       ROUND(mean_exec_time::numeric, 2)   AS mean_ms,
       ROUND(stddev_exec_time::numeric, 2) AS stddev_ms,
       shared_blks_hit                     AS blks_hit,
       shared_blks_read AS blks_read, round((shared_blks_hit+shared_blks_read)::numeric/nullif(calls,0),2) AS pages_per_call
FROM   pg_stat_statements
WHERE  dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
  AND  query NOT ILIKE '%pg_stat%'
  AND  query NOT ILIKE '%pg_catalog%'
ORDER  BY total_exec_time DESC
LIMIT  10;
