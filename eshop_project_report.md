# Итоговый отчёт — администрирование БД eshop

Студент: Никита Егорушкин  
Дата практического эксперимента: 17.12.2026  
Среда: Arch Linux, Docker, PostgreSQL 18.7, Flyway Community 13.15.0, PgBouncer 1.26.1.

Отчёт собран с помощью ИИ на основании реального выполнения SQL и утилит на локальном учебном стенде. Показатели ниже — измерения стенда, а не утверждения о промышленной эксплуатации. Допуск и самостоятельную устную защиту подтверждает преподаватель.

## 1. Схема БД и ERD (лаб. 1–2, 9–10)

eshop хранит покупателей, каталог товаров, заказы, позиции, категории и промокоды. Клиент оформляет заказы, приложение ведёт позиции, аналитик читает данные в пределах предоставленных прав. Служебные таблицы audit_log и price_history созданы для демонстрации DEFAULT PRIVILEGES; price_history.product_id не имеет FK в фактической схеме. flyway_schema_history — техническая история версий, не бизнес-сущность. Заказы и товары имеют связь N:M через order_items, а FK категорий и промокодов допускают NULL.

```mermaid
erDiagram
    CUSTOMERS {
        bigint id PK
        text full_name
        text email UK
        text region
        text phone
        bytea phone_encrypted
        int loyalty_points
        timestamptz created_at
    }
    ORDERS {
        bigint id PK
        bigint customer_id FK
        text status
        numeric total_amount
        timestamptz created_at
        int promo_code_id FK
        int manager_id
        timestamptz confirmed_at
    }
    ORDER_ITEMS {
        bigint id PK
        bigint order_id FK
        bigint product_id FK
        int quantity
        numeric unit_price
    }
    PRODUCTS {
        bigint id PK
        text name
        text description
        numeric price
        int stock_qty
        timestamptz created_at
        int category_id FK
    }
    CATEGORIES {
        int id PK
        text name UK
    }
    PROMO_CODES {
        int id PK
        text code UK
        numeric discount_pct
        date valid_until
        boolean is_active
    }
    AUDIT_LOG {
        bigint id PK
        text action
        timestamptz created_at
    }
    PRICE_HISTORY {
        bigint id PK
        bigint product_id
        numeric old_price
        timestamptz changed_at
    }
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : references
    CATEGORIES |o--o{ PRODUCTS : classifies
    PROMO_CODES |o--o{ ORDERS : discounts
```

| Таблица | Строк в финальной БД |
|---|---:|
| customers | 20 000 |
| products | 1 000 |
| orders | 200 000 |
| order_items | 600 000 |
| categories | 3 |
| promo_codes | 2 |

Исходные и итоговые DDL: [лаб. 2](reports/lab_02/eshop_schema.sql), [лаб. 10](reports/lab_10/eshop_final_schema.sql). Поля PK идентифицируют строки; FK обеспечивают ссылочную целостность; total_amount — намеренная денормализация, требующая согласованности с позициями.

## 2. Модель доступа и RLS (лаб. 2)

| Роль | LOGIN | CONNECT eshop | USAGE public | customers/products | orders/order_items |
|---|---|---|---|---|---|
| eshop_readonly | Нет | Да | Да | SELECT | SELECT |
| eshop_app | Нет | Да | Да | SELECT | SELECT, INSERT, UPDATE |
| analyst_ivanova | Да | Наследует | Наследует | readonly | readonly |
| app_backend | Да | Наследует | Наследует | app | app |
| eshop_manager | Нет | Да | Да | SELECT, INSERT, UPDATE | SELECT, INSERT, UPDATE |
| eshop_report | Нет | Да | Да | SELECT | SELECT |

Права в таблице — GRANT, фактический доступ дополнительно ограничен RLS. У backend есть USAGE на последовательности. Политики:

```sql
ALTER TABLE customers ENABLE ROW LEVEL SECURITY;
CREATE POLICY customers_by_region ON customers
  FOR SELECT TO eshop_readonly
  USING (region = current_setting('app.current_region', true));

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY orders_active_backend ON orders
  FOR SELECT TO eshop_app
  USING (status IN ('pending','processing'));
CREATE POLICY orders_readonly ON orders
  FOR SELECT TO eshop_readonly USING (true);
CREATE POLICY orders_manager ON orders
  TO eshop_manager USING (true) WITH CHECK (true);
```

RBAC определяет роли и привилегии, RLS ограничивает строки по атрибуту региона. Default-deny: если подходящей политики нет, пользователь без BYPASSRLS не получает доступа к строкам. Поэтому текущая учебная схема не даёт backend записывать orders (нет INSERT/UPDATE policy), а чтение customers для app не покрыто политикой. Это сознательно не выдаётся за готовую production-модель. Кроме того, произвольный параметр региона не является надёжным источником авторизации; в реальной системе регион определяется доверенной серверной логикой. Представление orders_summary требует отдельного анализа RLS и security_invoker.

Факты: аналитик увидел 2 московских и 1 петербургского клиента, INSERT отклонён; backend увидел два активных заказа в исходной базе. См. [проверки](reports/lab_02/tests.log), [запрет](reports/lab_02/denied.log).

## 3. Резервное копирование и восстановление (лаб. 3–4)

Целевые, а не измеренные RPO = 5 мин и RTO = 60 мин.

| Уровень | Инструмент | Периодичность (план) | Хранение (план) |
|---|---|---|---|
| Логический | pg_dump -Fc | Ежедневно | 14 дней |
| Глобальные объекты | pg_dumpall --globals-only | Еженедельно и при смене ролей | 4 недели |
| Физический кластер | pg_basebackup -Fp -Xs | Еженедельно | 4 недели |
| WAL | archive_command | Непрерывно | Не меньше срока соответствующего basebackup |

Локально созданы plain/custom/directory, schema/data-only, globals и физическая копия. pg_verifybackup: backup successfully verified; архиватор: archived_count=5, failed_count=0 на момент замера. Реальные дампы остаются локально. 3-2-1 и шифрование внешних копий — рекомендации, не подтверждённая практика стенда.

Восстановление: определить масштаб потери, остановить затронутую запись, выбрать безопасную точку, восстановить в отдельную БД, сверить количество строк, PK/FK и бизнес-операции, согласовать открытие записи. Выборочно возвращена order_items (4 строки), полный restore вернул 3 заказа и 4 позиции. PITR в лаб. 4 симулирован логической копией; реальный replay WAL до recovery_target_time не запускался. [Регламент](reports/lab_03/backup_policy.md), [проверка физической копии](reports/lab_03/verifybackup.txt), [runbook](reports/lab_04/failover_runbook.md), [результаты восстановления](reports/lab_04/restore.txt).

## 4. Мониторинг (лаб. 5)

| Метрика | Фактический замер лаб. 5 | Учебный порог |
|---|---|---|
| Cache hit ratio | 99,96% | < 95% |
| Dead tuples orders | 2 из 5 версий (40%) | > 20% |
| Idle in transaction после эксперимента | 0 | > 5 мин |
| Клиентские соединения | 1 из 100 | > 80% |
| Медленный запрос | 702,234 мс (pg_sleep) | log_min_duration_statement=500 мс |

Блокировка зафиксирована: blocker 474 (idle in transaction), blocked 481 (Lock). Cancel вернул true, но блокировка сохранилась; ROLLBACK снял её. В products появилось 60 dead tuples, после VACUUM — 0; размер остался 8192 байт, поскольку место переиспользуется. VACUUM FULL переписывает таблицу с эксклюзивной блокировкой. [Метрики](reports/lab_05/health.txt), [эксперимент](reports/lab_05/locks.txt), [журнал](reports/lab_05/slow.log).

## 5. Анализ и оптимизация (лаб. 6–7)

На синтетических 200 000 заказов / 600 000 позиций сравнили запрос по региону MSK и последним 30 дням (EXPLAIN ANALYZE BUFFERS).

| Показатель | До | После |
|---|---:|---:|
| Execution Time, мс | 58,341 | 17,558 |
| Shared buffer accesses, верхний узел | 7474 | 4487 |

Ускорение 3,32 раза в конкретном измерении. План после индексов читает меньше страниц; кэш и разные условия запусков влияют на результат. [До](reports/lab_06/before_indexes.txt), [после](reports/lab_06/after_indexes.txt), [топ запросов](reports/lab_06/top_queries.txt).

| Индекс | Тип | Обоснование |
|---|---|---|
| idx_customers_region | B-tree | Селективный фильтр по региону |
| idx_orders_created_at | B-tree | Диапазон даты |
| idx_orders_customer_id | B-tree | FK и JOIN |
| idx_order_items_order | B-tree | FK и JOIN |
| idx_orders_active | Частичный B-tree | Только pending/processing |
| idx_orders_status_created | Составной B-tree | Равенство status, затем диапазон created_at |
| idx_order_items_product | B-tree | FK и фильтр product_id, создан CONCURRENTLY |
| idx_customers_email_lower | Функциональный | LOWER(email) |
| idx_products_name_lower | Функциональный | LOWER(name) |
| idx_orders_total_amount | B-tree | Сортировка по сумме |

Полный индекс статуса 1400 КБ, частичный 88 КБ. Autovacuum: scale_factor=0.01 для orders, analyze_scale_factor=0.005; после превышения порога dead tuples 5000 → 0, autovacuum_count 1 → 2. PgBouncer в режиме transaction, default_pool_size=10, reserve_pool_size=5; 50 клиентов, 30 с на каждый вариант.

| Показатель | Напрямую | Через PgBouncer |
|---|---:|---:|
| Backend-процессы | 51 | 10 |
| TPS | 18806,90 | 15115,80 |
| Средняя задержка, мс | 2,659 | 3,308 |

Пулер ограничивает серверные процессы, но не гарантирует увеличение TPS: в данном тесте пропускная способность снизилась. [Обоснование](reports/lab_07/pgbouncer_justification.md), [SHOW POOLS](reports/lab_07/show_pools.txt).

## 6. Информационная безопасность (лаб. 8)

- pgAudit 18.1 загружен при старте; аудит WRITE/DDL/ROLE, отдельная объектная проверка READ. Сессионные настройки не означают постоянный аудит всех подключений.
- TLS 1.3, соединение app_backend без TLS отклонено правилами hostssl/hostnossl reject. Сертификат самоподписанный; для production нужен доверенный CA и проверка имени.
- pgcrypto: 20 000 из 20 000 телефонов успешно зашифрованы и расшифрованы, открытый phone заменён на ***. Ключ в публичные материалы не включён.
- ПДн: ФИО, email, телефон относятся к иным (общим) персональным данным; уровень защищённости зависит от модели угроз и характеристик ИСПДн, автоматически УЗ-3 назначать нельзя. На синтетическом стенде соответствие 152-ФЗ не заявляется.

Фрагмент реального лога аудита:
```text
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,1,1,WRITE,INSERT,TABLE,public.customers,"INSERT INTO customers(name,email,region) VALUES ('Аудит-тест','audit@test.com','MSK')",<not logged>
```

[Аудит](reports/lab_08/pgaudit.log), [TLS](reports/lab_08/tls_connections.txt), [шифрование](reports/lab_08/crypto.txt), [чек-лист](reports/lab_08/ib_checklist.md).

## 7. Миграции Flyway (лаб. 9–10)

Версионированный V-файл после применения неизменяем; изменение V002 в опыте вызвало checksum mismatch. Возврат оригинала восстановил validate. Повторяемый R__ файл переисполняется при изменении checksum. Baseline 1 регистрирует уже созданную схему, не выполняет V001 SQL.

| Версия | Описание | Фактический статус |
|---|---|---|
| 1 | initial_eshop_schema | Baseline |
| 002 | Категории | Success |
| 003 | Промокоды | Success |
| 004 | Баллы покупателей | Success |
| 005 | Ошибочный manager_id NOT NULL | Ошибка, транзакция откатилась, файл отозван |
| 006 | Безопасное заполнение manager_id | Success |
| 007 | confirmed_at | Success |
| 008 | full_name | Success |
| R__ | orders_summary_view | Success, обновлено |

Фактический flyway info:
```text
Flyway Community Edition 13.15.0 by Redgate

See release notes here: https://help.red-gate.com/help/flyway-cli13/help_15.aspx?topic=release-notes-and-older-versions/release-notes-for-flyway-engine
Environment: default
Database: jdbc:postgresql:******** (PostgreSQL 18.7)

You are not signed in to Flyway, to sign in please run auth
Schema version: 008

+------------+---------+-----------------------------+----------+---------------------+------------+----------+
| Category   | Version | Description                 | Type     | Installed On        | State      | Undoable |
+------------+---------+-----------------------------+----------+---------------------+------------+----------+
|            | 1       | initial_eshop_schema        | BASELINE | 2026-12-17 07:55:49 | Baseline   | No       |
| Versioned  | 002     | add product categories      | SQL      | 2026-12-17 07:56:27 | Success    | No       |
| Versioned  | 003     | create promo codes          | SQL      | 2026-12-17 07:56:32 | Success    | No       |
| Repeatable |         | orders summary view         | SQL      | 2026-12-17 07:56:34 | Superseded |          |
| Versioned  | 004     | add customer loyalty points | SQL      | 2026-12-17 07:56:43 | Success    | No       |
| Versioned  | 006     | safe manager id             | SQL      | 2026-12-17 07:56:54 | Success    | No       |
| Versioned  | 007     | confirmed at                | SQL      | 2026-12-17 07:56:57 | Success    | No       |
| Versioned  | 008     | customer full name          | SQL      | 2026-12-17 07:57:01 | Success    | No       |
| Repeatable |         | orders summary view         | SQL      | 2026-12-17 07:57:01 | Success    |          |
+------------+---------+-----------------------------+----------+---------------------+------------+----------+
```

[Migration Plan V003](reports/lab_09/migration_plan_V003.md), [runbook](reports/lab_09/runbook_V003.md), [checksum mismatch](reports/lab_09/checksum_mismatch.txt), [SQL-миграции](migrations/).

## 8. Zero-downtime и rollback (лаб. 10)

| Операция | Опасный вариант | Более безопасный паттерн |
|---|---|---|
| ADD NOT NULL | NOT NULL без значения для непустой таблицы | Nullable → backfill → CHECK NOT VALID → VALIDATE → NOT NULL |
| RENAME COLUMN | Немедленное удаление старого имени из API | Expand → двойная запись/совместимость → backfill → contract |
| CREATE INDEX | Обычный CREATE INDEX блокирует запись | CREATE INDEX CONCURRENTLY |
| DROP TABLE | Немедленный DROP без проверки | Проверка зависимостей, архив, согласованный DROP |
| ALTER TYPE | Перезапись большой таблицы | Новая колонка, backfill, совместимость и переключение |

V005 завершилась ошибкой contains null values, PostgreSQL откатил транзакцию. Файл выведен из набора миграций, V006 добавила nullable manager_id, заполнила 0 и ввела NOT NULL. V007 заполнила confirmed_at из created_at (в отличие от DEFAULT now() на всех исторических строках); V008 перенесла name в full_name и обновила представление. Это учебная последовательность: production требует отдельных релизов, батчей и контроля lock_timeout; не заявляется полное отсутствие простоя.

Проверено: manager_nulls=0, confirmed_nulls=0, matching_times=200000, name_nulls=0, idx_orders_total_amount valid=true. VACUUM FULL и REINDEX CONCURRENTLY выполнены. [Ошибка V005](reports/lab_10/v005_failed.txt), [результаты](reports/lab_10/verification.txt), [финальная схема](reports/lab_10/eshop_final_schema.sql).

## 9. Выводы и статус

Практические эксперименты показывают, что резервное копирование требует проверки восстановления, права на уровне таблиц отличаются от RLS, индексы выбираются по характеру нагрузки, пулер снижает число соединений ценой компромиссов, а миграции требуют проверки и плана исправления. DBeaver 26.3.0 установлен, соединения с chinook и eshop подтверждены; [ERD итоговой схемы](reports/lab_02/dbeaver_eshop_final_erd.png) сформирована в DBeaver. Часть самостоятельных экспериментов не проведена. Устная защита не выполнена.

Все 10 отчётов: [перечень](reports/README.md).
