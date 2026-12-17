# Итоговый отчёт — проект eshop
Студент: Никита Егорушкин. Группа: уточняется. Среда: PostgreSQL 18, Docker.

## 1. Назначение
Учебный интернет-магазин: клиенты, товары, заказы, позиции, категории и промокоды. ERD в eshop_final_erd.mermaid.

## 2. Доступ
Роли readonly, app, manager, report, DBA. RLS фильтрует клиентов по региону, backend видит активные заказы. Регион из произвольного параметра сессии — только демонстрация.

## 3. Бэкапы
Plain/custom/directory, физическая копия и архив WAL. Проверено восстановление и pg_verifybackup. Цели RPO 5 минут и RTO 60 минут, не SLA.

## 4. Мониторинг
pg_stat_activity, pg_stat_user_tables, pg_stat_statements. Алерты: idle in transaction > 5 мин, dead_pct > 20%, cache hit < 95% (учебные пороги).

## 5. Производительность
Индексы региона, даты, FK, частичный индекс активных заказов, составной status/created_at, LOWER(email), total_amount. Autovacuum scale_factor 0.01 для orders; счётчик вырос. См. отчёт PgBouncer для фактических измерений.

## 6. ИБ
См. lab_08/ib_checklist.md и фактические TLS/crypto/audit логи; тестовые данные, соответствие 152-ФЗ не заявляется.

## 7. Миграции и инцидент
V001 baseline, V002 категории, V003 промокоды, V004 loyalty points, V005 ошибочная и отозвана, V006 manager_id, V007 confirmed_at, V008 full_name; R__orders_summary_view. V005 не смогла добавить NOT NULL на заполненную таблицу: транзакция откатилась. V006 добавляет nullable, заполняет и затем вводит NOT NULL. V007 исправлена относительно методички, чтобы исторические значения брались из created_at.

## 8. Zero downtime
Expand/backfill/contract и CREATE INDEX CONCURRENTLY. Учебный скрипт выполняет фазы подряд; production требует отдельных релизов, батчей, проверки совместимости и блокировок. VACUUM FULL требует эксклюзивной блокировки и не zero-downtime.

## 9. Вывод
Отработаны жизненный цикл БД, восстановление, доступ, анализ и миграции. Устная защита остаётся студенту.

## Фактическая проверка
```text
 version |         description         |                script                 | success | execution_time 
---------+-----------------------------+---------------------------------------+---------+----------------
 1       | initial_eshop_schema        | initial_eshop_schema                  | t       |              0
 002     | add product categories      | V002__add_product_categories.sql      | t       |             35
 003     | create promo codes          | V003__create_promo_codes.sql          | t       |             14
         | orders summary view         | R__orders_summary_view.sql            | t       |             12
 004     | add customer loyalty points | V004__add_customer_loyalty_points.sql | t       |              9
 006     | safe manager id             | V006__safe_manager_id.sql             | t       |           3130
 007     | confirmed at                | V007__confirmed_at.sql                | t       |           4245
 008     | customer full name          | V008__customer_full_name.sql          | t       |            252
         | orders summary view         | R__orders_summary_view.sql            | t       |              3
(9 rows)

       indexrelid        | indisvalid 
-------------------------+------------
 idx_orders_total_amount | t
(1 row)

 manager_nulls | confirmed_nulls | matching_times 
---------------+-----------------+----------------
             0 |               0 |         200000
(1 row)

 name_nulls 
------------
          0
(1 row)

 count 
-------
 44464
(1 row)


```


Финальное состояние: 20 000 клиентов, 1000 товаров, 200 000 заказов, 600 000 позиций; 0 failed migrations. PgBouncer: 51 → 10 backend-процессов; TPS 18806.90 → 15115.80; средняя задержка 2.659 → 3.308 мс. pgAudit 18.1, pgcrypto 1.4, TLS 1.3, шифрование 20 000 телефонов проверено. VACUUM FULL и REINDEX CONCURRENTLY выполнены.


## Артефакты

- [verification.txt](lab_10/verification.txt)
- [info.txt](lab_10/info.txt)
- [validate.txt](lab_10/validate.txt)
- [v005_failed.txt](lab_10/v005_failed.txt)
- [v005_rollback.txt](lab_10/v005_rollback.txt)
- [v006_v008_migrate.txt](lab_10/v006_v008_migrate.txt)
- [repair.txt](lab_10/repair.txt)
- [concurrent_index.txt](lab_10/concurrent_index.txt)
- [vacuumdb.log](lab_10/vacuumdb.log)
- [reindexdb.log](lab_10/reindexdb.log)
- [eshop_final_schema.sql](lab_10/eshop_final_schema.sql)
- [eshop_final_erd.mermaid](lab_10/eshop_final_erd.mermaid)
- [V005__bad_manager_not_null.sql.withdrawn](lab_10/V005__bad_manager_not_null.sql.withdrawn)
