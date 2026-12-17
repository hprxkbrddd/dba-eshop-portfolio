# Лабораторная №9 — Flyway

# Migration Plan: V003 — Промокоды

Среда: локальная учебная eshop/public; ответственный — DBA учебного стенда.
Цель: справочник promo_codes и nullable FK в orders без изменения суммы заказов.
Предусловия: V002 Success, актуальная проверка info/validate, резервная копия backup_pre_v003.dump.
Риски: блокировка DDL и проверка FK; в production установить lock_timeout (например 5s), согласовать окно и проверить долгие транзакции.
Проверка: две записи promo_codes, существующие заказы сохранены; SQL smoke-тест старого и нового INSERT в транзакции с ROLLBACK. Фактическое время — execution_time в истории.
Откат: если транзакция не зафиксирована, Flyway/PostgreSQL откатывает DDL; если зафиксирована, создать новую forward-миграцию для отмены либо согласованно восстановить дамп. Не редактировать успешно применённый файл и не использовать repair для маскировки расхождения схемы.

## Фактическая история и проверка
```text
 version |         description         |                script                 | success | execution_time 
---------+-----------------------------+---------------------------------------+---------+----------------
 1       | initial_eshop_schema        | initial_eshop_schema                  | t       |              0
 002     | add product categories      | V002__add_product_categories.sql      | t       |             35
 003     | create promo codes          | V003__create_promo_codes.sql          | t       |             14
         | orders summary view         | R__orders_summary_view.sql            | t       |             12
 004     | add customer loyalty points | V004__add_customer_loyalty_points.sql | t       |              9
(5 rows)

 categories 
------------
          3
(1 row)

 products_without_category 
---------------------------
                         0
(1 row)

 promo_codes 
-------------
           2
(1 row)

 orders_without_promo 
----------------------
               200000
(1 row)

 customer_name | region |  status   | order_count | total_revenue 
---------------+--------+-----------+-------------+---------------
 Клиент 1      | NSK    | cancelled |           1 |       7034.07
 Клиент 1      | NSK    | delivered |          13 |      71629.68
 Клиент 1      | NSK    | shipped   |           1 |       5290.75
(3 rows)


```

Изменение V002 вызвало checksum mismatch; исходный файл восстановлен, validate повторно успешен. V004 добавлена как самостоятельная работа. См. логи.

V004: цель — баллы клиентов; колонка INTEGER DEFAULT 0 допускает NULL. Риск — DDL-блокировка; контроль — история Flyway и столбец. Имя миграции требует двойного подчёркивания. Отдельный дополнительный тест синтаксической ошибки V004 не проводился; транзакционный rollback подтверждён на V005 в лаб. 10.

## Артефакты

- [baseline.txt](lab_09/baseline.txt)
- [v002_pending.txt](lab_09/v002_pending.txt)
- [v002_migrate.txt](lab_09/v002_migrate.txt)
- [v003_migrate.txt](lab_09/v003_migrate.txt)
- [repeatable.txt](lab_09/repeatable.txt)
- [v004_migrate.txt](lab_09/v004_migrate.txt)
- [info.txt](lab_09/info.txt)
- [checksum_mismatch.txt](lab_09/checksum_mismatch.txt)
- [validate_restored.txt](lab_09/validate_restored.txt)
- [verification.txt](lab_09/verification.txt)
- [compatibility.txt](lab_09/compatibility.txt)
- [migration_plan_V003.md](lab_09/migration_plan_V003.md)
- [runbook_V003.md](lab_09/runbook_V003.md)
