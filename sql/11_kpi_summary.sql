/*
Project: SQL Business Analysis — Olist E-Commerce
File: 11_kpi_summary.sql

Purpose:
Provide a concise executive-level summary of the
project's headline business KPIs.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. COMMERCIAL KPI SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS delivered_orders,

    CAST(
        SUM(merchandise_value)
        AS DECIMAL(18,2)
    ) AS delivered_merchandise_revenue,

    CAST(
        SUM(freight_value)
        AS DECIMAL(18,2)
    ) AS delivered_freight_value,

    CAST(
        AVG(merchandise_value)
        AS DECIMAL(18,2)
    ) AS average_order_value,

    CAST(
        AVG(CAST(item_count AS DECIMAL(18,2)))
        AS DECIMAL(10,2)
    ) AS average_items_per_order,

    CAST(
        SUM(freight_value)
        / NULLIF(SUM(merchandise_value), 0)
        * 100
        AS DECIMAL(10,2)
    ) AS freight_to_revenue_pct

FROM analytics.order_financials

WHERE order_status = 'delivered';
GO

-- ============================================================
-- 2. CUSTOMER KPI SUMMARY
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,

        ROW_NUMBER() OVER
        (
            PARTITION BY c.customer_unique_id
            ORDER BY
                o.order_purchase_timestamp,
                o.order_id
        ) AS delivered_order_number,

        COUNT(*) OVER
        (
            PARTITION BY c.customer_unique_id
        ) AS delivered_order_count

    FROM core.orders AS o

    INNER JOIN core.customers AS c
        ON o.customer_id = c.customer_id

    WHERE
        o.order_status = 'delivered'
),

customer_summary AS
(
    SELECT
        customer_unique_id,

        MAX(delivered_order_count)
            AS delivered_order_count,

        MAX(
            CASE
                WHEN delivered_order_number = 1
                THEN order_purchase_timestamp
            END
        ) AS first_purchase_date,

        MAX(
            CASE
                WHEN delivered_order_number = 2
                THEN order_purchase_timestamp
            END
        ) AS second_purchase_date

    FROM delivered_orders

    GROUP BY
        customer_unique_id
),

dataset_window AS
(
    SELECT
        MAX(order_purchase_timestamp)
            AS dataset_end_date

    FROM delivered_orders
)

SELECT
    COUNT(*) AS customers_with_delivered_orders,

    SUM(
        CASE
            WHEN delivered_order_count >= 2
            THEN 1
            ELSE 0
        END
    ) AS repeat_customers,

    CAST(
        SUM(
            CASE
                WHEN delivered_order_count >= 2
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / COUNT(*)
        AS DECIMAL(10,2)
    ) AS repeat_customer_rate_pct,

    SUM(
        CASE
            WHEN first_purchase_date <= DATEADD(
                    DAY,
                    -90,
                    d.dataset_end_date
                 )
            THEN 1
            ELSE 0
        END
    ) AS eligible_90_day_customers,

    SUM(
        CASE
            WHEN first_purchase_date <= DATEADD(
                    DAY,
                    -90,
                    d.dataset_end_date
                 )
             AND second_purchase_date IS NOT NULL
             AND second_purchase_date <= DATEADD(
                    DAY,
                    90,
                    first_purchase_date
                 )
            THEN 1
            ELSE 0
        END
    ) AS repeat_within_90_days,

    CAST(
        SUM(
            CASE
                WHEN first_purchase_date <= DATEADD(
                        DAY,
                        -90,
                        d.dataset_end_date
                     )
                 AND second_purchase_date IS NOT NULL
                 AND second_purchase_date <= DATEADD(
                        DAY,
                        90,
                        first_purchase_date
                     )
                THEN 1
                ELSE 0
            END
        ) * 100.0
        /
        NULLIF(
            SUM(
                CASE
                    WHEN first_purchase_date <= DATEADD(
                            DAY,
                            -90,
                            d.dataset_end_date
                         )
                    THEN 1
                    ELSE 0
                END
            ),
            0
        )
        AS DECIMAL(10,2)
    ) AS repeat_90_day_rate_pct

FROM customer_summary

CROSS JOIN dataset_window AS d;
GO

-- ============================================================
-- 3. DAYS TO SECOND DELIVERED PURCHASE
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,

        ROW_NUMBER() OVER
        (
            PARTITION BY c.customer_unique_id
            ORDER BY
                o.order_purchase_timestamp,
                o.order_id
        ) AS delivered_order_number

    FROM core.orders AS o

    INNER JOIN core.customers AS c
        ON o.customer_id = c.customer_id

    WHERE
        o.order_status = 'delivered'
),

repeat_purchase_dates AS
(
    SELECT
        customer_unique_id,

        MAX(
            CASE
                WHEN delivered_order_number = 1
                THEN order_purchase_timestamp
            END
        ) AS first_purchase_date,

        MAX(
            CASE
                WHEN delivered_order_number = 2
                THEN order_purchase_timestamp
            END
        ) AS second_purchase_date

    FROM delivered_orders

    WHERE delivered_order_number <= 2

    GROUP BY
        customer_unique_id
),

days_to_second_purchase AS
(
    SELECT
        DATEDIFF(
            DAY,
            first_purchase_date,
            second_purchase_date
        ) AS days_to_second_purchase

    FROM repeat_purchase_dates

    WHERE second_purchase_date IS NOT NULL
)

SELECT DISTINCT
    COUNT(*) OVER () AS repeat_customers,

    CAST(
        AVG(
            CAST(days_to_second_purchase AS DECIMAL(18,2))
        ) OVER ()
        AS DECIMAL(10,2)
    ) AS average_days_to_second_purchase,

    CAST(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (
            ORDER BY days_to_second_purchase
        )
        OVER ()
        AS DECIMAL(10,2)
    ) AS median_days_to_second_purchase

FROM days_to_second_purchase;
GO

-- ============================================================
-- 4. FULFILLMENT KPI SUMMARY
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
        AVG(
            CAST(delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    SUM(
        CASE
            WHEN delivery_segment = '8+ Days Late'
            THEN 1
            ELSE 0
        END
    ) AS orders_8_plus_days_late,

    CAST(
        SUM(
            CASE
                WHEN delivery_segment = '8+ Days Late'
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS orders_8_plus_days_late_pct

FROM analytics.delivery_performance;
GO

-- ============================================================
-- 5. CUSTOMER EXPERIENCE KPI SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS delivered_orders_with_timing,

    COUNT(r.order_id) AS reviewed_delivered_orders,

    CAST(
        COUNT(r.order_id) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS review_coverage_pct,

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
        / NULLIF(COUNT(r.order_id), 0)
        AS DECIMAL(10,2)
    ) AS low_review_rate_pct

FROM analytics.delivery_performance AS d

LEFT JOIN analytics.order_latest_review AS r
    ON d.order_id = r.order_id;
GO

-- ============================================================
-- 6. DELIVERY DELAY VS CUSTOMER EXPERIENCE SUMMARY
-- ============================================================

SELECT
    CAST(
        AVG(
            CASE
                WHEN d.delivery_segment = 'Early'
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        AS DECIMAL(10,2)
    ) AS early_delivery_avg_review,

    CAST(
        AVG(
            CASE
                WHEN d.delivery_segment = '8+ Days Late'
                THEN CAST(r.review_score AS DECIMAL(10,2))
            END
        )
        AS DECIMAL(10,2)
    ) AS eight_plus_days_late_avg_review,

    CAST(
        SUM(
            CASE
                WHEN d.delivery_segment = 'Early'
                 AND r.review_score IN (1, 2)
                THEN 1
                ELSE 0
            END
        ) * 100.0
        /
        NULLIF(
            SUM(
                CASE
                    WHEN d.delivery_segment = 'Early'
                    THEN 1
                    ELSE 0
                END
            ),
            0
        )
        AS DECIMAL(10,2)
    ) AS early_delivery_low_review_rate_pct,

    CAST(
        SUM(
            CASE
                WHEN d.delivery_segment = '8+ Days Late'
                 AND r.review_score IN (1, 2)
                THEN 1
                ELSE 0
            END
        ) * 100.0
        /
        NULLIF(
            SUM(
                CASE
                    WHEN d.delivery_segment = '8+ Days Late'
                    THEN 1
                    ELSE 0
                END
            ),
            0
        )
        AS DECIMAL(10,2)
    ) AS eight_plus_days_late_low_review_rate_pct

FROM analytics.delivery_performance AS d

INNER JOIN analytics.order_latest_review AS r
    ON d.order_id = r.order_id;
GO

-- ============================================================
-- 7. SHIPPING-LIMIT BREACH IMPACT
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
    ) AS late_delivery_rate_pct,

    CAST(
        AVG(
            CAST(d.delivery_days AS DECIMAL(18,2))
        )
        AS DECIMAL(10,2)
    ) AS average_delivery_days

FROM order_shipping_status AS s

INNER JOIN analytics.delivery_performance AS d
    ON s.order_id = d.order_id

GROUP BY
    s.any_shipping_limit_breach

ORDER BY
    shipping_status;
GO