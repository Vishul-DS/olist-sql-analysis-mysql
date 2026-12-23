-- THE 12 QUERIES
--   Q1   How big is the business
--   Q2   What happens to orders
--   Q3   How does revenue change month by month
--   Q4   Which categories earn the most
--   Q5   Which states bring the most revenue
--   Q6   Who are the top sellers, and are their customers happy
--   Q7   How do customers pay
--   Q8   Where are deliveries slow or late
--   Q9   Do late deliveries make customers unhappy
--   Q10  Do customers come back
--   Q11  How much revenue comes from the best customers
--   Q12  What is the top category in each state

USE olist_db;

-- Q1 How big is the business
-- Business question : What are the headline numbers: orders, customers,
--                     sellers, revenue and average order value?

SELECT COUNT(DISTINCT o.order_id)                              AS total_orders,  
       COUNT(DISTINCT c.customer_unique_id)                    AS unique_customers, 
       COUNT(DISTINCT oi.seller_id)                            AS active_sellers,
       ROUND(SUM(oi.price), 2)                                 AS product_revenue,
       ROUND(SUM(oi.freight_value), 2)                         AS freight_revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2)    AS avg_order_value  
FROM orders AS o
JOIN customers   AS c  ON o.customer_id = c.customer_id  
JOIN order_items AS oi ON o.order_id    = oi.order_id
WHERE o.order_status = 'delivered';

-- Q2  What happens to orders
-- Business question : How many orders are delivered, cancelled, shipped and so
SELECT order_status,
       COUNT(*)                                          AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_orders  
FROM orders
GROUP BY order_status  
ORDER BY orders DESC;

-- Q3 How does revenue change month by month
-- Business question : Is the business growing, and is there a seasonal
--                     pattern?

WITH monthly AS (  
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')  AS order_month,  
           COUNT(DISTINCT o.order_id)                        AS orders,
           ROUND(SUM(oi.price), 2)                           AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
)
SELECT order_month,
       orders,
       revenue,
       LAG(revenue) OVER (ORDER BY order_month)                         AS prev_month_revenue, 
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
                 / LAG(revenue) OVER (ORDER BY order_month), 1)         AS mom_growth_pct,
       ROUND(SUM(revenue) OVER (ORDER BY order_month), 2)               AS running_total_revenue  
FROM monthly
ORDER BY order_month;

-- Q4  Which categories earn the most
-- Business question : Which product categories bring the most revenue?

SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')  AS category,  
       COUNT(DISTINCT oi.order_id)                                                     AS orders,
       ROUND(SUM(oi.price), 2)                                                         AS revenue,
       ROUND(100 * SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 2)                      AS pct_of_total_revenue  
FROM orders AS o
JOIN order_items AS oi ON o.order_id = oi.order_id
JOIN products    AS p  ON oi.product_id = p.product_id
LEFT JOIN category_translation AS t ON p.product_category_name = t.product_category_name  
WHERE o.order_status = 'delivered'
GROUP BY COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')
ORDER BY revenue DESC  
LIMIT 10;

-- Q5 Which states bring the most revenue
-- Business question : Where do our customers live, and which states bring the

SELECT c.customer_state,
       COUNT(DISTINCT o.order_id)                                  AS orders,
       COUNT(DISTINCT c.customer_unique_id)                        AS customers,  
       ROUND(SUM(oi.price), 2)                                     AS revenue,
       ROUND(100 * SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 2)  AS pct_of_total_revenue  
FROM orders AS o
JOIN customers   AS c  ON o.customer_id = c.customer_id
JOIN order_items AS oi ON o.order_id    = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY revenue DESC 
LIMIT 10;

-- Q6 Who are the top sellers, and are their customers happy
-- Business question : Which sellers earn the most revenue, and what is their
--                     average review score?

WITH order_review AS ( 
    SELECT order_id,
           AVG(review_score) AS avg_review
    FROM order_reviews
    GROUP BY order_id
)
SELECT oi.seller_id,
       s.seller_state,
       COUNT(DISTINCT oi.order_id)  AS orders,
       ROUND(SUM(oi.price), 2)      AS revenue,
       ROUND(AVG(r.avg_review), 2)  AS avg_review_score
FROM order_items AS oi
JOIN orders  AS o ON oi.order_id  = o.order_id
JOIN sellers AS s ON oi.seller_id = s.seller_id
LEFT JOIN order_review AS r ON oi.order_id = r.order_id  
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id, s.seller_state
HAVING COUNT(DISTINCT oi.order_id) >= 30  
ORDER BY revenue DESC
LIMIT 10;


-- Q7 How do customers pay
-- Business question : Which payment methods are used, and how much do
--                     customers spend with each?

SELECT payment_type,
       COUNT(*)                                          AS payments,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_payments,  
       ROUND(AVG(payment_value), 2)                      AS avg_payment_value,
       ROUND(AVG(payment_installments), 1)               AS avg_installments
FROM order_payments
GROUP BY payment_type  
ORDER BY payments DESC;

-- Q8 Where are deliveries slow or late
-- Business question : How many days does delivery take in each state, and what
--                     percentage of orders arrive late?

SELECT c.customer_state,
       COUNT(*)                                                              AS delivered_orders,
       ROUND(AVG(DATEDIFF(o.order_delivered_customer_date,  
                          o.order_purchase_timestamp)), 1)                   AS avg_delivery_days,
       ROUND(100 * SUM(CASE WHEN o.order_delivered_customer_date 
                                 > o.order_estimated_delivery_date
                            THEN 1 ELSE 0 END) / COUNT(*), 2)                AS late_pct
FROM orders AS o
JOIN customers AS c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL  
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC;

-- Q9  Do late deliveries make customers unhappy
-- Business question : Is there a link between a late delivery and a low review
--                     score?

WITH order_review AS (  
    SELECT order_id,
           AVG(review_score) AS avg_review
    FROM order_reviews
    GROUP BY order_id
)
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date  
            THEN 'Late'
            ELSE 'On time or early'
       END                           AS delivery_result,
       COUNT(*)                      AS orders,
       ROUND(AVG(r.avg_review), 2)   AS avg_review_score
FROM orders AS o
JOIN order_review AS r ON o.order_id = r.order_id 
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_result  -- GROUP BY the label
ORDER BY avg_review_score DESC;

-- Q10  Do customers come back
-- Business question : What share of customers buy only once, twice, or three
--                     or more times?

WITH customer_orders AS (  
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    JOIN customers AS c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT CASE WHEN order_count = 1 THEN '1 order (one-time)' 
            WHEN order_count = 2 THEN '2 orders'
            ELSE '3 or more orders'
       END                                               AS customer_type,
       COUNT(*)                                          AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_customers
FROM customer_orders
GROUP BY customer_type  
ORDER BY MIN(order_count);


-- Q11 How much revenue comes from the best customers
-- Business question : Do the top 20% of customers bring most of the revenue?

WITH customer_spend AS (  
    SELECT c.customer_unique_id,
           SUM(oi.price) AS total_spend
    FROM orders AS o
    JOIN customers   AS c  ON o.customer_id = c.customer_id
    JOIN order_items AS oi ON o.order_id    = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),  
spend_groups AS (
    SELECT customer_unique_id,
           total_spend,
           NTILE(5) OVER (ORDER BY total_spend DESC) AS spend_group  
    FROM customer_spend
)
SELECT spend_group,
       COUNT(*)                                                   AS customers,
       ROUND(MIN(total_spend), 2)                                 AS min_spend,
       ROUND(MAX(total_spend), 2)                                 AS max_spend,
       ROUND(SUM(total_spend), 2)                                 AS revenue,
       ROUND(100 * SUM(total_spend) / SUM(SUM(total_spend)) OVER (), 2) AS pct_of_revenue
FROM spend_groups
GROUP BY spend_group
ORDER BY spend_group;

-- Q12  What is the top category in each state
-- Business question : Does every state buy the same things, or does the best-
--                     selling category differ by state?

WITH state_category AS (  
    SELECT c.customer_state,
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM orders AS o
    JOIN customers   AS c  ON o.customer_id = c.customer_id
    JOIN order_items AS oi ON o.order_id    = oi.order_id
    JOIN products    AS p  ON oi.product_id = p.product_id
    LEFT JOIN category_translation AS t ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_state,
             COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')
),
ranked AS (
    SELECT customer_state,
           category,
           revenue,
           ROW_NUMBER() OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS category_rank  -- ROW_NUMBER: rank inside each state
    FROM state_category
)
SELECT customer_state,
       category      AS top_category,
       ROUND(revenue, 2) AS revenue
FROM ranked
WHERE category_rank = 1  -- keep only the number 1 category
ORDER BY revenue DESC;
