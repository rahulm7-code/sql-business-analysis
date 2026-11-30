/*
Project: SQL Business Analysis — Olist E-Commerce
File: 03_transform_core.sql

Purpose:
Transform source-aligned staging data into typed relational
tables in the core schema.

Approach:
- Preserve raw source data in stg
- Convert data types with TRY_CONVERT
- Clean only technical formatting artifacts
- Preserve legitimate source anomalies for later data-quality analysis
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. CLEAR CORE TABLES FOR SAFE RERUN
-- ============================================================

DELETE FROM core.order_reviews;
DELETE FROM core.order_payments;
DELETE FROM core.order_items;
DELETE FROM core.orders;
DELETE FROM core.products;
DELETE FROM core.sellers;
DELETE FROM core.product_category_translation;
DELETE FROM core.geolocation_zip;
DELETE FROM core.customers;
GO


-- ============================================================
-- 2. LOAD PRODUCT CATEGORY TRANSLATION
-- ============================================================

INSERT INTO core.product_category_translation
(
    product_category_name,
    product_category_name_english
)
SELECT
    NULLIF(TRIM(product_category_name), ''),
    NULLIF(
        TRIM(
            REPLACE(
                product_category_name_english,
                CHAR(13),
                ''
            )
        ),
        ''
    )
FROM stg.product_category_translation
WHERE NULLIF(TRIM(product_category_name), '') IS NOT NULL;
GO


-- ============================================================
-- 3. VERIFY CATEGORY TRANSLATION LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_category_translation_rows
FROM core.product_category_translation;
GO

-- ============================================================
-- 4. LOAD CUSTOMERS
-- ============================================================

INSERT INTO core.customers
(
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT
    NULLIF(TRIM(customer_id), ''),
    NULLIF(TRIM(customer_unique_id), ''),
    TRY_CONVERT(
        INT,
        NULLIF(TRIM(customer_zip_code_prefix), '')
    ),
    NULLIF(TRIM(customer_city), ''),
    NULLIF(
        TRIM(
            REPLACE(
                customer_state,
                CHAR(13),
                ''
            )
        ),
        ''
    )
FROM stg.customers
WHERE
    NULLIF(TRIM(customer_id), '') IS NOT NULL
    AND NULLIF(TRIM(customer_unique_id), '') IS NOT NULL;
GO


-- ============================================================
-- 5. VERIFY CUSTOMER LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_customer_rows,
    COUNT(DISTINCT customer_id) AS distinct_customer_ids,
    COUNT(DISTINCT customer_unique_id) AS distinct_unique_customers
FROM core.customers;
GO

-- ============================================================
-- 6. LOAD ORDERS
-- ============================================================

INSERT INTO core.orders
(
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date
)
SELECT
    NULLIF(TRIM(order_id), ''),
    NULLIF(TRIM(customer_id), ''),
    NULLIF(TRIM(order_status), ''),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(order_purchase_timestamp), '')
    ),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(order_approved_at), '')
    ),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(order_delivered_carrier_date), '')
    ),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(order_delivered_customer_date), '')
    ),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(
            TRIM(
                REPLACE(
                    order_estimated_delivery_date,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    )
FROM stg.orders
WHERE
    NULLIF(TRIM(order_id), '') IS NOT NULL
    AND NULLIF(TRIM(customer_id), '') IS NOT NULL
    AND NULLIF(TRIM(order_status), '') IS NOT NULL
    AND TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(order_purchase_timestamp), '')
    ) IS NOT NULL
    AND TRY_CONVERT(
        DATETIME2(0),
        NULLIF(
            TRIM(
                REPLACE(
                    order_estimated_delivery_date,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    ) IS NOT NULL;
GO


-- ============================================================
-- 7. VERIFY ORDER LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_order_rows,

    SUM(
        CASE
            WHEN order_approved_at IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_approval,

    SUM(
        CASE
            WHEN order_delivered_carrier_date IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_carrier,

    SUM(
        CASE
            WHEN order_delivered_customer_date IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_delivery
FROM core.orders;
GO

-- ============================================================
-- 8. LOAD PRODUCTS
-- ============================================================

INSERT INTO core.products
(
    product_id,
    product_category_name,
    product_name_length,
    product_description_length,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    NULLIF(TRIM(product_id), ''),

    NULLIF(
        TRIM(product_category_name),
        ''
    ),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(product_name_lenght), '')
    ),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(product_description_lenght), '')
    ),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(product_photos_qty), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(TRIM(product_weight_g), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(TRIM(product_length_cm), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(TRIM(product_height_cm), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(
            TRIM(
                REPLACE(
                    product_width_cm,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    )
FROM stg.products
WHERE
    NULLIF(TRIM(product_id), '') IS NOT NULL;
GO


-- ============================================================
-- 9. VERIFY PRODUCT LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_product_rows,

    SUM(
        CASE
            WHEN product_category_name IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_category,

    SUM(
        CASE
            WHEN product_weight_g IS NULL
            THEN 1
            ELSE 0
        END
    ) AS missing_weight
FROM core.products;
GO

-- ============================================================
-- 10. LOAD SELLERS
-- ============================================================

INSERT INTO core.sellers
(
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
)
SELECT
    NULLIF(TRIM(seller_id), ''),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(seller_zip_code_prefix), '')
    ),

    NULLIF(TRIM(seller_city), ''),

    NULLIF(
        TRIM(
            REPLACE(
                seller_state,
                CHAR(13),
                ''
            )
        ),
        ''
    )
FROM stg.sellers
WHERE
    NULLIF(TRIM(seller_id), '') IS NOT NULL;
GO


-- ============================================================
-- 11. VERIFY SELLER LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_seller_rows,
    COUNT(DISTINCT seller_id) AS distinct_seller_ids
FROM core.sellers;
GO

-- ============================================================
-- LOAD ORDER ITEMS
-- ============================================================

INSERT INTO core.order_items
(
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,
    price,
    freight_value
)
SELECT
    NULLIF(TRIM(order_id), ''),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(order_item_id), '')
    ),

    NULLIF(TRIM(product_id), ''),
    NULLIF(TRIM(seller_id), ''),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(shipping_limit_date), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(TRIM(price), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(
            TRIM(
                REPLACE(
                    freight_value,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    )
FROM stg.order_items
WHERE
    NULLIF(TRIM(order_id), '') IS NOT NULL
    AND TRY_CONVERT(
        INT,
        NULLIF(TRIM(order_item_id), '')
    ) IS NOT NULL
    AND NULLIF(TRIM(product_id), '') IS NOT NULL
    AND NULLIF(TRIM(seller_id), '') IS NOT NULL
    AND TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(shipping_limit_date), '')
    ) IS NOT NULL
    AND TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(TRIM(price), '')
    ) IS NOT NULL
    AND TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(
            TRIM(
                REPLACE(
                    freight_value,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    ) IS NOT NULL;
GO


-- ============================================================
-- VERIFY ORDER ITEM LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_order_item_rows,
    MIN(price) AS minimum_price,
    MAX(price) AS maximum_price,
    MIN(freight_value) AS minimum_freight,
    MAX(freight_value) AS maximum_freight
FROM core.order_items;
GO

-- ============================================================
-- LOAD ORDER PAYMENTS
-- ============================================================

INSERT INTO core.order_payments
(
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    NULLIF(TRIM(order_id), ''),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(payment_sequential), '')
    ),

    NULLIF(TRIM(payment_type), ''),

    TRY_CONVERT(
        INT,
        NULLIF(TRIM(payment_installments), '')
    ),

    TRY_CONVERT(
        DECIMAL(12,2),
        NULLIF(
            TRIM(
                REPLACE(
                    payment_value,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    )
FROM stg.order_payments
WHERE
    NULLIF(TRIM(order_id), '') IS NOT NULL
    AND TRY_CONVERT(
        INT,
        NULLIF(TRIM(payment_sequential), '')
    ) IS NOT NULL;
GO


-- ============================================================
-- VERIFY ORDER PAYMENT LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_payment_rows,
    MIN(payment_installments) AS min_installments,
    MAX(payment_installments) AS max_installments,
    SUM(
        CASE
            WHEN payment_installments = 0
            THEN 1
            ELSE 0
        END
    ) AS zero_installment_rows,
    SUM(
        CASE
            WHEN payment_value <= 0
            THEN 1
            ELSE 0
        END
    ) AS nonpositive_payment_rows
FROM core.order_payments;
GO

-- ============================================================
-- LOAD ORDER REVIEWS
-- ============================================================

INSERT INTO core.order_reviews
(
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp
)
SELECT
    NULLIF(TRIM(review_id), ''),
    NULLIF(TRIM(order_id), ''),

    TRY_CONVERT(
        TINYINT,
        NULLIF(TRIM(review_score), '')
    ),

    NULLIF(TRIM(review_comment_title), ''),

    NULLIF(TRIM(review_comment_message), ''),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(review_creation_date), '')
    ),

    TRY_CONVERT(
        DATETIME2(0),
        NULLIF(
            TRIM(
                REPLACE(
                    review_answer_timestamp,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    )
FROM stg.order_reviews
WHERE
    NULLIF(TRIM(review_id), '') IS NOT NULL
    AND NULLIF(TRIM(order_id), '') IS NOT NULL
    AND TRY_CONVERT(
        TINYINT,
        NULLIF(TRIM(review_score), '')
    ) BETWEEN 1 AND 5
    AND TRY_CONVERT(
        DATETIME2(0),
        NULLIF(TRIM(review_creation_date), '')
    ) IS NOT NULL
    AND TRY_CONVERT(
        DATETIME2(0),
        NULLIF(
            TRIM(
                REPLACE(
                    review_answer_timestamp,
                    CHAR(13),
                    ''
                )
            ),
            ''
        )
    ) IS NOT NULL;
GO


-- ============================================================
-- VERIFY ORDER REVIEW LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_review_rows,
    COUNT(DISTINCT review_id) AS distinct_review_ids,
    MIN(review_score) AS minimum_review_score,
    MAX(review_score) AS maximum_review_score
FROM core.order_reviews;
GO

-- ============================================================
-- LOAD GEOLOCATION ZIP REFERENCE
-- ============================================================

;WITH geo_dedup AS
(
    SELECT DISTINCT
        TRY_CONVERT(
            INT,
            NULLIF(TRIM(geolocation_zip_code_prefix), '')
        ) AS zip_code_prefix,

        TRY_CONVERT(
            DECIMAL(10,7),
            NULLIF(TRIM(geolocation_lat), '')
        ) AS latitude,

        TRY_CONVERT(
            DECIMAL(10,7),
            NULLIF(TRIM(geolocation_lng), '')
        ) AS longitude,

        NULLIF(TRIM(geolocation_city), '') AS city,

        NULLIF(
            TRIM(
                REPLACE(
                    geolocation_state,
                    CHAR(13),
                    ''
                )
            ),
            ''
        ) AS state
    FROM stg.geolocation
),
geo_valid AS
(
    SELECT
        zip_code_prefix,
        latitude,
        longitude,
        city,
        state
    FROM geo_dedup
    WHERE
        zip_code_prefix IS NOT NULL
        AND latitude IS NOT NULL
        AND longitude IS NOT NULL
),
geo_medians AS
(
    SELECT DISTINCT
        zip_code_prefix,

        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY latitude)
        OVER (
            PARTITION BY zip_code_prefix
        ) AS median_latitude,

        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY longitude)
        OVER (
            PARTITION BY zip_code_prefix
        ) AS median_longitude,

        COUNT(*) OVER (
            PARTITION BY zip_code_prefix
        ) AS source_row_count
    FROM geo_valid
),
city_state_counts AS
(
    SELECT
        zip_code_prefix,
        city,
        state,
        COUNT(*) AS location_count
    FROM geo_valid
    GROUP BY
        zip_code_prefix,
        city,
        state
),
city_state_ranked AS
(
    SELECT
        zip_code_prefix,
        city,
        state,

        ROW_NUMBER() OVER
        (
            PARTITION BY zip_code_prefix
            ORDER BY
                location_count DESC,
                city,
                state
        ) AS rn
    FROM city_state_counts
)
INSERT INTO core.geolocation_zip
(
    geolocation_zip_code_prefix,
    representative_latitude,
    representative_longitude,
    geolocation_city,
    geolocation_state,
    source_row_count
)
SELECT
    m.zip_code_prefix,

    TRY_CONVERT(
        DECIMAL(10,7),
        m.median_latitude
    ),

    TRY_CONVERT(
        DECIMAL(10,7),
        m.median_longitude
    ),

    c.city,
    c.state,
    m.source_row_count
FROM geo_medians AS m
LEFT JOIN city_state_ranked AS c
    ON m.zip_code_prefix = c.zip_code_prefix
    AND c.rn = 1;
GO


-- ============================================================
-- VERIFY GEOLOCATION ZIP LOAD
-- ============================================================

SELECT
    COUNT(*) AS core_geolocation_zip_rows,
    MIN(source_row_count) AS minimum_source_rows,
    MAX(source_row_count) AS maximum_source_rows
FROM core.geolocation_zip;
GO

-- ============================================================
-- FINAL CORE RECONCILIATION
-- ============================================================

SELECT 'customers' AS table_name, COUNT(*) AS row_count
FROM core.customers

UNION ALL

SELECT 'orders', COUNT(*)
FROM core.orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM core.order_items

UNION ALL

SELECT 'order_payments', COUNT(*)
FROM core.order_payments

UNION ALL

SELECT 'order_reviews', COUNT(*)
FROM core.order_reviews

UNION ALL

SELECT 'products', COUNT(*)
FROM core.products

UNION ALL

SELECT 'sellers', COUNT(*)
FROM core.sellers

UNION ALL

SELECT 'category_translation', COUNT(*)
FROM core.product_category_translation

UNION ALL

SELECT 'geolocation_zip', COUNT(*)
FROM core.geolocation_zip;
GO