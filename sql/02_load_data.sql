-- Purpose : Load the 8 CSV files into the tables made by script 01

USE olist_db;


-- 1) customers

TRUNCATE TABLE customers;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, @customer_state)
SET customer_state = TRIM(TRAILING '\r' FROM @customer_state);



-- 2) sellers

TRUNCATE TABLE sellers;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_sellers_dataset.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, @seller_state)
SET seller_state = TRIM(TRAILING '\r' FROM @seller_state);



-- 3) category_translation

TRUNCATE TABLE category_translation;

LOAD DATA LOCAL INFILE 'YOUR_PATH/product_category_name_translation.csv'
INTO TABLE category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_category_name, @product_category_name_english)
SET product_category_name_english = TRIM(TRAILING '\r' FROM @product_category_name_english);


-- 4) products
--    CSV column order: product_id, category, name_lenght, description_lenght,
--    photos_qty, weight_g, length_cm, height_cm, width_cm

TRUNCATE TABLE products;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, @category, @name_len, @desc_len, @photos, @weight, @length, @height, @width)
SET product_category_name       = NULLIF(@category, ''),
    product_name_length         = NULLIF(@name_len, ''),
    product_description_length  = NULLIF(@desc_len, ''),
    product_photos_qty          = NULLIF(@photos, ''),
    product_weight_g            = NULLIF(@weight, ''),
    product_length_cm           = NULLIF(@length, ''),
    product_height_cm           = NULLIF(@height, ''),
    product_width_cm            = NULLIF(TRIM(TRAILING '\r' FROM @width), '');


-- 5) orders

TRUNCATE TABLE orders;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_orders_dataset.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, @purchase, @approved, @carrier, @delivered, @estimated)
SET order_purchase_timestamp      = NULLIF(@purchase, ''),
    order_approved_at             = NULLIF(@approved, ''),
    order_delivered_carrier_date  = NULLIF(@carrier, ''),
    order_delivered_customer_date = NULLIF(@delivered, ''),
    order_estimated_delivery_date = NULLIF(TRIM(TRAILING '\r' FROM @estimated), '');



-- 6) order_items

TRUNCATE TABLE order_items;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id, @shipping_limit, price, @freight)
SET shipping_limit_date = NULLIF(@shipping_limit, ''),
    freight_value       = TRIM(TRAILING '\r' FROM @freight);


-- 7) order_payments

TRUNCATE TABLE order_payments;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_order_payments_dataset.csv'
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, payment_sequential, payment_type, payment_installments, @payment_value)
SET payment_value = TRIM(TRAILING '\r' FROM @payment_value);


-- 8) order_reviews

TRUNCATE TABLE order_reviews;

LOAD DATA LOCAL INFILE 'YOUR_PATH/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(review_id, order_id, review_score, @title, @message, @created, @answered)
SET review_comment_title    = NULLIF(@title, ''),
    review_comment_message  = NULLIF(@message, ''),
    review_creation_date    = NULLIF(@created, ''),
    review_answer_timestamp = NULLIF(TRIM(TRAILING '\r' FROM @answered), '');


-- Final proof: how many rows are in each table?

SELECT 'customers'            AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'sellers',               COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation',  COUNT(*) FROM category_translation
UNION ALL SELECT 'products',              COUNT(*) FROM products
UNION ALL SELECT 'orders',                COUNT(*) FROM orders
UNION ALL SELECT 'order_items',           COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',        COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',         COUNT(*) FROM order_reviews;
