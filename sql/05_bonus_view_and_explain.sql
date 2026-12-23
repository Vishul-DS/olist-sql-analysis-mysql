-- Purpose : OPTIONAL bonus. Shows two professional skills:
--           (1) a VIEW (a saved, reusable query)
--           (2) EXPLAIN (how MySQL plans to run a query)

USE olist_db;

-- PART 1 | Create a view: "one row per delivered item"
-- WHY: the logic "orders + items + only delivered" is repeated in many queries.
--      A view stores it once, so later queries are shorter and consistent.
CREATE OR REPLACE VIEW v_delivered_sales AS
SELECT o.order_id,
       o.customer_id,
       o.order_purchase_timestamp,
       oi.product_id,
       oi.seller_id,
       oi.price,
       oi.freight_value
FROM orders AS o
JOIN order_items AS oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';

-- PART 2 | Proof step: the view must give the SAME numbers as Q1
-- Compare: total_orders and product_revenue must equal Q1's total_orders and product_revenue.
SELECT COUNT(DISTINCT order_id) AS total_orders,
       ROUND(SUM(price), 2)     AS product_revenue
FROM v_delivered_sales;

-- PART 3 | Which indexes exist on the orders table? (created in script 01)

SHOW INDEX FROM orders;

-- PART 4 | EXPLAIN a selective filter (few rows match)
-- Look at: type (expect ref), key (expect idx_orders_status), rows (a small number)

EXPLAIN
SELECT COUNT(*)
FROM orders
WHERE order_status = 'canceled';

-- PART 5 | EXPLAIN a NON-selective filter (about 97 of 100 orders match)
-- Look at: rows (a large number). MySQL may scan many rows, because an index
-- helps most when the filter selects only a small part of the table.
-- ---------------------------------------------------------------------
EXPLAIN
SELECT COUNT(*)
FROM orders
WHERE order_status = 'delivered';
