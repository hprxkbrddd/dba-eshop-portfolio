# Лабораторная №2 — роли и RLS

Дата: 2026-12-17

Четыре основные таблицы созданы, проверены GRANT и DEFAULT PRIVILEGES. Аналитик видит клиентов своего региона через параметр сеанса; это демонстрационная политика, не защищённый источник региона. Дополнительная роль manager и политика заказов backend созданы. Диаграмма ролей приложена. DBeaver 26.3.0 подключён к eshop; ERD итоговой схемы после миграций сформирована в интерфейсе.

## tests.log

```text
GRANT
ALTER DEFAULT PRIVILEGES
CREATE ROLE
GRANT
GRANT
GRANT
GRANT
ALTER TABLE
CREATE POLICY
CREATE POLICY
CREATE POLICY
SET
SET
 id |     name      | region 
----+---------------+--------
  1 | Анна Петрова  | MSK
  3 | Мария Козлова | MSK
(2 rows)

SET
 id |     name      | region 
----+---------------+--------
  2 | Игорь Сидоров | SPB
(1 row)

 can_insert 
------------
 f
(1 row)

RESET
SET
 id |   status   
----+------------
  2 | pending
  3 | processing
(2 rows)

RESET
 customers | products | orders | order_items 
-----------+----------+--------+-------------
         3 |        3 |      3 |           4
(1 row)


```

## denied.log

```text
SET
ERROR:  permission denied for table customers

```

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : references

```

```mermaid
flowchart TB
    pg([postgres\nСуперпользователь])

    subgraph Profiles["Профили (NOLOGIN)"]
        RO[eshop_readonly\nSELECT на все таблицы]
        APP[eshop_app\nSELECT/INSERT/UPDATE\norders + order_items]
    end

    subgraph Users["Пользователи (LOGIN)"]
        AI([analyst_ivanova])
        AB([app_backend])
    end

    M[eshop_manager] 
    pg --> M
    pg --> RO
    pg --> APP
    RO --> AI
    APP --> AB

```

## Артефакты

- [tests.log](lab_02/tests.log)
- [denied.log](lab_02/denied.log)
- [eshop_schema.sql](lab_02/eshop_schema.sql)
- [eshop_erd.mermaid](lab_02/eshop_erd.mermaid)
- [roles.mermaid](lab_02/roles.mermaid)

## ERD DBeaver (финальная схема после лаб. 10)

![ERD eshop](lab_02/dbeaver_eshop_final_erd.png)
