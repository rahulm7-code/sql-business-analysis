/*
Project: SQL Business Analysis — Olist E-Commerce
File: 02_load_staging.sql

Purpose:
Load the original Olist CSV files into the stg schema.

Important:
The staging layer preserves the source structure and does not
apply business corrections during ingestion.
*/

USE OlistBusinessAnalysis;
GO
-- ============================================================
-- DATA PATH CONFIGURATION
-- ============================================================
-- Run this script in SSMS with Query > SQLCMD Mode enabled.
-- Update this one path to match your local repository location.

:setvar DataRoot "C:\path\to\sql-business-analysis\data"

-- ============================================================
-- 1. TEST LOAD: CUSTOMERS
-- ============================================================

TRUNCATE TABLE stg.customers;
GO

BULK INSERT stg.customers
FROM '$(DataRoot)\raw\olist_customers_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 2. VERIFY CUSTOMER LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_customer_rows
FROM stg.customers;
GO

-- ============================================================
-- 3. LOAD: ORDERS
-- ============================================================

TRUNCATE TABLE stg.orders;
GO

BULK INSERT stg.orders
FROM '$(DataRoot)\raw\olist_orders_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 4. VERIFY ORDER LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_order_rows
FROM stg.orders;
GO

-- ============================================================
-- 5. LOAD: ORDER ITEMS
-- ============================================================

TRUNCATE TABLE stg.order_items;
GO

BULK INSERT stg.order_items
FROM '$(DataRoot)\raw\olist_order_items_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 6. VERIFY ORDER ITEM LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_order_item_rows
FROM stg.order_items;
GO

-- ============================================================
-- 7. LOAD: ORDER PAYMENTS
-- ============================================================

TRUNCATE TABLE stg.order_payments;
GO

BULK INSERT stg.order_payments
FROM '$(DataRoot)\raw\olist_order_payments_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 8. VERIFY ORDER PAYMENT LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_payment_rows
FROM stg.order_payments;
GO

-- ============================================================
-- 9. LOAD: ORDER REVIEWS
-- ============================================================

TRUNCATE TABLE stg.order_reviews;
GO

BULK INSERT stg.order_reviews
FROM '$(DataRoot)\processed\olist_order_reviews_clean.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 10. VERIFY ORDER REVIEW LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_review_rows
FROM stg.order_reviews;
GO


-- ============================================================
-- 11. LOAD: PRODUCTS
-- ============================================================

TRUNCATE TABLE stg.products;
GO

BULK INSERT stg.products
FROM '$(DataRoot)\raw\olist_products_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 12. VERIFY PRODUCT LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_product_rows
FROM stg.products;
GO

-- ============================================================
-- 13. LOAD: SELLERS
-- ============================================================

TRUNCATE TABLE stg.sellers;
GO

BULK INSERT stg.sellers
FROM '$(DataRoot)\raw\olist_sellers_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 14. VERIFY SELLER LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_seller_rows
FROM stg.sellers;
GO

-- ============================================================
-- 15. LOAD: PRODUCT CATEGORY TRANSLATION
-- ============================================================

TRUNCATE TABLE stg.product_category_translation;
GO

BULK INSERT stg.product_category_translation
FROM $(DataRoot)\raw\product_category_name_translation.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 16. VERIFY CATEGORY TRANSLATION LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_category_translation_rows
FROM stg.product_category_translation;
GO

-- ============================================================
-- 17. LOAD: GEOLOCATION
-- ============================================================

TRUNCATE TABLE stg.geolocation;
GO

BULK INSERT stg.geolocation
FROM '$(DataRoot)\raw\olist_geolocation_dataset.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    DATAFILETYPE = 'char',
    TABLOCK
);
GO


-- ============================================================
-- 18. VERIFY GEOLOCATION LOAD
-- ============================================================

SELECT
    COUNT(*) AS loaded_geolocation_rows
FROM stg.geolocation;
GO

-- ============================================================
-- 19. FINAL STAGING RECONCILIATION
-- ============================================================

SELECT 'customers' AS table_name, COUNT(*) AS row_count
FROM stg.customers

UNION ALL

SELECT 'orders', COUNT(*)
FROM stg.orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM stg.order_items

UNION ALL

SELECT 'order_payments', COUNT(*)
FROM stg.order_payments

UNION ALL

SELECT 'order_reviews', COUNT(*)
FROM stg.order_reviews

UNION ALL

SELECT 'products', COUNT(*)
FROM stg.products

UNION ALL

SELECT 'sellers', COUNT(*)
FROM stg.sellers

UNION ALL

SELECT 'geolocation', COUNT(*)
FROM stg.geolocation

UNION ALL

SELECT 'category_translation', COUNT(*)
FROM stg.product_category_translation;
GO