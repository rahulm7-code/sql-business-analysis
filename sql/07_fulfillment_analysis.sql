/*
Project: SQL Business Analysis — Olist E-Commerce
File: 07_fulfillment_analysis.sql

Purpose:
Analyze delivery performance, fulfillment speed,
lateness, and operational service levels.

Important:
Delivery performance is evaluated at the order level.
Only delivered orders with usable delivery timestamps
are included in delivery-timing KPIs.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. CREATE ORDER-LEVEL DELIVERY PERFORMANCE VIEW
-- ============================================================

CREATE OR ALTER VIEW analytics.delivery_performance
AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_purchase_timestamp,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    DATEDIFF(
        DAY,
        CAST(o.order_purchase_timestamp AS DATE),
        CAST(o.order_delivered_customer_date AS DATE)
    ) AS delivery_days,

    DATEDIFF(
        DAY,
        CAST(o.order_estimated_delivery_date AS DATE),
        CAST(o.order_delivered_customer_date AS DATE)
    ) AS days_vs_estimate,

    CASE
        WHEN CAST(o.order_delivered_customer_date AS DATE)
             <= CAST(o.order_estimated_delivery_date AS DATE)
        THEN 1
        ELSE 0
    END AS on_time_flag,

    CASE
        WHEN CAST(o.order_delivered_customer_date AS DATE)
             < CAST(o.order_estimated_delivery_date AS DATE)
            THEN 'Early'

        WHEN CAST(o.order_delivered_customer_date AS DATE)
             = CAST(o.order_estimated_delivery_date AS DATE)
            THEN 'On Time'

        WHEN DATEDIFF(
                DAY,
                CAST(o.order_estimated_delivery_date AS DATE),
                CAST(o.order_delivered_customer_date AS DATE)
             ) BETWEEN 1 AND 3
            THEN '1-3 Days Late'

        WHEN DATEDIFF(
                DAY,
                CAST(o.order_estimated_delivery_date AS DATE),
                CAST(o.order_delivered_customer_date AS DATE)
             ) BETWEEN 4 AND 7
            THEN '4-7 Days Late'

        ELSE '8+ Days Late'
    END AS delivery_segment

FROM core.orders AS o

WHERE
    o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_estimated_delivery_date IS NOT NULL;
GO


-- ============================================================
-- 2. VERIFY DELIVERY PERFORMANCE VIEW
-- ============================================================

SELECT
    COUNT(*) AS delivered_orders_with_timing,

    SUM(on_time_flag) AS on_time_orders,

    CAST(
        SUM(on_time_flag) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS on_time_delivery_rate_pct,

    CAST(
        AVG(CAST(delivery_days AS DECIMAL(18,2)))
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    MIN(delivery_days) AS minimum_delivery_days,

    MAX(delivery_days) AS maximum_delivery_days

FROM analytics.delivery_performance;
GO

-- ============================================================
-- 3. DELIVERY PERFORMANCE BY SEGMENT
-- ============================================================

SELECT
    delivery_segment,

    COUNT(*) AS order_count,

    CAST(
        COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS pct_of_delivered_orders,

    CAST(
        AVG(
            CAST(delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    CAST(
        AVG(
            CAST(days_vs_estimate AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_days_vs_estimate

FROM analytics.delivery_performance

GROUP BY
    delivery_segment

ORDER BY
    CASE delivery_segment
        WHEN 'Early' THEN 1
        WHEN 'On Time' THEN 2
        WHEN '1-3 Days Late' THEN 3
        WHEN '4-7 Days Late' THEN 4
        WHEN '8+ Days Late' THEN 5
    END;
GO

-- ============================================================
-- 4. CREATE ONE REVIEW PER ORDER
--    Use the latest available review as final observed feedback
-- ============================================================

CREATE OR ALTER VIEW analytics.order_latest_review
AS

WITH ranked_reviews AS
(
    SELECT
        r.order_id,
        r.review_id,
        r.review_score,
        r.review_creation_date,
        r.review_answer_timestamp,

        ROW_NUMBER() OVER
        (
            PARTITION BY r.order_id
            ORDER BY
                r.review_answer_timestamp DESC,
                r.review_creation_date DESC,
                r.review_row_id DESC
        ) AS review_rank

    FROM core.order_reviews AS r
)

SELECT
    order_id,
    review_id,
    review_score,
    review_creation_date,
    review_answer_timestamp

FROM ranked_reviews

WHERE review_rank = 1;
GO


-- ============================================================
-- 5. VERIFY REVIEW COVERAGE FOR DELIVERY ANALYSIS
-- ============================================================

SELECT
    COUNT(*) AS delivered_orders_with_timing,

    COUNT(r.order_id) AS delivered_orders_with_review,

    CAST(
        COUNT(r.order_id) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS review_coverage_pct,

    CAST(
        AVG(CAST(r.review_score AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS average_review_score

FROM analytics.delivery_performance AS d

LEFT JOIN analytics.order_latest_review AS r
    ON d.order_id = r.order_id;
GO

-- ============================================================
-- 6. DELIVERY DELAY VS CUSTOMER REVIEW SCORE
-- ============================================================

SELECT
    d.delivery_segment,

    COUNT(*) AS reviewed_orders,

    CAST(
        AVG(CAST(r.review_score AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS average_review_score,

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
    ) AS one_star_rate_pct,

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
    ) AS low_review_rate_pct

FROM analytics.delivery_performance AS d

INNER JOIN analytics.order_latest_review AS r
    ON d.order_id = r.order_id

GROUP BY
    d.delivery_segment

ORDER BY
    CASE d.delivery_segment
        WHEN 'Early' THEN 1
        WHEN 'On Time' THEN 2
        WHEN '1-3 Days Late' THEN 3
        WHEN '4-7 Days Late' THEN 4
        WHEN '8+ Days Late' THEN 5
    END;
GO

-- ============================================================
-- 7. REVIEW SCORE DISTRIBUTION BY DELIVERY SEGMENT
-- ============================================================

SELECT
    d.delivery_segment,

    COUNT(*) AS reviewed_orders,

    CAST(
        SUM(CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
        AS DECIMAL(10,2)
    ) AS one_star_pct,

    CAST(
        SUM(CASE WHEN r.review_score = 2 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
        AS DECIMAL(10,2)
    ) AS two_star_pct,

    CAST(
        SUM(CASE WHEN r.review_score = 3 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
        AS DECIMAL(10,2)
    ) AS three_star_pct,

    CAST(
        SUM(CASE WHEN r.review_score = 4 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
        AS DECIMAL(10,2)
    ) AS four_star_pct,

    CAST(
        SUM(CASE WHEN r.review_score = 5 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
        AS DECIMAL(10,2)
    ) AS five_star_pct

FROM analytics.delivery_performance AS d

INNER JOIN analytics.order_latest_review AS r
    ON d.order_id = r.order_id

GROUP BY
    d.delivery_segment

ORDER BY
    CASE d.delivery_segment
        WHEN 'Early' THEN 1
        WHEN 'On Time' THEN 2
        WHEN '1-3 Days Late' THEN 3
        WHEN '4-7 Days Late' THEN 4
        WHEN '8+ Days Late' THEN 5
    END;
GO

-- ============================================================
-- 8. DELIVERY PERFORMANCE BY CUSTOMER STATE
-- ============================================================

SELECT
    c.customer_state,

    COUNT(*) AS delivered_orders,

    CAST(
        SUM(d.on_time_flag) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS on_time_delivery_rate_pct,

    CAST(
        AVG(
            CAST(d.delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    CAST(
        AVG(
            CAST(d.days_vs_estimate AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_days_vs_estimate

FROM analytics.delivery_performance AS d

INNER JOIN core.orders AS o
    ON d.order_id = o.order_id

INNER JOIN core.customers AS c
    ON o.customer_id = c.customer_id

GROUP BY
    c.customer_state

HAVING
    COUNT(*) >= 500

ORDER BY
    on_time_delivery_rate_pct ASC;
GO

-- ============================================================
-- 9. SELLER FULFILLMENT PERFORMANCE
-- ============================================================

;WITH seller_orders AS
(
    SELECT
        oi.seller_id,
        oi.order_id,

        MAX(oi.shipping_limit_date)
            AS shipping_limit_date,

        o.order_delivered_carrier_date,

        d.on_time_flag,
        d.delivery_days,
        d.days_vs_estimate

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN analytics.delivery_performance AS d
        ON oi.order_id = d.order_id

    WHERE
        o.order_delivered_carrier_date IS NOT NULL

    GROUP BY
        oi.seller_id,
        oi.order_id,
        o.order_delivered_carrier_date,
        d.on_time_flag,
        d.delivery_days,
        d.days_vs_estimate
)

SELECT
    seller_id,

    COUNT(*) AS delivered_orders,

    CAST(
        SUM(
            CASE
                WHEN order_delivered_carrier_date
                     > shipping_limit_date
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS shipping_limit_breach_rate_pct,

    CAST(
        SUM(
            CASE
                WHEN on_time_flag = 0
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS late_customer_delivery_rate_pct,

    CAST(
        AVG(
            CAST(delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days

FROM seller_orders

GROUP BY
    seller_id

HAVING
    COUNT(*) >= 100

ORDER BY
    late_customer_delivery_rate_pct DESC;
GO

-- ============================================================
-- 10. SHIPPING-LIMIT BREACH VS CUSTOMER DELIVERY LATENESS
-- ============================================================

;WITH seller_orders AS
(
    SELECT
        oi.seller_id,
        oi.order_id,

        MAX(oi.shipping_limit_date)
            AS shipping_limit_date,

        o.order_delivered_carrier_date,

        d.on_time_flag,
        d.delivery_days,
        d.days_vs_estimate

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN analytics.delivery_performance AS d
        ON oi.order_id = d.order_id

    WHERE
        o.order_delivered_carrier_date IS NOT NULL

    GROUP BY
        oi.seller_id,
        oi.order_id,
        o.order_delivered_carrier_date,
        d.on_time_flag,
        d.delivery_days,
        d.days_vs_estimate
),

classified_orders AS
(
    SELECT
        *,

        CASE
            WHEN order_delivered_carrier_date
                 > shipping_limit_date
            THEN 'Shipping Limit Breached'
            ELSE 'Within Shipping Limit'
        END AS shipping_status

    FROM seller_orders
)

SELECT
    shipping_status,

    COUNT(*) AS seller_order_count,

    CAST(
        SUM(
            CASE
                WHEN on_time_flag = 0
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS late_customer_delivery_rate_pct,

    CAST(
        AVG(
            CAST(delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    CAST(
        AVG(
            CAST(days_vs_estimate AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_days_vs_estimate

FROM classified_orders

GROUP BY
    shipping_status

ORDER BY
    shipping_status;
GO

-- ============================================================
-- 11. ORDER-LEVEL SHIPPING-LIMIT BREACH VS DELIVERY LATENESS
-- ============================================================

;WITH order_shipping_status AS
(
    SELECT
        oi.order_id,

        MAX(
            CASE
                WHEN o.order_delivered_carrier_date
                     > oi.shipping_limit_date
                THEN 1
                ELSE 0
            END
        ) AS any_shipping_limit_breach

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN analytics.delivery_performance AS d
        ON oi.order_id = d.order_id

    WHERE
        o.order_delivered_carrier_date IS NOT NULL

    GROUP BY
        oi.order_id
)

SELECT
    CASE
        WHEN s.any_shipping_limit_breach = 1
        THEN 'Shipping Limit Breached'
        ELSE 'Within Shipping Limit'
    END AS shipping_status,

    COUNT(*) AS order_count,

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
    ) AS late_customer_delivery_rate_pct,

    CAST(
        AVG(
            CAST(d.delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    CAST(
        AVG(
            CAST(d.days_vs_estimate AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_days_vs_estimate

FROM order_shipping_status AS s

INNER JOIN analytics.delivery_performance AS d
    ON s.order_id = d.order_id

GROUP BY
    s.any_shipping_limit_breach

ORDER BY
    shipping_status;
GO