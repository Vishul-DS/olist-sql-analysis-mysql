-- Purpose : Check data quality BEFORE analysing. Good analysts always do this.
-- THE 10 CHECKS
--   C1  Did every CSV file load completely
--   C2  What time period does the data cover
--   C3  Which order statuses exist and how common is each
--   C4  Which date columns have missing values (NULL)
--   C5  Orders marked delivered that have no delivery date
--   C6  Are reviews unique
--   C7  Orphan rows (rows that point to something that does not exist)
--   C8  Products with a missing or untranslated category
--   C9  Do prices and shipping values look sensible
--   C10 Which payment types and review scores exist

--   C1  Did every CSV file load completely
USE olist_db;
SELECT * FROM customers LIMIT 5;
DESCRIBE customers;

SELECT * FROM orders LIMIT 5;
DESCRIBE orders;

SELECT * FROM order_items LIMIT 5;
DESCRIBE order_items;

SELECT * FROM order_payments LIMIT 5;
DESCRIBE order_payments;

SELECT * FROM order_reviews LIMIT 5;
DESCRIBE order_reviews;

SELECT * FROM products LIMIT 5;
DESCRIBE products;

SELECT * FROM sellers LIMIT 5;
DESCRIBE sellers;

SELECT * FROM category_translation LIMIT 5;
DESCRIBE category_translation;

-- Expect            : customers 99,441 · orders 99,441 · order_items 112,650 ·
--                     order_payments 103,886 · products 32,951 · sellers 3,095
--                     · category_translation 71 · order_reviews about 99,000

SELECT 'customers'            AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders',               COUNT(*) FROM orders  -- UNION ALL: stack the results
UNION ALL SELECT 'order_items',          COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*) FROM order_reviews
UNION ALL SELECT 'products',             COUNT(*) FROM products
UNION ALL SELECT 'sellers',              COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation;


-- ---------------------------------------------------------------------
-- C2 | What time period does the data cover
-- Why we run it     : Every trend you report depends on the date range. You
--                     must know where the data starts and ends before talking
--                     about growth.
-- Expect            : first order in 2016, last order in 2018
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C2
-- ---------------------------------------------------------------------
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;


-- ---------------------------------------------------------------------
-- C3 | Which order statuses exist and how common is each
-- Why we run it     : It tells us which orders are real sales. Later queries
--                     use only `delivered` orders, and this check proves that
--                     choice is reasonable.
-- Expect            : delivered is the vast majority (about 97 out of 100
--                     orders)
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C3
-- ---------------------------------------------------------------------
SELECT order_status,
       COUNT(*) AS orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;


-- ---------------------------------------------------------------------
-- C4 | Which date columns have missing values (NULL)
-- Why we run it     : A NULL date means the event has not happened (for
--                     example, not delivered yet). If you do not know where
--                     NULLs are, averages and date differences can silently go
--                     wrong.
-- Expect            : some orders have no delivery date (cancelled or not yet
--                     delivered orders)
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C4
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                        AS total_orders,
       COUNT(*) - COUNT(order_approved_at)             AS missing_approved_at,  -- total minus non-NULL = missing
       COUNT(*) - COUNT(order_delivered_carrier_date)  AS missing_carrier_date,
       COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivered_date
FROM orders;


-- ---------------------------------------------------------------------
-- C5 | Orders marked delivered that have no delivery date
-- Why we run it     : A contradiction in the data. We must exclude these rows
--                     whenever we calculate delivery time, otherwise the date
--                     maths fails.
-- Expect            : a very small number
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C5
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS delivered_but_no_delivery_date
FROM orders
WHERE order_status = 'delivered'  -- delivered only
  AND order_delivered_customer_date IS NULL;


-- ---------------------------------------------------------------------
-- C6 | Are reviews unique
-- Why we run it     : If one order can have two reviews, joining reviews to
--                     orders repeats the order and inflates every sum. This is
--                     the hidden trap behind queries 6 and 9.
-- Expect            : review_rows is bigger than distinct_orders_with_review
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C6
-- ---------------------------------------------------------------------
SELECT COUNT(*)                 AS review_rows,
       COUNT(DISTINCT review_id) AS distinct_review_ids,  -- DISTINCT: unique values only
       COUNT(DISTINCT order_id)  AS distinct_orders_with_review
FROM order_reviews;


-- ---------------------------------------------------------------------
-- C7 | Orphan rows (rows that point to something that does not exist)
-- Why we run it     : In real databases, links sometimes break. If an item
--                     points to an order that is missing, a join would
--                     silently drop it.
-- Expect            : items_without_order = 0 and orders_without_customer = 0.
--                     orders_without_items is a few hundred (cancelled or
--                     unavailable orders).
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C7
-- ---------------------------------------------------------------------
SELECT
    (SELECT COUNT(*)
       FROM order_items AS oi
       LEFT JOIN orders AS o ON oi.order_id = o.order_id  -- LEFT JOIN + IS NULL finds orphans
      WHERE o.order_id IS NULL)                      AS items_without_order,
    (SELECT COUNT(*)
       FROM orders AS o
       LEFT JOIN customers AS c ON o.customer_id = c.customer_id
      WHERE c.customer_id IS NULL)                   AS orders_without_customer,
    (SELECT COUNT(*)
       FROM orders AS o
       LEFT JOIN order_items AS oi ON o.order_id = oi.order_id
      WHERE oi.order_id IS NULL)                     AS orders_without_items;


-- ---------------------------------------------------------------------
-- C8 | Products with a missing or untranslated category
-- Why we run it     : If a category is missing and we use a plain join, those
--                     products vanish from the revenue report. This check
--                     shows how many are affected and justifies `LEFT JOIN`
--                     and `COALESCE` later.
-- Expect            : a few hundred products with no category, and 1 to 3
--                     categories without an English name
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C8
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                   AS products_total,
       COUNT(*) - COUNT(product_category_name)    AS products_without_category,
       (SELECT COUNT(DISTINCT p.product_category_name)
          FROM products AS p
          LEFT JOIN category_translation AS t  -- LEFT JOIN: keep products without translation
                 ON p.product_category_name = t.product_category_name
         WHERE p.product_category_name IS NOT NULL
           AND t.product_category_name IS NULL)   AS categories_without_english_name
FROM products;


-- ---------------------------------------------------------------------
-- C9 | Do prices and shipping values look sensible
-- Why we run it     : Negative or zero prices, or huge outliers, would distort
--                     every revenue number. A quick min / max / average
--                     catches this in seconds.
-- Expect            : minimum price above 0, no negative values, maximum price
--                     a few thousand
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C9
-- ---------------------------------------------------------------------
SELECT MIN(price)               AS min_price,
       MAX(price)               AS max_price,
       ROUND(AVG(price), 2)     AS avg_price,
       MIN(freight_value)       AS min_freight,
       MAX(freight_value)       AS max_freight
FROM order_items;


-- ---------------------------------------------------------------------
-- C10 | Which payment types and review scores exist
-- Why we run it     : We must know the allowed values before we group by them.
--                     Review scores must be only 1 to 5; anything else means
--                     bad data.
-- Expect            : payment types: credit_card, boleto, voucher, debit_card
--                     (plus a tiny not_defined). Scores: only 1, 2, 3, 4, 5.
-- Line-by-line explanation: docs/data_and_query_guide.md, Part F, check C10
-- ---------------------------------------------------------------------
SELECT payment_type, COUNT(*) AS payments
FROM order_payments
GROUP BY payment_type
ORDER BY payments DESC;

SELECT review_score, COUNT(*) AS reviews
FROM order_reviews
GROUP BY review_score
ORDER BY review_score;
