/*
Project: SQL Business Analysis — Olist E-Commerce
File: 01_create_tables.sql

Purpose:
Create the SQL Server database structure used to load and analyze
the public Olist Brazilian E-Commerce dataset.

Architecture:

    Raw CSV Files
         |
         v
    stg schema
    Source-aligned staging tables
         |
         v
    core schema
    Typed and validated relational tables
         |
         v
    analytics schema
    KPI views and business analysis

Design Principle:
Source anomalies are preserved in staging and identified through
data-quality checks rather than silently corrected during ingestion.
*/

-- ============================================================
-- 1. CREATE DATABASE
-- ============================================================

IF DB_ID('OlistBusinessAnalysis') IS NULL
BEGIN
    CREATE DATABASE OlistBusinessAnalysis;
END;
GO

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 2. CREATE PROJECT SCHEMAS
-- ============================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'stg'
)
BEGIN
    EXEC('CREATE SCHEMA stg');
END;
GO


IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'core'
)
BEGIN
    EXEC('CREATE SCHEMA core');
END;
GO


IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'analytics'
)
BEGIN
    EXEC('CREATE SCHEMA analytics');
END;
GO

-- ============================================================
-- 3. STAGING TABLE: CUSTOMERS
-- ============================================================

IF OBJECT_ID('stg.customers', 'U') IS NOT NULL
    DROP TABLE stg.customers;
GO

CREATE TABLE stg.customers
(
    customer_id                VARCHAR(50)   NULL,
    customer_unique_id         VARCHAR(50)   NULL,
    customer_zip_code_prefix   VARCHAR(20)   NULL,
    customer_city              VARCHAR(100)  NULL,
    customer_state             VARCHAR(10)   NULL
);
GO


-- ============================================================
-- 4. STAGING TABLE: ORDERS
-- ============================================================

IF OBJECT_ID('stg.orders', 'U') IS NOT NULL
    DROP TABLE stg.orders;
GO

CREATE TABLE stg.orders
(
    order_id                         VARCHAR(50)  NULL,
    customer_id                      VARCHAR(50)  NULL,
    order_status                     VARCHAR(30)  NULL,
    order_purchase_timestamp         VARCHAR(50)  NULL,
    order_approved_at                VARCHAR(50)  NULL,
    order_delivered_carrier_date     VARCHAR(50)  NULL,
    order_delivered_customer_date    VARCHAR(50)  NULL,
    order_estimated_delivery_date    VARCHAR(50)  NULL
);
GO

-- ============================================================
-- 5. STAGING TABLE: ORDER ITEMS
-- ============================================================

IF OBJECT_ID('stg.order_items', 'U') IS NOT NULL
    DROP TABLE stg.order_items;
GO

CREATE TABLE stg.order_items
(
    order_id               VARCHAR(50)  NULL,
    order_item_id          VARCHAR(20)  NULL,
    product_id             VARCHAR(50)  NULL,
    seller_id              VARCHAR(50)  NULL,
    shipping_limit_date    VARCHAR(50)  NULL,
    price                   VARCHAR(30)  NULL,
    freight_value           VARCHAR(30)  NULL
);
GO


-- ============================================================
-- 6. STAGING TABLE: ORDER PAYMENTS
-- ============================================================

IF OBJECT_ID('stg.order_payments', 'U') IS NOT NULL
    DROP TABLE stg.order_payments;
GO

CREATE TABLE stg.order_payments
(
    order_id                VARCHAR(50)  NULL,
    payment_sequential      VARCHAR(20)  NULL,
    payment_type            VARCHAR(30)  NULL,
    payment_installments    VARCHAR(20)  NULL,
    payment_value           VARCHAR(30)  NULL
);
GO


-- ============================================================
-- 7. STAGING TABLE: ORDER REVIEWS
-- ============================================================

IF OBJECT_ID('stg.order_reviews', 'U') IS NOT NULL
    DROP TABLE stg.order_reviews;
GO

CREATE TABLE stg.order_reviews
(
    review_id                   VARCHAR(50)     NULL,
    order_id                    VARCHAR(50)     NULL,
    review_score                VARCHAR(20)     NULL,
    review_comment_title        NVARCHAR(500)   NULL,
    review_comment_message      NVARCHAR(MAX)   NULL,
    review_creation_date        VARCHAR(50)     NULL,
    review_answer_timestamp     VARCHAR(50)     NULL
);
GO

-- ============================================================
-- 8. STAGING TABLE: PRODUCTS
-- ============================================================

IF OBJECT_ID('stg.products', 'U') IS NOT NULL
    DROP TABLE stg.products;
GO

CREATE TABLE stg.products
(
    product_id                    VARCHAR(50)  NULL,
    product_category_name         VARCHAR(100) NULL,
    product_name_lenght           VARCHAR(20)  NULL,
    product_description_lenght    VARCHAR(20)  NULL,
    product_photos_qty            VARCHAR(20)  NULL,
    product_weight_g              VARCHAR(30)  NULL,
    product_length_cm             VARCHAR(30)  NULL,
    product_height_cm             VARCHAR(30)  NULL,
    product_width_cm              VARCHAR(30)  NULL
);
GO


-- ============================================================
-- 9. STAGING TABLE: SELLERS
-- ============================================================

IF OBJECT_ID('stg.sellers', 'U') IS NOT NULL
    DROP TABLE stg.sellers;
GO

CREATE TABLE stg.sellers
(
    seller_id                 VARCHAR(50)   NULL,
    seller_zip_code_prefix    VARCHAR(20)   NULL,
    seller_city               VARCHAR(100)  NULL,
    seller_state              VARCHAR(10)   NULL
);
GO


-- ============================================================
-- 10. STAGING TABLE: GEOLOCATION
-- ============================================================

IF OBJECT_ID('stg.geolocation', 'U') IS NOT NULL
    DROP TABLE stg.geolocation;
GO

CREATE TABLE stg.geolocation
(
    geolocation_zip_code_prefix    VARCHAR(20)   NULL,
    geolocation_lat                VARCHAR(30)   NULL,
    geolocation_lng                VARCHAR(30)   NULL,
    geolocation_city               VARCHAR(100)  NULL,
    geolocation_state              VARCHAR(10)   NULL
);
GO


-- ============================================================
-- 11. STAGING TABLE: PRODUCT CATEGORY TRANSLATION
-- ============================================================

IF OBJECT_ID('stg.product_category_translation', 'U') IS NOT NULL
    DROP TABLE stg.product_category_translation;
GO

CREATE TABLE stg.product_category_translation
(
    product_category_name            VARCHAR(100)  NULL,
    product_category_name_english    VARCHAR(100)  NULL
);
GO

-- ============================================================
-- CORE TABLE CLEANUP FOR SAFE RERUNS
-- ============================================================

IF OBJECT_ID('core.order_reviews', 'U') IS NOT NULL
    DROP TABLE core.order_reviews;

IF OBJECT_ID('core.order_payments', 'U') IS NOT NULL
    DROP TABLE core.order_payments;

IF OBJECT_ID('core.order_items', 'U') IS NOT NULL
    DROP TABLE core.order_items;

IF OBJECT_ID('core.orders', 'U') IS NOT NULL
    DROP TABLE core.orders;

IF OBJECT_ID('core.products', 'U') IS NOT NULL
    DROP TABLE core.products;

IF OBJECT_ID('core.sellers', 'U') IS NOT NULL
    DROP TABLE core.sellers;

IF OBJECT_ID('core.product_category_translation', 'U') IS NOT NULL
    DROP TABLE core.product_category_translation;

IF OBJECT_ID('core.geolocation_zip', 'U') IS NOT NULL
    DROP TABLE core.geolocation_zip;

IF OBJECT_ID('core.customers', 'U') IS NOT NULL
    DROP TABLE core.customers;
GO

-- ============================================================
-- 12. CORE TABLE: CUSTOMERS
-- ============================================================

IF OBJECT_ID('core.customers', 'U') IS NOT NULL
    DROP TABLE core.customers;
GO

CREATE TABLE core.customers
(
    customer_id               VARCHAR(50)   NOT NULL,
    customer_unique_id        VARCHAR(50)   NOT NULL,
    customer_zip_code_prefix  INT           NULL,
    customer_city             VARCHAR(100)  NULL,
    customer_state            CHAR(2)       NULL,

    CONSTRAINT PK_core_customers
        PRIMARY KEY (customer_id)
);
GO


-- ============================================================
-- 13. CORE TABLE: ORDERS
-- ============================================================

IF OBJECT_ID('core.orders', 'U') IS NOT NULL
    DROP TABLE core.orders;
GO

CREATE TABLE core.orders
(
    order_id                         VARCHAR(50)   NOT NULL,
    customer_id                      VARCHAR(50)   NOT NULL,
    order_status                     VARCHAR(30)   NOT NULL,

    order_purchase_timestamp         DATETIME2(0)  NOT NULL,
    order_approved_at                DATETIME2(0)  NULL,
    order_delivered_carrier_date     DATETIME2(0)  NULL,
    order_delivered_customer_date    DATETIME2(0)  NULL,
    order_estimated_delivery_date    DATETIME2(0)  NOT NULL,

    CONSTRAINT PK_core_orders
        PRIMARY KEY (order_id),

    CONSTRAINT FK_core_orders_customers
        FOREIGN KEY (customer_id)
        REFERENCES core.customers(customer_id)
);
GO

-- ============================================================
-- 14. CORE TABLE: ORDER ITEMS
-- ============================================================

IF OBJECT_ID('core.order_items', 'U') IS NOT NULL
    DROP TABLE core.order_items;
GO

CREATE TABLE core.order_items
(
    order_id               VARCHAR(50)    NOT NULL,
    order_item_id          INT            NOT NULL,
    product_id             VARCHAR(50)    NOT NULL,
    seller_id              VARCHAR(50)    NOT NULL,
    shipping_limit_date    DATETIME2(0)   NOT NULL,
    price                   DECIMAL(12,2)  NOT NULL,
    freight_value           DECIMAL(12,2)  NOT NULL,

    CONSTRAINT PK_core_order_items
        PRIMARY KEY (order_id, order_item_id),

    CONSTRAINT FK_core_order_items_orders
        FOREIGN KEY (order_id)
        REFERENCES core.orders(order_id)
);
GO


-- ============================================================
-- 15. CORE TABLE: ORDER PAYMENTS
-- ============================================================

IF OBJECT_ID('core.order_payments', 'U') IS NOT NULL
    DROP TABLE core.order_payments;
GO

CREATE TABLE core.order_payments
(
    order_id                VARCHAR(50)    NOT NULL,
    payment_sequential      INT            NOT NULL,
    payment_type            VARCHAR(30)    NULL,
    payment_installments    INT            NULL,
    payment_value           DECIMAL(12,2)  NULL,

    CONSTRAINT PK_core_order_payments
        PRIMARY KEY (order_id, payment_sequential),

    CONSTRAINT FK_core_order_payments_orders
        FOREIGN KEY (order_id)
        REFERENCES core.orders(order_id)
);
GO


-- ============================================================
-- 16. CORE TABLE: ORDER REVIEWS
-- ============================================================

IF OBJECT_ID('core.order_reviews', 'U') IS NOT NULL
    DROP TABLE core.order_reviews;
GO

CREATE TABLE core.order_reviews
(
    review_row_id              BIGINT IDENTITY(1,1) NOT NULL,
    review_id                  VARCHAR(50)           NOT NULL,
    order_id                   VARCHAR(50)           NOT NULL,
    review_score               TINYINT               NOT NULL,
    review_comment_title       NVARCHAR(500)         NULL,
    review_comment_message     NVARCHAR(MAX)         NULL,
    review_creation_date       DATETIME2(0)          NOT NULL,
    review_answer_timestamp    DATETIME2(0)          NOT NULL,

    CONSTRAINT PK_core_order_reviews
        PRIMARY KEY (review_row_id),

    CONSTRAINT UQ_core_order_reviews_review_order
        UNIQUE (review_id, order_id),

    CONSTRAINT FK_core_order_reviews_orders
        FOREIGN KEY (order_id)
        REFERENCES core.orders(order_id),

    CONSTRAINT CK_core_order_reviews_score
        CHECK (review_score BETWEEN 1 AND 5)
);
GO

-- ============================================================
-- 17. CORE TABLE: PRODUCT CATEGORY TRANSLATION
-- ============================================================

IF OBJECT_ID('core.product_category_translation', 'U') IS NOT NULL
    DROP TABLE core.product_category_translation;
GO

CREATE TABLE core.product_category_translation
(
    product_category_name            VARCHAR(100) NOT NULL,
    product_category_name_english    VARCHAR(100) NULL,

    CONSTRAINT PK_core_product_category_translation
        PRIMARY KEY (product_category_name)
);
GO


-- ============================================================
-- 18. CORE TABLE: PRODUCTS
-- ============================================================

IF OBJECT_ID('core.products', 'U') IS NOT NULL
    DROP TABLE core.products;
GO

CREATE TABLE core.products
(
    product_id                    VARCHAR(50)    NOT NULL,
    product_category_name         VARCHAR(100)   NULL,
    product_name_length           INT            NULL,
    product_description_length    INT            NULL,
    product_photos_qty            INT            NULL,
    product_weight_g              DECIMAL(12,2)  NULL,
    product_length_cm             DECIMAL(12,2)  NULL,
    product_height_cm             DECIMAL(12,2)  NULL,
    product_width_cm              DECIMAL(12,2)  NULL,

    CONSTRAINT PK_core_products
        PRIMARY KEY (product_id)
);
GO


-- ============================================================
-- 19. CORE TABLE: SELLERS
-- ============================================================

IF OBJECT_ID('core.sellers', 'U') IS NOT NULL
    DROP TABLE core.sellers;
GO

CREATE TABLE core.sellers
(
    seller_id                 VARCHAR(50)   NOT NULL,
    seller_zip_code_prefix    INT           NULL,
    seller_city               VARCHAR(100)  NULL,
    seller_state              CHAR(2)       NULL,

    CONSTRAINT PK_core_sellers
        PRIMARY KEY (seller_id)
);
GO


-- ============================================================
-- 20. CORE TABLE: GEOLOCATION ZIP
-- ============================================================

IF OBJECT_ID('core.geolocation_zip', 'U') IS NOT NULL
    DROP TABLE core.geolocation_zip;
GO

CREATE TABLE core.geolocation_zip
(
    geolocation_zip_code_prefix    INT            NOT NULL,
    representative_latitude        DECIMAL(10,7)  NULL,
    representative_longitude       DECIMAL(10,7)  NULL,
    geolocation_city               VARCHAR(100)   NULL,
    geolocation_state              CHAR(2)        NULL,
    source_row_count               INT            NULL,

    CONSTRAINT PK_core_geolocation_zip
        PRIMARY KEY (geolocation_zip_code_prefix)
);
GO

-- ============================================================
-- 21. ADD REMAINING FOREIGN KEYS
-- ============================================================

ALTER TABLE core.order_items
ADD CONSTRAINT FK_core_order_items_products
    FOREIGN KEY (product_id)
    REFERENCES core.products(product_id);
GO

ALTER TABLE core.order_items
ADD CONSTRAINT FK_core_order_items_sellers
    FOREIGN KEY (seller_id)
    REFERENCES core.sellers(seller_id);
GO


-- ============================================================
-- 22. CREATE SUPPORTING INDEXES
-- ============================================================

CREATE INDEX IX_core_customers_customer_unique_id
    ON core.customers(customer_unique_id);
GO

CREATE INDEX IX_core_orders_customer_id
    ON core.orders(customer_id);
GO

CREATE INDEX IX_core_orders_purchase_timestamp
    ON core.orders(order_purchase_timestamp);
GO

CREATE INDEX IX_core_orders_status
    ON core.orders(order_status);
GO

CREATE INDEX IX_core_order_items_product_id
    ON core.order_items(product_id);
GO

CREATE INDEX IX_core_order_items_seller_id
    ON core.order_items(seller_id);
GO

CREATE INDEX IX_core_order_payments_payment_type
    ON core.order_payments(payment_type);
GO

CREATE INDEX IX_core_order_reviews_order_id
    ON core.order_reviews(order_id);
GO

CREATE INDEX IX_core_products_category
    ON core.products(product_category_name);
GO

CREATE INDEX IX_core_sellers_zip
    ON core.sellers(seller_zip_code_prefix);
GO


-- ============================================================
-- 23. SCRIPT COMPLETE
-- ============================================================

PRINT 'OlistBusinessAnalysis database structure created successfully.';
GO