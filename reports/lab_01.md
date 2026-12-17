# Лабораторная №1 — Chinook

Дата: 2026-12-17

В PostgreSQL 18 в отдельном контейнере выполнены импорт, полный plain dump, удаление и восстановление. Сравнение data-only дампов без случайных restrict-ключей показало отсутствие различий. ERD из материалов курса и актуальный DDL сохранены. DBeaver 26.3.0 установлен; JDBC-подключение к chinook подтверждено. ERD в Mermaid, допустимом по чек-листу.

## version.txt

```text
                                                      version                                                       
--------------------------------------------------------------------------------------------------------------------
 PostgreSQL 18.7 (Debian 18.7-1.pgdg13+5) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit
(1 row)


```

## counts.txt

```text
 tracks 
--------
   3503
(1 row)

 albums 
--------
    347
(1 row)

 customers 
-----------
        59
(1 row)


```

## data.diff

```text

```

## ERD Chinook

```mermaid
erDiagram
    artist ||--o{ album : "has"
    album |o--o{ track : "contains"
    genre |o--o{ track : "classifies"
    media_type ||--o{ track : "encodes"
    employee |o--o{ employee : "reports_to"
    employee |o--o{ customer : "supports"
    customer ||--o{ invoice : "places"
    invoice ||--o{ invoice_line : "has"
    track ||--o{ invoice_line : "sold_in"
    playlist ||--o{ playlist_track : "includes"
    track ||--o{ playlist_track : "listed_in"

    artist {
        int artist_id PK
        varchar name
    }

    album {
        int album_id PK
        varchar title
        int artist_id FK
    }

    track {
        int track_id PK
        varchar name
        int album_id FK
        int media_type_id FK
        int genre_id FK
        varchar composer
        int milliseconds
        int bytes
        numeric unit_price
    }

    genre {
        int genre_id PK
        varchar name
    }

    media_type {
        int media_type_id PK
        varchar name
    }

    playlist {
        int playlist_id PK
        varchar name
    }

    playlist_track {
        int playlist_id PK,FK
        int track_id PK,FK
    }

    employee {
        int employee_id PK
        varchar last_name
        varchar first_name
        varchar title
        int reports_to FK
        timestamp birth_date
        timestamp hire_date
        varchar address
        varchar city
        varchar state
        varchar country
        varchar postal_code
        varchar phone
        varchar fax
        varchar email
    }

    customer {
        int customer_id PK
        varchar first_name
        varchar last_name
        varchar company
        varchar address
        varchar city
        varchar state
        varchar country
        varchar postal_code
        varchar phone
        varchar fax
        varchar email
        int support_rep_id FK
    }

    invoice {
        int invoice_id PK
        int customer_id FK
        timestamp invoice_date
        varchar billing_address
        varchar billing_city
        varchar billing_state
        varchar billing_country
        varchar billing_postal_code
        numeric total
    }

    invoice_line {
        int invoice_line_id PK
        int invoice_id FK
        int track_id FK
        numeric unit_price
        int quantity
    }

```

## Артефакты

- [counts.txt](lab_01/counts.txt)
- [version.txt](lab_01/version.txt)
- [data.diff](lab_01/data.diff)
- [chinook_schema.sql](lab_01/chinook_schema.sql)
- [chinook_erd.mermaid](lab_01/chinook_erd.mermaid)
- [restore.log](lab_01/restore.log)
