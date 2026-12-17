# Лабораторная №8 — TLS и шифрование

# ИБ-чек-лист eshop

- Роли readonly/app/DBA и RLS проверены в лаб. 02.
- TLS включён, для app_backend TCP без TLS отклонён; самоподписанный сертификат учебный.
- PostgreSQL доступен с хоста только через 127.0.0.1:55432.
- pgcrypto: телефоны зашифрованы, совпадение проверено, открытые значения замаскированы.
- Тестовый ключ находится в учебном SQL; в production требуется внешнее хранилище ключей.
- pgAudit 18.1 установлен; сессионный и объектный аудит проверены.
- Хранение журналов, шифрование архивов, локализация, согласия и уровень защищённости требуют отдельной оценки; это синтетические данные, не заявление о соответствии 152-ФЗ.

## TLS
```text
 ssl | version |         cipher         
-----+---------+------------------------
 t   | TLSv1.3 | TLS_AES_256_GCM_SHA384
(1 row)

psql: error: connection to server at "127.0.0.1", port 5432 failed: FATAL:  pg_hba.conf rejects connection for host "127.0.0.1", user "app_backend", database "eshop", no encryption

```

## pgcrypto
```text
CREATE EXTENSION
ALTER TABLE
UPDATE 20000
UPDATE 20000
 encrypted_count | verified 
-----------------+----------
           20000 |    20000
(1 row)

  id   |     name     |     phone      |   decrypted    
-------+--------------+----------------+----------------
 19937 | Клиент 19937 | +7-900-0019937 | +7-900-0019937
     1 | Клиент 1     | +7-900-0000001 | +7-900-0000001
     2 | Клиент 2     | +7-900-0000002 | +7-900-0000002
(3 rows)

UPDATE 20000
SET
SET
    name    | phone |     encrypted_prefix     
------------+-------+--------------------------
 Клиент 29  | ***   | c30d04070302210faac8e12a
 Клиент 71  | ***   | c30d040703027c0a6230a4f2
 Клиент 101 | ***   | c30d04070302d21b8c532b51
(3 rows)

RESET

```

## pgAudit
```text
  shared_preload_libraries  
----------------------------
 pg_stat_statements,pgaudit
(1 row)

CREATE EXTENSION
 extname | extversion 
---------+------------
 pgaudit | 18.1
(1 row)

2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,1,1,WRITE,INSERT,TABLE,public.customers,"INSERT INTO customers(name,email,region) VALUES ('Аудит-тест','audit@test.com','MSK')",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,2,1,WRITE,UPDATE,TABLE,public.customers,UPDATE customers SET phone='+7-999-999-99-99' WHERE email='audit@test.com',<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,3,1,WRITE,DELETE,TABLE,public.customers,DELETE FROM customers WHERE email='audit@test.com',<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,4,1,DDL,CREATE SEQUENCE,SEQUENCE,public.audit_test_table_id_seq,"CREATE TABLE audit_test_table(id serial PRIMARY KEY,val text)",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,4,1,DDL,CREATE TABLE,TABLE,public.audit_test_table,"CREATE TABLE audit_test_table(id serial PRIMARY KEY,val text)",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,4,1,DDL,CREATE INDEX,INDEX,public.audit_test_table_pkey,"CREATE TABLE audit_test_table(id serial PRIMARY KEY,val text)",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,4,1,DDL,ALTER SEQUENCE,SEQUENCE,public.audit_test_table_id_seq,"CREATE TABLE audit_test_table(id serial PRIMARY KEY,val text)",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,TABLE,public.audit_test_table,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,SEQUENCE,public.audit_test_table_id_seq,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,DEFAULT VALUE,for public.audit_test_table.id,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,TABLE CONSTRAINT,audit_test_table_id_not_null on public.audit_test_table,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,TABLE CONSTRAINT,audit_test_table_pkey on public.audit_test_table,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,5,1,DDL,DROP TABLE,INDEX,public.audit_test_table_pkey,DROP TABLE audit_test_table,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,6,1,ROLE,CREATE ROLE,,,CREATE ROLE eshop_auditor,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: SESSION,7,1,ROLE,GRANT,TABLE,,"GRANT SELECT ON customers,orders TO eshop_auditor",<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: OBJECT,8,1,READ,SELECT,TABLE,public.customers,SELECT count(*) FROM customers,<not logged>
2026-12-17 07:54:00 UTC [59] postgres@eshop LOG:  AUDIT: OBJECT,8,1,READ,SELECT,TABLE,public.customers,SELECT count(*) FROM customers,<not logged>
2026-12-17 07:58:48 UTC [444] postgres@eshop LOG:  AUDIT: OBJECT,1,1,READ,SELECT,TABLE,public.customers,SELECT count(*) FROM customers,<not logged>

```
Обновлённый ИБ-чек-лист: ib_checklist.md.

## Артефакты

- [ib_checklist.md](lab_08/ib_checklist.md)
- [pgaudit_extension.txt](lab_08/pgaudit_extension.txt)
- [pgaudit.log](lab_08/pgaudit.log)
- [analyst_audit.log](lab_08/analyst_audit.log)
- [analyst_audit.txt](lab_08/analyst_audit.txt)
- [tls_connections.txt](lab_08/tls_connections.txt)
- [tls.txt](lab_08/tls.txt)
- [crypto.txt](lab_08/crypto.txt)
