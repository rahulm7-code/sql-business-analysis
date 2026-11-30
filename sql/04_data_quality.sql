/*
Project: SQL Business Analysis — Olist E-Commerce
File: 04_data_quality.sql

Purpose:
Evaluate the quality, consistency, and analytical usability
of the Olist source data after staging and transformation.

Principles:
- Do not silently correct source anomalies
- Quantify issues before deciding whether to exclude them
- Separate structural issues from business-rule anomalies
- Preserve traceability back to the source data
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. STAGING VS CORE ROW COUNT RECONCILIATION
-- ============================================================

SELECT
    'customers' AS table_name,
    (SELECT COUNT(*) FROM stg.customers) AS staging_rows,
    (SELECT COUNT(*) FROM core.customers) AS core_rows,
    (SELECT COUNT(*) FROM stg.customers)
        - (SELECT COUNT(*) FROM core.customers) AS row_difference

UNION ALL

SELECT
    'orders',
    (SELECT COUNT(*) FROM stg.orders),
    (SELECT COUNT(*) FROM core.orders),
    (SELECT COUNT(*) FROM stg.orders)
        - (SELECT COUNT(*) FROM core.orders)

UNION ALL

SELECT
    'order_items',
    (SELECT COUNT(*) FROM stg.order_items),
    (SELECT COUNT(*) FROM core.order_items),
    (SELECT COUNT(*) FROM stg.order_items)
        - (SELECT COUNT(*) FROM core.order_items)

UNION ALL

SELECT
    'order_payments',
    (SELECT COUNT(*) FROM stg.order_payments),
    (SELECT COUNT(*) FROM core.order_payments),
    (SELECT COUNT(*) FROM stg.order_payments)
        - (SELECT COUNT(*) FROM core.order_payments)

UNION ALL

SELECT
    'order_reviews',
    (SELECT COUNT(*) FROM stg.order_reviews),
    (SELECT COUNT(*) FROM core.order_reviews),
    (SELECT COUNT(*) FROM stg.order_reviews)
        - (SELECT COUNT(*) FROM core.order_reviews)

UNION ALL

SELECT
    'products',
    (SELECT COUNT(*) FROM stg.products),
    (SELECT COUNT(*) FROM core.products),
    (SELECT COUNT(*) FROM stg.products)
        - (SELECT COUNT(*) FROM core.products)

UNION ALL

SELECT
    'sellers',
    (SELECT COUNT(*) FROM stg.sellers),
    (SELECT COUNT(*) FROM core.sellers),
    (SELECT COUNT(*) FROM stg.sellers)
        - (SELECT COUNT(*) FROM core.sellers)

UNION ALL

SELECT
    'category_translation',
    (SELECT COUNT(*) FROM stg.product_category_translation),
    (SELECT COUNT(*) FROM core.product_category_translation),
    (SELECT COUNT(*) FROM stg.product_category_translation)
        - (SELECT COUNT(*) FROM core.product_category_translation);
GO

-- ============================================================
-- 2. KEY UNIQUENESS CHECKS
-- ============================================================

SELECT
    'customers.customer_id' AS check_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS distinct_values,
    COUNT(*) - COUNT(DISTINCT customer_id) AS duplicate_count
FROM core.customers

UNION ALL

SELECT
    'orders.order_id',
    COUNT(*),
    COUNT(DISTINCT order_id),
    COUNT(*) - COUNT(DISTINCT order_id)
FROM core.orders

UNION ALL

SELECT
    'products.product_id',
    COUNT(*),
    COUNT(DISTINCT product_id),
    COUNT(*) - COUNT(DISTINCT product_id)
FROM core.products

UNION ALL

SELECT
    'sellers.seller_id',
    COUNT(*),
    COUNT(DISTINCT seller_id),
    COUNT(*) - COUNT(DISTINCT seller_id)
FROM core.sellers

UNION ALL

SELECT
    'category_translation.product_category_name',
    COUNT(*),
    COUNT(DISTINCT product_category_name),
    COUNT(*) - COUNT(DISTINCT product_category_name)
FROM core.product_category_translation;
GO


-- ============================================================
-- 3. COMPOSITE KEY CHECKS
-- ============================================================

SELECT
    order_id,
    order_item_id,
    COUNT(*) AS duplicate_count
FROM core.order_items
GROUP BY
    order_id,
    order_item_id
HAVING COUNT(*) > 1;
GO


SELECT
    order_id,
    payment_sequential,
    COUNT(*) AS duplicate_count
FROM core.order_payments
GROUP BY
    order_id,
    payment_sequential
HAVING COUNT(*) > 1;
GO


SELECT
    review_id,
    order_id,
    COUNT(*) AS duplicate_count
FROM core.order_reviews
GROUP BY
    review_id,
    order_id
HAVING COUNT(*) > 1;
GO


-- ============================================================
-- 4. FOREIGN KEY / RELATIONSHIP INTEGRITY
-- ============================================================

SELECT
    'orders -> customers' AS relationship_name,
    COUNT(*) AS orphan_rows
FROM core.orders AS o
LEFT JOIN core.customers AS c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT
    'order_items -> orders',
    COUNT(*)
FROM core.order_items AS oi
LEFT JOIN core.orders AS o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'order_items -> products',
    COUNT(*)
FROM core.order_items AS oi
LEFT JOIN core.products AS p
    ON oi.product_id = p.product_id
WHERE p.product_id IS NULL

UNION ALL

SELECT
    'order_items -> sellers',
    COUNT(*)
FROM core.order_items AS oi
LEFT JOIN core.sellers AS s
    ON oi.seller_id = s.seller_id
WHERE s.seller_id IS NULL

UNION ALL

SELECT
    'payments -> orders',
    COUNT(*)
FROM core.order_payments AS op
LEFT JOIN core.orders AS o
    ON op.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'reviews -> orders',
    COUNT(*)
FROM core.order_reviews AS r
LEFT JOIN core.orders AS o
    ON r.order_id = o.order_id
WHERE o.order_id IS NULL;
GO

-- ============================================================
-- 5. ORDER TIMESTAMP ANOMALIES
-- ============================================================

SELECT
    SUM(
        CASE
            WHEN order_approved_at < order_purchase_timestamp
            THEN 1
            ELSE 0
        END
    ) AS approved_before_purchase,

    SUM(
        CASE
            WHEN order_delivered_carrier_date < order_purchase_timestamp
            THEN 1
            ELSE 0
        END
    ) AS carrier_before_purchase,

    SUM(
        CASE
            WHEN order_delivered_customer_date < order_delivered_carrier_date
            THEN 1
            ELSE 0
        END
    ) AS delivery_before_carrier,

    SUM(
        CASE
            WHEN order_estimated_delivery_date < order_purchase_timestamp
            THEN 1
            ELSE 0
        END
    ) AS estimate_before_purchase
FROM core.orders;
GO


-- ============================================================
-- 6. MISSING DELIVERY DATES BY ORDER STATUS
-- ============================================================

SELECT
    order_status,
    COUNT(*) AS order_count,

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
FROM core.orders
GROUP BY order_status
ORDER BY order_count DESC;
GO


-- ============================================================
-- 7. PAYMENT ANOMALIES
-- ============================================================

SELECT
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
    ) AS nonpositive_payment_rows,

    SUM(
        CASE
            WHEN payment_type = 'not_defined'
            THEN 1
            ELSE 0
        END
    ) AS undefined_payment_type_rows
FROM core.order_payments;
GO


-- ============================================================
-- 8. PRODUCT CATEGORY TRANSLATION GAPS
-- ============================================================

SELECT
    p.product_category_name,
    COUNT(*) AS product_count
FROM core.products AS p
LEFT JOIN core.product_category_translation AS t
    ON p.product_category_name = t.product_category_name
WHERE
    p.product_category_name IS NOT NULL
    AND t.product_category_name IS NULL
GROUP BY
    p.product_category_name
ORDER BY
    product_count DESC;
GO


-- ============================================================
-- 9. DELIVERED ORDERS WITH MISSING DELIVERY TIMESTAMP
-- ============================================================

SELECT
    COUNT(*) AS delivered_orders_missing_delivery_date
FROM core.orders
WHERE
    order_status = 'delivered'
    AND order_delivered_customer_date IS NULL;
GO


-- ============================================================
-- 10. REVIEW ID REUSE
-- ============================================================

SELECT
    COUNT(*) AS duplicated_review_id_rows
FROM
(
    SELECT
        review_id
    FROM core.order_reviews
    GROUP BY review_id
    HAVING COUNT(*) > 1
) AS duplicate_reviews;
GO

-- ============================================================
-- 11. REVIEW ID DUPLICATION DETAIL
-- ============================================================

WITH review_id_counts AS
(
    SELECT
        review_id,
        COUNT(*) AS occurrence_count
    FROM core.order_reviews
    GROUP BY review_id
)
SELECT
    SUM(
        CASE
            WHEN occurrence_count > 1
            THEN 1
            ELSE 0
        END
    ) AS duplicated_review_ids,

    SUM(
        CASE
            WHEN occurrence_count > 1
            THEN occurrence_count - 1
            ELSE 0
        END
    ) AS extra_duplicate_rows,

    MAX(occurrence_count) AS max_occurrences_for_one_review_id
FROM review_id_counts;
GO

-- ============================================================
-- 12. CREATE DATA QUALITY SUMMARY VIEW
-- ============================================================

CREATE OR ALTER VIEW analytics.data_quality_summary
AS

SELECT
    'carrier_before_purchase' AS issue_name,
    COUNT(*) AS issue_count
FROM core.orders
WHERE order_delivered_carrier_date < order_purchase_timestamp

UNION ALL

SELECT
    'delivery_before_carrier',
    COUNT(*)
FROM core.orders
WHERE order_delivered_customer_date < order_delivered_carrier_date

UNION ALL

SELECT
    'delivered_missing_delivery_date',
    COUNT(*)
FROM core.orders
WHERE
    order_status = 'delivered'
    AND order_delivered_customer_date IS NULL

UNION ALL

SELECT
    'zero_installments',
    COUNT(*)
FROM core.order_payments
WHERE payment_installments = 0

UNION ALL

SELECT
    'nonpositive_payment_value',
    COUNT(*)
FROM core.order_payments
WHERE payment_value <= 0

UNION ALL

SELECT
    'undefined_payment_type',
    COUNT(*)
FROM core.order_payments
WHERE payment_type = 'not_defined'

UNION ALL

SELECT
    'untranslated_product_categories',
    COUNT(DISTINCT p.product_category_name)
FROM core.products AS p
LEFT JOIN core.product_category_translation AS t
    ON p.product_category_name = t.product_category_name
WHERE
    p.product_category_name IS NOT NULL
    AND t.product_category_name IS NULL

UNION ALL

SELECT
    'duplicated_review_ids',
    COUNT(*)
FROM
(
    SELECT
        review_id
    FROM core.order_reviews
    GROUP BY review_id
    HAVING COUNT(*) > 1
) AS duplicated_reviews;
GO


-- ============================================================
-- 13. VERIFY DATA QUALITY SUMMARY
-- ============================================================

SELECT
    issue_name,
    issue_count
FROM analytics.data_quality_summary
ORDER BY issue_name;
GO                       