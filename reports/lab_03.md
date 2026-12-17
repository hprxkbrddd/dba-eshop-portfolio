# Лабораторная №3 — резервное копирование

Дата: 2026-12-17

Созданы plain, custom, schema/data-only, directory и physical backup; роли выгружены без паролей, архивирование проверено. Скрипт ежедневного бэкапа запущен, очистка старых файлов демонстрируется в режиме dry-run. date формирует timestamp имени, -mtime +14 выбирает файлы старше 14 полных суток; для 30 дней — +30.

## basebackup.log

```text
waiting for checkpoint
   68/42344 kB (0%), 0/1 tablespace
42355/42355 kB (100%), 0/1 tablespace
42355/42355 kB (100%), 1/1 tablespace

```

## archive.log

```text
 pg_switch_wal 
---------------
 0/5000000
(1 row)

 archived_count | failed_count |            last_archived_wal             
----------------+--------------+------------------------------------------
              5 |            0 | 000000010000000000000004.00000028.backup
(1 row)


```

## backup_script.log

```text
Готово: daily/eshop_20261217_1046.dump

```

## Проверка физической копии
```text
backup successfully verified

```

## Артефакты

- [archive.log](lab_03/archive.log)
- [basebackup.log](lab_03/basebackup.log)
- [dump_list.txt](lab_03/dump_list.txt)
- [verifybackup.txt](lab_03/verifybackup.txt)
- [backup_policy.md](lab_03/backup_policy.md)
- [backup_eshop.sh](lab_03/backup_eshop.sh)
- [backup_script.log](lab_03/backup_script.log)
- [eshop_schema.sql](lab_03/eshop_schema.sql)
