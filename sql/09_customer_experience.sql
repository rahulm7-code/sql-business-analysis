/*
Project: SQL Business Analysis — Olist E-Commerce
File: 09_customer_experience.sql

Purpose:
Analyze customer review outcomes across product categories.

Key Principle:
Use one final review per order to avoid duplicating
orders with multiple review records.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. REVIEW PERFORMANCE BY PRODUCT CATEGORY
-- ============================================================

;WITH order_categories AS
(
    SELECT DISTINCT
        oi.order_id,

        COALESCE(
            t.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category

    FROM core.order_items AS oi

    INNER JOIN core.products AS p
        ON oi.product_id = p.product_id

    LEFT JOIN core.product_category_translation AS t
        ON p.product_category_name = t.product_category_name
)

SELECT
    oc.product_category,

    COUNT(DISTINCT oc.order_id) AS reviewed_orders,

    CAST(
        AVG(
            CAST(r.review_score AS DECIMAL(10,2))
        )
        AS DECIMAL(10,2)
    ) AS average_review_score,

    CAST(
        SUM(
            CASE
                WHEN r.review_score IN (1, 2)
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS low_review_rate_pct,

    CAST(
        SUM(
            CASE
                WHEN r.review_score = 1
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS one_star_rate_pct

FROM order_categories AS oc

INNER JOIN analytics.order_latest_review AS r
    ON oc.order_id = r.order_id

GROUP BY
    oc.product_category

HAVING
    COUNT(DISTINCT oc.order_id) >= 500

ORDER BY
    average_review_score ASC;
GO

-- ============================================================
-- 2. CATEGORY REVIEWS VS DELIVERY PERFORMANCE
-- ============================================================

;WITH order_categories AS
(
    SELECT DISTINCT
        oi.order_id,

        COALESCE(
            t.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category

    FROM core.order_items AS oi

    INNER JOIN core.products AS p
        ON oi.product_id = p.product_id

    LEFT JOIN core.product_category_translation AS t
        ON p.product_category_name = t.product_category_name
)

SELECT
    oc.product_category,

    COUNT(*) AS reviewed_delivered_orders,

    CAST(
        AVG(
            CAST(r.review_score AS DECIMAL(10,2))
        )
        AS DECIMAL(10,2)
    ) AS average_review_score,

    CAST(
        SUM(
            CASE
                WHEN r.review_score IN (1, 2)
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS low_review_rate_pct,

    CAST(
        SUM(
            CASE
                WHEN d.on_time_flag = 0
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS late_delivery_rate_pct,

    CAST(
        AVG(
            CAST(d.delivery_days AS DECIMAL(10,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days

FROM order_categories AS oc

INNER JOIN analytics.order_latest_review AS r
    ON oc.order_id = r.order_id

INNER JOIN analytics.delivery_performance AS d
    ON oc.order_id = d.order_id

GROUP BY
    oc.product_category

HAVING
    COUNT(*) >= 500

ORDER BY
    average_review_score ASC;
GO

-- ============================================================
-- 3. ON-TIME VS LATE REVIEW SCORE BY PRODUCT CATEGORY
-- ============================================================

;WITH order_categories AS
(
    SELECT DISTINCT
        oi.order_id,

        COALESCE(
            t.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category

    FROM core.order_items AS oi

    INNER JOIN core.products AS p
        ON oi.product_id = p.product_id

    LEFT JOIN core.product_category_translation AS t
        ON p.product_category_name = t.product_category_name
)

SELECT
    oc.product_category,

    COUNT(*) AS reviewed_delivered_orders,

    SUM(
        CASE
            WHEN d.on_time_flag = 1
            THEN 1
            ELSE 0
        END
    ) AS on_time_orders,

    SUM(
        CASE
            WHEN d.on_time_flag = 0
            THEN 1
            ELSE 0
        END
    ) AS late_orders,

    CAST(
        AVG(
            CASE
                WHEN d.on_time_flag = 1
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        AS DECIMAL(10,2)
    ) AS on_time_avg_review_score,

    CAST(
        AVG(
            CASE
                WHEN d.on_time_flag = 0
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        AS DECIMAL(10,2)
    ) AS late_avg_review_score,

    CAST(
        AVG(
            CASE
                WHEN d.on_time_flag = 1
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        -
        AVG(
            CASE
                WHEN d.on_time_flag = 0
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        AS DECIMAL(10,2)
    ) AS review_score_gap

FROM order_categories AS oc

INNER JOIN analytics.order_latest_review AS r
    ON oc.order_id = r.order_id

INNER JOIN analytics.delivery_performance AS d
    ON oc.order_id = d.order_id

GROUP BY
    oc.product_category

HAVING
    COUNT(*) >= 500

ORDER BY
    review_score_gap DESC;
GO