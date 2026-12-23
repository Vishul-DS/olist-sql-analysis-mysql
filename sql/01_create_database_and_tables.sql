DROP DATABASE IF EXISTS olist_db;

CREATE DATABASE olist_db DEFAULT CHARACTER SET utf8mb4;

USE olist_db;

-- 1) customers : one customer record for each ORDER

CREATE TABLE customers (
    customer_id               VARCHAR(32)  NOT NULL,
    customer_unique_id        VARCHAR(32)  NOT NULL,
    customer_zip_code_prefix  VARCHAR(10),        
    customer_city             VARCHAR(100),
    customer_state            CHAR(2),
    PRIMARY KEY (customer_id),
    INDEX idx_customers_unique (customer_unique_id),
    INDEX idx_customers_state  (customer_state)
);

-- 2) orders : one row per order (the "centre" of the whole database)

CREATE TABLE orders (
    order_id                       VARCHAR(32) NOT NULL,
    customer_id                    VARCHAR(32) NOT NULL,
    order_status                   VARCHAR(20) NOT NULL,
    order_purchase_timestamp       DATETIME,
    order_approved_at              DATETIME NULL,
    order_delivered_carrier_date   DATETIME NULL,
    order_delivered_customer_date  DATETIME NULL,
    order_estimated_delivery_date  DATETIME NULL,
    PRIMARY KEY (order_id),
    INDEX idx_orders_customer (customer_id),
    INDEX idx_orders_status   (order_status),
    INDEX idx_orders_purchase (order_purchase_timestamp)
);

-- 3) order_items : one row per ITEM inside an order

CREATE TABLE order_items (
    order_id             VARCHAR(32)   NOT NULL,
    order_item_id        INT           NOT NULL,     
    product_id           VARCHAR(32)   NOT NULL,
    seller_id            VARCHAR(32)   NOT NULL,
    shipping_limit_date  DATETIME NULL,
    price                DECIMAL(10,2) NOT NULL,
    freight_value        DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    INDEX idx_items_product (product_id),
    INDEX idx_items_seller  (seller_id)
);

-- 4) order_payments : one row per PAYMENT. One order can have several

CREATE TABLE order_payments (
    order_id              VARCHAR(32)   NOT NULL,
    payment_sequential    INT           NOT NULL,
    payment_type          VARCHAR(20)   NOT NULL,
    payment_installments  INT           NOT NULL,
    payment_value         DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential)
);

-- 5) order_reviews : customer reviews (score 1 to 5)

CREATE TABLE order_reviews (
    review_id                VARCHAR(32) NOT NULL,
    order_id                 VARCHAR(32) NOT NULL,
    review_score             TINYINT     NOT NULL,
    review_comment_title     VARCHAR(255),
    review_comment_message   TEXT,
    review_creation_date     DATETIME NULL,
    review_answer_timestamp  DATETIME NULL,
    INDEX idx_reviews_order (order_id),
    INDEX idx_reviews_id    (review_id)
);
-- 6) products : one row per product

CREATE TABLE products (
    product_id                  VARCHAR(32)  NOT NULL,
    product_category_name       VARCHAR(100) NULL,     -- Portuguese name
    product_name_length         INT NULL,
    product_description_length  INT NULL,
    product_photos_qty          INT NULL,
    product_weight_g            INT NULL,
    product_length_cm           INT NULL,
    product_height_cm           INT NULL,
    product_width_cm            INT NULL,
    PRIMARY KEY (product_id),
    INDEX idx_products_category (product_category_name)
);

-- 7) sellers : one row per seller

CREATE TABLE sellers (
    seller_id               VARCHAR(32)  NOT NULL,
    seller_zip_code_prefix  VARCHAR(10),
    seller_city             VARCHAR(100),
    seller_state            CHAR(2),
    PRIMARY KEY (seller_id)
);

-- 8) category_translation : Portuguese category name -> English name

CREATE TABLE category_translation (
    product_category_name          VARCHAR(100) NOT NULL,
    product_category_name_english  VARCHAR(100) NOT NULL,
    PRIMARY KEY (product_category_name)
);

SHOW TABLES;
