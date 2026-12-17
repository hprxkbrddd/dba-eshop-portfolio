# Лабораторная №6 — анализ запросов

Дата: 2026-12-17

pg_stat_statements и реальные планы выполнены. Q1 и Q3 агрегируют значительную часть исходных таблиц; Q2 фильтрует pending, но при высокой доле строк Seq Scan может быть дешевле. Селективные фильтры по региону/дате и индексы FK уменьшают объём чтения. Фактические Execution Time и Buffers приведены в планах. Hash Batches > 1 означает разбиение хеш-таблицы из-за нехватки work_mem. pgBadger (опционально) не выполнялся.

## counts.txt

```text
 customers | products | orders | order_items 
-----------+----------+--------+-------------
     20000 |     1000 | 200000 |      600000
(1 row)


```

## extension.txt

```text
        server_started         |    preload_now     
-------------------------------+--------------------
 2026-12-17 07:38:43.912995+00 | pg_stat_statements
(1 row)

CREATE EXTENSION
 count 
-------
   724
(1 row)


```

## top_queries.txt

```text
                        query_preview                         | calls | total_ms | mean_ms | stddev_ms | blks_hit | blks_read | pages_per_call 
--------------------------------------------------------------+-------+----------+---------+-----------+----------+-----------+----------------
 SELECT c.name, COUNT(o.id) AS order_count, SUM(o.total_amoun |     3 |   423.18 |  141.06 |     16.68 |     6024 |         0 |        2008.00
 SELECT p.name, SUM(oi.quantity) AS total_sold FROM products  |     3 |   178.13 |   59.38 |      0.62 |    15138 |         0 |        5046.00
 SELECT * FROM orders WHERE status = $1 ORDER BY created_at   |     3 |   114.20 |   38.07 |      0.48 |     5373 |         0 |        1791.00
(3 rows)


```

## relation_pages.txt

```text
   relname   | pages |  size   
-------------+-------+---------
 order_items |  5000 | 39 MB
 orders      |  1788 | 14 MB
 products    |    10 | 80 kB
 customers   |   217 | 1736 kB
(4 rows)


```

## fk_without_indexes.txt

```text
     tbl     |  fk_column  
-------------+-------------
 order_items | order_id
 orders      | customer_id
 order_items | product_id
(3 rows)


```

## before_indexes.txt

```text
                                                                              QUERY PLAN                                                                               
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Sort  (cost=13824.28..13827.31 rows=1212 width=71) (actual time=53.902..58.196 rows=412.00 loops=1)
   Sort Key: (sum((oi.unit_price * (oi.quantity)::numeric))) DESC
   Sort Method: quicksort  Memory: 52kB
   Buffers: shared hit=7474
   ->  GroupAggregate  (cost=13590.75..13762.21 rows=1212 width=71) (actual time=53.059..57.997 rows=412.00 loops=1)
         Group Key: o.id, c.email
         Buffers: shared hit=7471
         ->  Gather Merge  (cost=13590.75..13731.91 rows=1212 width=49) (actual time=53.044..57.517 rows=1236.00 loops=1)
               Workers Planned: 2
               Workers Launched: 2
               Buffers: shared hit=7471
               ->  Sort  (cost=12590.73..12591.99 rows=505 width=49) (actual time=50.135..50.154 rows=412.00 loops=3)
                     Sort Key: o.id, c.email
                     Sort Method: quicksort  Memory: 52kB
                     Buffers: shared hit=7471
                     Worker 0:  Sort Method: quicksort  Memory: 54kB
                     Worker 1:  Sort Method: quicksort  Memory: 54kB
                     ->  Hash Join  (cost=4385.44..12568.05 rows=505 width=49) (actual time=13.599..49.942 rows=412.00 loops=3)
                           Hash Cond: (o.customer_id = c.id)
                           Buffers: shared hit=7439
                           ->  Parallel Hash Join  (cost=3905.85..12062.11 rows=10035 width=35) (actual time=11.559..47.161 rows=8124.00 loops=3)
                                 Hash Cond: (oi.order_id = o.id)
                                 Buffers: shared hit=6788
                                 ->  Parallel Seq Scan on order_items oi  (cost=0.00..7500.00 rows=250000 width=18) (actual time=0.012..14.537 rows=200000.00 loops=3)
                                       Buffers: shared hit=5000
                                 ->  Parallel Hash  (cost=3846.82..3846.82 rows=4722 width=25) (actual time=11.361..11.362 rows=2708.00 loops=3)
                                       Buckets: 8192  Batches: 1  Memory Usage: 608kB
                                       Buffers: shared hit=1788
                                       ->  Parallel Seq Scan on orders o  (cost=0.00..3846.82 rows=4722 width=25) (actual time=0.014..10.786 rows=2708.00 loops=3)
                                             Filter: (created_at > (now() - '30 days'::interval))
                                             Rows Removed by Filter: 63959
                                             Buffers: shared hit=1788
                           ->  Hash  (cost=467.00..467.00 rows=1007 width=30) (actual time=1.741..1.741 rows=1007.00 loops=3)
                                 Buckets: 1024  Batches: 1  Memory Usage: 71kB
                                 Buffers: shared hit=651
                                 ->  Seq Scan on customers c  (cost=0.00..467.00 rows=1007 width=30) (actual time=0.019..1.572 rows=1007.00 loops=3)
                                       Filter: (region = 'MSK'::text)
                                       Rows Removed by Filter: 18993
                                       Buffers: shared hit=651
 Planning:
   Buffers: shared hit=245
 Planning Time: 1.023 ms
 Execution Time: 58.341 ms
(43 rows)


```

## after_indexes.txt

```text
                                                                             QUERY PLAN                                                                              
---------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Sort  (cost=3969.73..3972.76 rows=1212 width=71) (actual time=17.406..17.427 rows=412.00 loops=1)
   Sort Key: (sum((oi.unit_price * (oi.quantity)::numeric))) DESC
   Sort Method: quicksort  Memory: 52kB
   Buffers: shared hit=4111 read=376
   ->  HashAggregate  (cost=3892.51..3907.66 rows=1212 width=71) (actual time=17.117..17.251 rows=412.00 loops=1)
         Group Key: o.id, c.email
         Batches: 1  Memory Usage: 209kB
         Buffers: shared hit=4108 read=376
         ->  Nested Loop  (cost=409.33..3877.36 rows=1212 width=49) (actual time=1.739..16.338 rows=1236.00 loops=1)
               Buffers: shared hit=4108 read=376
               ->  Hash Join  (cost=408.91..2435.47 rows=404 width=39) (actual time=1.730..8.707 rows=412.00 loops=1)
                     Hash Cond: (o.customer_id = c.id)
                     Buffers: shared hit=1985 read=27
                     ->  Bitmap Heap Scan on orders o  (cost=154.64..2160.13 rows=8028 width=25) (actual time=0.986..7.023 rows=8124.00 loops=1)
                           Recheck Cond: (created_at > (now() - '30 days'::interval))
                           Heap Blocks: exact=1769
                           Buffers: shared hit=1769 read=25
                           ->  Bitmap Index Scan on idx_orders_created_at  (cost=0.00..152.63 rows=8028 width=0) (actual time=0.790..0.790 rows=8124.00 loops=1)
                                 Index Cond: (created_at > (now() - '30 days'::interval))
                                 Index Searches: 1
                                 Buffers: shared read=25
                     ->  Hash  (cost=241.68..241.68 rows=1007 width=30) (actual time=0.738..0.739 rows=1007.00 loops=1)
                           Buckets: 1024  Batches: 1  Memory Usage: 71kB
                           Buffers: shared hit=216 read=2
                           ->  Bitmap Heap Scan on customers c  (cost=12.09..241.68 rows=1007 width=30) (actual time=0.074..0.568 rows=1007.00 loops=1)
                                 Recheck Cond: (region = 'MSK'::text)
                                 Heap Blocks: exact=216
                                 Buffers: shared hit=216 read=2
                                 ->  Bitmap Index Scan on idx_customers_region  (cost=0.00..11.84 rows=1007 width=0) (actual time=0.051..0.052 rows=1007.00 loops=1)
                                       Index Cond: (region = 'MSK'::text)
                                       Index Searches: 1
                                       Buffers: shared read=2
               ->  Index Scan using idx_order_items_order on order_items oi  (cost=0.42..3.54 rows=3 width=18) (actual time=0.012..0.018 rows=3.00 loops=412)
                     Index Cond: (order_id = o.id)
                     Index Searches: 412
                     Buffers: shared hit=2123 read=349
 Planning:
   Buffers: shared hit=316 read=12
 Planning Time: 1.285 ms
 Execution Time: 17.558 ms
(40 rows)


```

## low_work_mem.txt

```text
SET
                                                                            QUERY PLAN                                                                             
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Sort  (cost=14090.99..14094.02 rows=1212 width=71) (actual time=46.902..51.184 rows=412.00 loops=1)
   Sort Key: (sum((oi.unit_price * (oi.quantity)::numeric))) DESC
   Sort Method: quicksort  Memory: 52kB
   Buffers: shared hit=7474
   ->  GroupAggregate  (cost=13804.96..13976.42 rows=1212 width=71) (actual time=46.053..50.990 rows=412.00 loops=1)
         Group Key: o.id, c.email
         Buffers: shared hit=7471
         ->  Gather Merge  (cost=13804.96..13946.12 rows=1212 width=49) (actual time=46.039..50.513 rows=1236.00 loops=1)
               Workers Planned: 2
               Workers Launched: 2
               Buffers: shared hit=7471
               ->  Sort  (cost=12804.94..12806.20 rows=505 width=49) (actual time=43.083..43.103 rows=412.00 loops=3)
                     Sort Key: o.id, c.email
                     Sort Method: quicksort  Memory: 52kB
                     Buffers: shared hit=7471
                     Worker 0:  Sort Method: quicksort  Memory: 55kB
                     Worker 1:  Sort Method: quicksort  Memory: 53kB
                     ->  Parallel Hash Join  (cost=4341.78..12782.26 rows=505 width=49) (actual time=13.384..42.894 rows=412.00 loops=3)
                           Hash Cond: (oi.order_id = o.id)
                           Buffers: shared hit=7439
                           ->  Parallel Seq Scan on order_items oi  (cost=0.00..7500.00 rows=250000 width=18) (actual time=0.015..14.445 rows=200000.00 loops=3)
                                 Buffers: shared hit=5000
                           ->  Parallel Hash  (cost=4338.81..4338.81 rows=238 width=39) (actual time=13.079..13.081 rows=137.33 loops=3)
                                 Buckets: 1024  Batches: 1  Memory Usage: 104kB
                                 Buffers: shared hit=2439
                                 ->  Hash Join  (cost=479.59..4338.81 rows=238 width=39) (actual time=1.747..12.972 rows=137.33 loops=3)
                                       Hash Cond: (o.customer_id = c.id)
                                       Buffers: shared hit=2439
                                       ->  Parallel Seq Scan on orders o  (cost=0.00..3846.82 rows=4722 width=25) (actual time=0.014..10.957 rows=2708.00 loops=3)
                                             Filter: (created_at > (now() - '30 days'::interval))
                                             Rows Removed by Filter: 63959
                                             Buffers: shared hit=1788
                                       ->  Hash  (cost=467.00..467.00 rows=1007 width=30) (actual time=1.675..1.676 rows=1007.00 loops=3)
                                             Buckets: 1024  Batches: 1  Memory Usage: 71kB
                                             Buffers: shared hit=651
                                             ->  Seq Scan on customers c  (cost=0.00..467.00 rows=1007 width=30) (actual time=0.014..1.511 rows=1007.00 loops=3)
                                                   Filter: (region = 'MSK'::text)
                                                   Rows Removed by Filter: 18993
                                                   Buffers: shared hit=651
 Planning:
   Buffers: shared hit=243
 Planning Time: 0.857 ms
 Execution Time: 51.319 ms
(43 rows)

RESET

```

## q3_rewritten.txt

```text
                                                                             QUERY PLAN                                                                             
--------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Sort  (cost=10206.34..10208.84 rows=1000 width=22) (actual time=49.946..53.093 rows=1000.00 loops=1)
   Sort Key: (sum(order_items.quantity)) DESC
   Sort Method: quicksort  Memory: 64kB
   Buffers: shared hit=5026
   ->  Hash Join  (cost=9842.35..10156.51 rows=1000 width=22) (actual time=48.847..52.854 rows=1000.00 loops=1)
         Hash Cond: (order_items.product_id = p.id)
         Buffers: shared hit=5026
         ->  Finalize GroupAggregate  (cost=9809.85..10111.37 rows=1000 width=16) (actual time=48.583..52.386 rows=1000.00 loops=1)
               Group Key: order_items.product_id
               Buffers: shared hit=5016
               ->  Gather Merge  (cost=9809.85..10089.37 rows=2400 width=16) (actual time=48.578..52.027 rows=3000.00 loops=1)
                     Workers Planned: 2
                     Workers Launched: 2
                     Buffers: shared hit=5016
                     ->  Sort  (cost=8809.83..8812.33 rows=1000 width=16) (actual time=45.828..45.873 rows=1000.00 loops=3)
                           Sort Key: order_items.product_id
                           Sort Method: quicksort  Memory: 56kB
                           Buffers: shared hit=5016
                           Worker 0:  Sort Method: quicksort  Memory: 56kB
                           Worker 1:  Sort Method: quicksort  Memory: 56kB
                           ->  Partial HashAggregate  (cost=8750.00..8760.00 rows=1000 width=16) (actual time=45.528..45.626 rows=1000.00 loops=3)
                                 Group Key: order_items.product_id
                                 Batches: 1  Memory Usage: 121kB
                                 Buffers: shared hit=5000
                                 Worker 0:  Batches: 1  Memory Usage: 121kB
                                 Worker 1:  Batches: 1  Memory Usage: 121kB
                                 ->  Parallel Seq Scan on order_items  (cost=0.00..7500.00 rows=250000 width=12) (actual time=0.011..14.401 rows=200000.00 loops=3)
                                       Buffers: shared hit=5000
         ->  Hash  (cost=20.00..20.00 rows=1000 width=22) (actual time=0.243..0.244 rows=1000.00 loops=1)
               Buckets: 1024  Batches: 1  Memory Usage: 63kB
               Buffers: shared hit=10
               ->  Seq Scan on products p  (cost=0.00..20.00 rows=1000 width=22) (actual time=0.013..0.104 rows=1000.00 loops=1)
                     Buffers: shared hit=10
 Planning:
   Buffers: shared hit=129
 Planning Time: 0.485 ms
 Execution Time: 53.269 ms
(37 rows)


```

## Сводная таблица измерений

| Показатель | До | После |
|---|---:|---:|
| Execution Time, мс | 58.341 | 17.558 |
| Shared buffer accesses (верхний узел) | 7474 | 4487 |

В данном замере ускорение 3.32x, обращений к буферам меньше на 40%. Это не универсальный коэффициент.

| Запрос | calls | mean, мс | stddev, мс | Страниц/call |
|---|---:|---:|---:|---:|
| Q1 выручка | 3 | 141.06 | 16.68 | 2008 |
| Q2 pending | 3 | 38.07 | 0.48 | 1791 |
| Q3 продажи | 3 | 59.38 | 0.62 | 5046 |

Наибольший коэффициент вариации среди этих трёх — Q1: 11.8%; причины требуют отдельных замеров. Q3 обрабатывает большой объём order_items, предварительная агрегация может уменьшить JOIN; план сохранён. Дополнительные эксперименты не все воспроизведены.

## Артефакты

- [lab06_report.md](lab_06/lab06_report.md)
- [seed.sql](lab_06/seed.sql)
- [counts.txt](lab_06/counts.txt)
- [extension.txt](lab_06/extension.txt)
- [top_queries.sql](lab_06/top_queries.sql)
- [top_queries.txt](lab_06/top_queries.txt)
- [relation_pages.txt](lab_06/relation_pages.txt)
- [fk_without_indexes.txt](lab_06/fk_without_indexes.txt)
- [before_indexes.sql](lab_06/before_indexes.sql)
- [before_indexes.txt](lab_06/before_indexes.txt)
- [after_indexes.sql](lab_06/after_indexes.sql)
- [after_indexes.txt](lab_06/after_indexes.txt)
- [indexes.sql](lab_06/indexes.sql)
- [low_work_mem.txt](lab_06/low_work_mem.txt)
- [q1_plan.txt](lab_06/q1_plan.txt)
- [update_plan.txt](lab_06/update_plan.txt)
- [q3_rewritten.txt](lab_06/q3_rewritten.txt)
