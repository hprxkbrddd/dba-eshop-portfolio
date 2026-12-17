SELECT setseed(0.42);   -- одинаковые данные у всех студентов

UPDATE orders o
SET    status = CASE
                    WHEN g.r < 0.02 THEN 'pending'      --  2 %
                    WHEN g.r < 0.05 THEN 'processing'   --  3 %
                    WHEN g.r < 0.10 THEN 'shipped'      --  5 %
                    WHEN g.r < 0.95 THEN 'delivered'    -- 85 %
                    ELSE                 'cancelled'    --  5 %
                END
FROM   (SELECT id, random() AS r FROM orders) AS g
WHERE  g.id = o.id;

VACUUM ANALYZE orders;   -- UPDATE оставил 200 000 мёртвых версий строк; ANALYZE обновляет статистику

SELECT status, count(*) FROM orders GROUP BY status ORDER BY 2 DESC;
