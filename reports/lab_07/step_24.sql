CREATE INDEX idx_customers_email_lower ON customers(LOWER(email));
ANALYZE customers;   -- собрать статистику по выражению
