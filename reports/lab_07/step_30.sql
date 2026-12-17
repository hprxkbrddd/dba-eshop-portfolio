-- Обновляется индексированный столбец, поэтому UPDATE оставляет мёртвую версию каждой строки
UPDATE orders SET created_at = created_at + INTERVAL '1 second'
WHERE  id % 200 = 0;
