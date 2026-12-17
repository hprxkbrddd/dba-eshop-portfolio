# Лабораторная №7 — индексы и autovacuum

Дата: 2026-12-17

Сравнение полного и частичного индекса, составных индексов, функционального индекса и CONCURRENTLY. Порядок (status,created_at) удобен для равенства по статусу и диапазона по дате. Измерения приведены в логах. PgBouncer проверен; счётчик autovacuum вырос с 1 до 2, n_dead_tup снизился с 5000 до 0. См. результаты ниже.

## distribution.txt

```text
 setseed 
---------
 
(1 row)

UPDATE 200000
VACUUM
   status   | count  
------------+--------
 delivered  | 170033
 cancelled  |  10098
 shipped    |  10036
 processing |   5911
 pending    |   3922
(5 rows)


```

## step_09.txt

```text
 size_full 
-----------
 1400 kB
(1 row)


```

## step_12.txt

```text
 size_partial 
--------------
 88 kB
(1 row)


```

## step_13.txt

```text
                                                             QUERY PLAN                                                             
------------------------------------------------------------------------------------------------------------------------------------
 Bitmap Heap Scan on orders  (cost=51.18..3976.51 rows=3987 width=39) (actual time=0.449..3.642 rows=3922.00 loops=1)
   Recheck Cond: (status = 'pending'::text)
   Heap Blocks: exact=1644
   Buffers: shared hit=1644 read=5
   ->  Bitmap Index Scan on idx_orders_active  (cost=0.00..50.19 rows=3987 width=0) (actual time=0.258..0.258 rows=3922.00 loops=1)
         Index Cond: (status = 'pending'::text)
         Index Searches: 1
         Buffers: shared read=5
 Planning:
   Buffers: shared hit=132 read=1
 Planning Time: 0.517 ms
 Execution Time: 3.837 ms
(12 rows)


```

## step_15.txt

```text
                                                                  QUERY PLAN                                                                   
-----------------------------------------------------------------------------------------------------------------------------------------------
 Bitmap Heap Scan on orders  (cost=281.10..799.99 rows=155 width=39) (actual time=1.055..1.626 rows=147.00 loops=1)
   Recheck Cond: ((status = 'pending'::text) AND (created_at >= (now() - '30 days'::interval)))
   Heap Blocks: exact=142
   Buffers: shared hit=194
   ->  BitmapAnd  (cost=281.10..281.10 rows=155 width=0) (actual time=1.014..1.015 rows=0.00 loops=1)
         Buffers: shared hit=52
         ->  Bitmap Index Scan on idx_orders_active  (cost=0.00..50.19 rows=3987 width=0) (actual time=0.231..0.231 rows=3922.00 loops=1)
               Index Cond: (status = 'pending'::text)
               Index Searches: 1
               Buffers: shared hit=5
         ->  Bitmap Index Scan on idx_orders_created_at  (cost=0.00..230.59 rows=7755 width=0) (actual time=0.661..0.661 rows=8124.00 loops=1)
               Index Cond: (created_at >= (now() - '30 days'::interval))
               Index Searches: 1
               Buffers: shared hit=47
 Planning:
   Buffers: shared hit=143
 Planning Time: 0.479 ms
 Execution Time: 1.685 ms
(18 rows)


```

## step_17.txt

```text
                                                                 QUERY PLAN                                                                 
--------------------------------------------------------------------------------------------------------------------------------------------
 Index Scan using idx_orders_status_created on orders  (cost=0.42..438.13 rows=155 width=39) (actual time=0.048..0.558 rows=147.00 loops=1)
   Index Cond: ((status = 'pending'::text) AND (created_at >= (now() - '30 days'::interval)))
   Index Searches: 1
   Buffers: shared hit=147 read=4
 Planning:
   Buffers: shared hit=157 read=1
 Planning Time: 0.572 ms
 Execution Time: 0.590 ms
(8 rows)


```

## step_19.txt

```text
                                                                QUERY PLAN                                                                 
-------------------------------------------------------------------------------------------------------------------------------------------
 Finalize Aggregate  (cost=9126.47..9126.48 rows=1 width=16) (actual time=16.028..19.522 rows=1.00 loops=1)
   Buffers: shared hit=5000
   ->  Gather  (cost=9126.24..9126.45 rows=2 width=16) (actual time=15.951..19.516 rows=3.00 loops=1)
         Workers Planned: 2
         Workers Launched: 2
         Buffers: shared hit=5000
         ->  Partial Aggregate  (cost=8126.24..8126.26 rows=1 width=16) (actual time=13.508..13.508 rows=1.00 loops=3)
               Buffers: shared hit=5000
               ->  Parallel Seq Scan on order_items  (cost=0.00..8125.00 rows=249 width=4) (actual time=0.070..13.481 rows=198.67 loops=3)
                     Filter: (product_id = 42)
                     Rows Removed by Filter: 199801
                     Buffers: shared hit=5000
 Planning:
   Buffers: shared hit=81
 Planning Time: 0.321 ms
 Execution Time: 19.614 ms
(16 rows)


```

## step_21.txt

```text
       index_name        | indisvalid | indisready 
-------------------------+------------+------------
 idx_order_items_order   | t          | t
 idx_order_items_product | t          | t
 order_items_pkey        | t          | t
(3 rows)


```

## step_22.txt

```text
                                                                 QUERY PLAN                                                                  
---------------------------------------------------------------------------------------------------------------------------------------------
 Aggregate  (cost=1709.74..1709.75 rows=1 width=16) (actual time=2.360..2.361 rows=1.00 loops=1)
   Buffers: shared hit=572
   ->  Bitmap Heap Scan on order_items  (cost=9.06..1706.75 rows=598 width=4) (actual time=0.166..2.294 rows=596.00 loops=1)
         Recheck Cond: (product_id = 42)
         Heap Blocks: exact=565
         Buffers: shared hit=572
         ->  Bitmap Index Scan on idx_order_items_product  (cost=0.00..8.91 rows=598 width=0) (actual time=0.096..0.097 rows=596.00 loops=1)
               Index Cond: (product_id = 42)
               Index Searches: 1
               Buffers: shared hit=7
 Planning:
   Buffers: shared hit=99 read=1
 Planning Time: 0.392 ms
 Execution Time: 2.429 ms
(14 rows)


```

## step_23.txt

```text
                                                QUERY PLAN                                                 
-----------------------------------------------------------------------------------------------------------
 Seq Scan on customers  (cost=0.00..517.00 rows=100 width=88) (actual time=0.025..6.064 rows=1.00 loops=1)
   Filter: (lower(email) = 'c42@example.com'::text)
   Rows Removed by Filter: 19999
   Buffers: shared hit=217
 Planning:
   Buffers: shared hit=106
 Planning Time: 0.366 ms
 Execution Time: 6.088 ms
(8 rows)


```

## step_25.txt

```text
                                                               QUERY PLAN                                                                
-----------------------------------------------------------------------------------------------------------------------------------------
 Index Scan using idx_customers_email_lower on customers  (cost=0.29..8.30 rows=1 width=88) (actual time=0.024..0.024 rows=1.00 loops=1)
   Index Cond: (lower(email) = 'c42@example.com'::text)
   Index Searches: 1
   Buffers: shared hit=1 read=2
 Planning:
   Buffers: shared hit=123 read=1
 Planning Time: 0.494 ms
 Execution Time: 0.049 ms
(8 rows)


```

## step_26.txt

```text
                                                            QUERY PLAN                                                             
-----------------------------------------------------------------------------------------------------------------------------------
 Index Scan using customers_email_key on customers  (cost=0.29..8.30 rows=1 width=88) (actual time=0.020..0.020 rows=0.00 loops=1)
   Index Cond: (email = 'C42@Example.com'::text)
   Index Searches: 1
   Buffers: shared hit=2
 Planning:
   Buffers: shared hit=124
 Planning Time: 0.374 ms
 Execution Time: 0.055 ms
(8 rows)


```

## step_29.txt

```text
 n_live_tup | n_dead_tup | threshold_default | threshold_tuned | autovacuum_count |        last_autovacuum        
------------+------------+-------------------+-----------------+------------------+-------------------------------
     200000 |          0 |             40050 |            2050 |                1 | 2026-12-17 07:46:19.664374+00
(1 row)


```

## step_31.txt

```text
ALTER TABLE
 relname |                                 reloptions                                  
---------+-----------------------------------------------------------------------------
 orders  | {autovacuum_vacuum_scale_factor=0.01,autovacuum_analyze_scale_factor=0.005}
(1 row)


```

## autovacuum.txt

```text
 relname | n_dead_tup | autovacuum_count |        last_autovacuum        
---------+------------+------------------+-------------------------------
 orders  |       5000 |                1 | 2026-12-17 07:46:19.664374+00
(1 row)


```

# Обоснование введения PgBouncer

50 клиентов, 4 потока, 30 секунд на каждый вариант. Синтетическая нагрузка на orders, одинаковый запрос; backend-процессы измерены во время теста.

| Показатель | Напрямую 55432 | PgBouncer 6432 |
|---|---:|---:|
| Backend-процессов | 51 | 10 |
| TPS | 18806.901486 | 15115.795364 |
| Средняя задержка, мс | 2.659 | 3.308 |

Transaction pooling ограничивает число соединений. SQL PREPARE/EXECUTE и произвольное сессионное состояние не гарантированы при переключении backend; SET LOCAL применяют внутри транзакции. Session pooling закрепляет соединение за клиентом; statement pooling возвращает после каждого оператора и не подходит для многооператорных транзакций. Необходимы мониторинг и защита админ-консоли.

## SHOW POOLS
```text
 database  |    user     | cl_active | cl_waiting | cl_active_cancel_req | cl_waiting_cancel_req | sv_active | sv_active_cancel | sv_being_canceled | sv_idle | sv_used | sv_tested | sv_login | maxwait | maxwait_us |  pool_mode  | load_balance_hosts 
-----------+-------------+-----------+------------+----------------------+-----------------------+-----------+------------------+-------------------+---------+---------+-----------+----------+---------+------------+-------------+--------------------
 eshop     | app_backend |        11 |         39 |                    0 |                     0 |        10 |                0 |                 0 |       0 |       0 |         0 |        0 |       0 |       2880 | transaction | 
 pgbouncer | pgbouncer   |         1 |          0 |                    0 |                     0 |         0 |                0 |                 0 |       0 |       0 |         0 |        0 |       0 |          0 | statement   | 
(2 rows)


```
## Autovacuum после ожидания
```text
orders|0|2|2026-12-17 07:47:19.766307+00
```

Дополнительные session-mode и SET/PREPARE эксперименты не выполнялись; функциональный индекс products(LOWER(name)) проверен. В тесте PgBouncer backend-процессов стало меньше, TPS снизился; пул полезен для контроля соединений, не обещает ускорение каждого запроса.

## Артефакты

- [distribution.sql](lab_07/distribution.sql)
- [distribution.txt](lab_07/distribution.txt)
- [autovacuum.txt](lab_07/autovacuum.txt)
- [autovacuum_after.txt](lab_07/autovacuum_after.txt)
- [direct_pgbench.txt](lab_07/direct_pgbench.txt)
- [pooled_pgbench.txt](lab_07/pooled_pgbench.txt)
- [show_pools.txt](lab_07/show_pools.txt)
- [pool_connection.txt](lab_07/pool_connection.txt)
- [pgbouncer_justification.md](lab_07/pgbouncer_justification.md)
- [product_expression.sql](lab_07/product_expression.sql)
- [product_expression.txt](lab_07/product_expression.txt)
- [step_05.sql](lab_07/step_05.sql)
- [step_05.txt](lab_07/step_05.txt)
- [step_06.sql](lab_07/step_06.sql)
- [step_06.txt](lab_07/step_06.txt)
- [step_07.sql](lab_07/step_07.sql)
- [step_07.txt](lab_07/step_07.txt)
- [step_09.sql](lab_07/step_09.sql)
- [step_09.txt](lab_07/step_09.txt)
- [step_10.sql](lab_07/step_10.sql)
- [step_10.txt](lab_07/step_10.txt)
- [step_11.sql](lab_07/step_11.sql)
- [step_11.txt](lab_07/step_11.txt)
- [step_12.sql](lab_07/step_12.sql)
- [step_12.txt](lab_07/step_12.txt)
- [step_13.sql](lab_07/step_13.sql)
- [step_13.txt](lab_07/step_13.txt)
- [step_14.sql](lab_07/step_14.sql)
- [step_14.txt](lab_07/step_14.txt)
- [step_15.sql](lab_07/step_15.sql)
- [step_15.txt](lab_07/step_15.txt)
- [step_16.sql](lab_07/step_16.sql)
- [step_16.txt](lab_07/step_16.txt)
- [step_17.sql](lab_07/step_17.sql)
- [step_17.txt](lab_07/step_17.txt)
- [step_18.sql](lab_07/step_18.sql)
- [step_18.txt](lab_07/step_18.txt)
- [step_19.sql](lab_07/step_19.sql)
- [step_19.txt](lab_07/step_19.txt)
- [step_20.sql](lab_07/step_20.sql)
- [step_20.txt](lab_07/step_20.txt)
- [step_21.sql](lab_07/step_21.sql)
- [step_21.txt](lab_07/step_21.txt)
- [step_22.sql](lab_07/step_22.sql)
- [step_22.txt](lab_07/step_22.txt)
- [step_23.sql](lab_07/step_23.sql)
- [step_23.txt](lab_07/step_23.txt)
- [step_24.sql](lab_07/step_24.sql)
- [step_24.txt](lab_07/step_24.txt)
- [step_25.sql](lab_07/step_25.sql)
- [step_25.txt](lab_07/step_25.txt)
- [step_26.sql](lab_07/step_26.sql)
- [step_26.txt](lab_07/step_26.txt)
- [step_27.sql](lab_07/step_27.sql)
- [step_27.txt](lab_07/step_27.txt)
- [step_29.sql](lab_07/step_29.sql)
- [step_29.txt](lab_07/step_29.txt)
- [step_30.sql](lab_07/step_30.sql)
- [step_30.txt](lab_07/step_30.txt)
- [step_31.sql](lab_07/step_31.sql)
- [step_31.txt](lab_07/step_31.txt)
- [step_32.sql](lab_07/step_32.sql)
- [step_32.txt](lab_07/step_32.txt)
