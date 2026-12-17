# Лабораторная №4 — восстановление

Дата: 2026-12-17

Выборочное восстановление, полное восстановление в отдельную БД и возврат eshop к исходному состоянию. Симуляция PITR через логический дамп не является физическим PITR.

## selective_restore.txt

```text
DROP TABLE
              List of tables
 Schema |     Name      | Type  |  Owner   
--------+---------------+-------+----------
 public | audit_log     | table | postgres
 public | customers     | table | postgres
 public | orders        | table | postgres
 public | price_history | table | postgres
 public | products      | table | postgres
(5 rows)

 count 
-------
     4
(1 row)


```

## restore.txt

```text
          safe_point           
-------------------------------
 2026-12-17 07:46:02.944831+00
(1 row)

DELETE 4
DELETE 3
         disaster_time         
-------------------------------
 2026-12-17 07:46:03.022539+00
(1 row)

 count 
-------
     0
(1 row)


Тестовая копия:
 customers | products | orders | order_items 
-----------+----------+--------+-------------
         3 |        3 |      3 |           4
(1 row)


Исходная база:
 customers | products | orders | order_items 
-----------+----------+--------+-------------
         3 |        3 |      3 |           4
(1 row)

             conname             | contype 
---------------------------------+---------
 order_items_id_not_null         | n
 order_items_order_id_fkey       | f
 order_items_order_id_not_null   | n
 order_items_pkey                | p
 order_items_product_id_fkey     | f
 order_items_product_id_not_null | n
 order_items_quantity_check      | c
 order_items_quantity_not_null   | n
 order_items_unit_price_check    | c
 order_items_unit_price_not_null | n
 orders_customer_id_fkey         | f
 orders_customer_id_not_null     | n
 orders_id_not_null              | n
 orders_pkey                     | p
 orders_status_check             | c
 orders_status_not_null          | n
 orders_total_amount_not_null    | n
(17 rows)


```

## Артефакты

- [restore.txt](lab_04/restore.txt)
- [selective_restore.txt](lab_04/selective_restore.txt)
- [failover_runbook.md](lab_04/failover_runbook.md)
