# Лабораторная №5 — мониторинг

Дата: 2026-12-17

Блокировка воспроизведена двумя сеансами. Отмена запроса idle in transaction не освобождает блокировку; ROLLBACK освобождает. VACUUM освобождает место для повторного использования, FULL переписывает файл и требует эксклюзивной блокировки. Для наблюдения рекомендуются алерты на длительный idle in transaction, рост dead_pct и падение hit ratio.

## locks.txt

```text
 blocked_pid | blocked_user | wait_event_type | blocker_pid | blocker_user |    blocker_state    |                 blocked_query                  |                blocker_last_query                 
-------------+--------------+-----------------+-------------+--------------+---------------------+------------------------------------------------+---------------------------------------------------
         481 | postgres     | Lock            |         474 | postgres     | idle in transaction | UPDATE orders SET status='shipped' WHERE id=1; | UPDATE orders SET status='processing' WHERE id=1;
(1 row)

 pg_cancel_backend 
-------------------
 t
(1 row)

 blocked_pid | blocked_user | wait_event_type | blocker_pid | blocker_user |    blocker_state    |                 blocked_query                  |                blocker_last_query                 
-------------+--------------+-----------------+-------------+--------------+---------------------+------------------------------------------------+---------------------------------------------------
         481 | postgres     | Lock            |         474 | postgres     | idle in transaction | UPDATE orders SET status='shipped' WHERE id=1; | UPDATE orders SET status='processing' WHERE id=1;
(1 row)

BEGIN
UPDATE 1
ROLLBACK
UPDATE 1
 blocked_pid | blocked_user | wait_event_type | blocker_pid | blocker_user | blocker_state | blocked_query | blocker_last_query 
-------------+--------------+-----------------+-------------+--------------+---------------+---------------+--------------------
(0 rows)


```

## vacuum.txt

```text
Before
 relname  | n_live_tup | n_dead_tup | bytes 
----------+------------+------------+-------
 products |          3 |          0 |  8192
(1 row)

After update
 relname  | n_live_tup | n_dead_tup | bytes 
----------+------------+------------+-------
 products |          3 |         60 |  8192
(1 row)

After vacuum
 relname  | n_live_tup | n_dead_tup | bytes 
----------+------------+------------+-------
 products |          3 |          0 |  8192
(1 row)

After vacuum full
 relname  | n_live_tup | n_dead_tup | bytes 
----------+------------+------------+-------
 products |          3 |          0 |  8192
(1 row)


```

## health.txt

```text
              now              |                                                      version                                                       
-------------------------------+--------------------------------------------------------------------------------------------------------------------
 2026-12-17 07:46:08.681221+00 | PostgreSQL 18.7 (Debian 18.7-1.pgdg13+5) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit
(1 row)

 connections | active | idle_in_transaction 
-------------+--------+---------------------
           1 |      1 |                   0
(1 row)

 max_connections 
-----------------
 100
(1 row)

    relname    | seq_scan | idx_scan | n_live_tup | n_dead_tup | dead_pct |          last_vacuum          | last_autovacuum | last_autoanalyze 
---------------+----------+----------+------------+------------+----------+-------------------------------+-----------------+------------------
 audit_log     |        1 |        0 |          0 |          0 |          |                               |                 | 
 customers     |        4 |        0 |          3 |          0 |      0.0 |                               |                 | 
 order_items   |        4 |        0 |          4 |          0 |      0.0 |                               |                 | 
 orders        |        6 |        0 |          3 |          2 |     40.0 |                               |                 | 
 price_history |        1 |        0 |          0 |          0 |          |                               |                 | 
 products      |       25 |        0 |          3 |          0 |      0.0 | 2026-12-17 07:46:07.155577+00 |                 | 
(6 rows)

  table_name   |     index_name      | idx_scan | index_size 
---------------+---------------------+----------+------------
 order_items   | order_items_pkey    |        0 | 16 kB
 customers     | customers_email_key |        0 | 16 kB
 customers     | customers_pkey      |        0 | 16 kB
 orders        | orders_pkey         |        0 | 16 kB
 products      | products_pkey       |        0 | 16 kB
 audit_log     | audit_log_pkey      |        0 | 8192 bytes
 price_history | price_history_pkey  |        0 | 8192 bytes
(7 rows)

 cache_hit_pct 
---------------
         99.96
(1 row)

                  config_file                  
-----------------------------------------------
 /var/lib/postgresql/18/docker/postgresql.conf
(1 row)

        data_directory         
-------------------------------
 /var/lib/postgresql/18/docker
(1 row)

 logging_collector 
-------------------
 on
(1 row)

          pg_current_logfile          
--------------------------------------
 log/postgresql-2026-12-17_073843.log
(1 row)

 log_min_duration_statement 
----------------------------
 500ms
(1 row)

 log_lock_waits 
----------------
 on
(1 row)

 pg_sleep | count 
----------+-------
          |     3
(1 row)


```

## slow.log

```text
2026-12-17 07:46:09 UTC [586] postgres@eshop LOG:  duration: 702.234 ms  statement: SELECT pg_sleep(0.7),count(*) FROM orders;

```

## Сводка измерений

- 1 клиентское соединение из 100, активно 1, idle in transaction 0 после снятия блокировки. Cache hit ratio 99.96%.
- orders: 3 live, 2 dead, 40%; customers: 3/0; products: 3/0; order_items: 4/0.
- 7 индексов с idx_scan=0 (см. health.txt); это не основание удалять PK/UNIQUE.
- products: до UPDATE 0 dead, после 60, после VACUUM 0; размер на всех этапах 8192 байт.
- logging_collector=on, log_min_duration_statement=500ms, log_lock_waits=on; запрос занял 702.234 ms.
- Lock: ожидание SQL-блокировки; LWLock: короткая внутренняя синхронизация; IO: ожидание ввода-вывода. Cancel прерывает активный запрос, обычно переводит явную транзакцию в aborted до ROLLBACK; уже idle-транзакция не отменяется.
- Топ-5 dead tuples: файл top5_dead.sql. Дополнительный эксперимент с логом still waiting for отдельно не выполнялся.

## Артефакты

- [db_health_report.md](lab_05/db_health_report.md)
- [health.sql](lab_05/health.sql)
- [health.txt](lab_05/health.txt)
- [locks.txt](lab_05/locks.txt)
- [vacuum.txt](lab_05/vacuum.txt)
- [slow.log](lab_05/slow.log)
- [top5_dead.sql](lab_05/top5_dead.sql)
