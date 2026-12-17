ALTER TABLE orders SET (
    autovacuum_vacuum_scale_factor  = 0.01,   -- 1 % вместо 20 %
    autovacuum_analyze_scale_factor = 0.005   -- 0.5 % вместо 10 %
);

SELECT relname, reloptions FROM pg_class WHERE relname = 'orders';
