-- 0. Очистка.
--    TRUNCATE удаляет все строки 4 таблиц.
--    RESTART IDENTITY сбрасывает счётчики id: генератор ниже рассчитывает,
--    что id идут подряд с 1.
--    CASCADE очищает также таблицы, которые ссылаются на эти по FK.
TRUNCATE order_items, orders, products, customers RESTART IDENTITY CASCADE;
 
-- 1. Фиксированное зерно генератора random().
--    Одинаковое зерно -> одинаковая последовательность случайных чисел
--    -> у всех студентов одинаковые данные и сопоставимые планы.
--    Действует до конца сеанса. Скрипт выполнять целиком, в одном сеансе.
SELECT setseed(0.42);
 
-- 2. Клиенты: 20 000 строк.
--    generate_series(1, 20000) - источник 20 000 строк, g - номер строки.
--    email уникален (c1@..., c2@...) - так требует ограничение UNIQUE.
--    Регион: с вероятностью 5 % - 'MSK', иначе один из 4 регионов поровну.
--    Малая доля MSK нужна, чтобы фильтр region = 'MSK' был селективным
--    и индекс по region давал эффект.
INSERT INTO customers (name, email, region)
SELECT 'Клиент ' || g, 'c' || g || '@example.com',
       CASE WHEN random() < 0.05 THEN 'MSK'
            ELSE (ARRAY['SPB','NSK','EKB','KZN'])[1 + floor(random()*4)::int] END
FROM generate_series(1, 20000) g;
 
-- 3. Товары: 1 000 строк.
--    Цена 100..10 000, остаток 0..499.
--    Значения удовлетворяют CHECK (price > 0, stock_qty >= 0).
INSERT INTO products (name, price, stock_qty)
SELECT 'Товар ' || g,
       round((100 + random()*9900)::numeric, 2),
       floor(random()*500)::int
FROM generate_series(1, 1000) g;
 
-- 4. Заказы: 200 000 строк.
--    customer_id: случайный id из диапазона min(id) .. min(id) + 19 999.
--      Подзапрос (SELECT min(id) ...) выполняется 1 раз, random() - для каждой строки.
--    status: один из 5 значений, разрешённых CHECK-ограничением, поровну (по 20 %).
--    created_at: случайный момент за последние 2 года (730 дней).
--      За последние 30 дней попадает ~ 30/730 ~ 4 % заказов -
--      фильтр по дате селективный, индекс по created_at даёт эффект.
INSERT INTO orders (customer_id, status, total_amount, created_at)
SELECT (SELECT min(id) FROM customers) + floor(random()*20000)::int,
       (ARRAY['pending','processing','shipped','delivered','cancelled'])[1 + floor(random()*5)::int],
       round((random()*10000)::numeric, 2),
       now() - random() * interval '730 days'
FROM generate_series(1, 200000);
 
-- 5. Позиции заказов: 600 000 строк (по 3 на заказ).
--    FROM orders o, generate_series(1, 3) - декартово произведение:
--    каждый заказ повторяется 3 раза.
--    product_id - случайный товар, quantity 1..5, цена 1..5 000
--    (минимум 1 - чтобы округление не дало 0 и не нарушило CHECK unit_price > 0).
--    Самый долгий шаг: для каждой строки проверяются 2 внешних ключа.
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.id,
       (SELECT min(id) FROM products) + floor(random()*1000)::int,
       1 + floor(random()*5)::int,
       round((1 + random()*4999)::numeric, 2)
FROM orders o, generate_series(1, 3);
 
-- 6. Обновить статистику всех таблиц.
--    Без ANALYZE планировщик не знает о новом объёме и распределении данных,
--    оценки rows в планах будут неверными.
ANALYZE;
