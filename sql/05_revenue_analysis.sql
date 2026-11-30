/*
Project: SQL Business Analysis — Olist E-Commerce
File: 05_revenue_analysis.sql

Purpose:
Analyze commercial performance using delivered orders,
order-item merchandise value, freight value, and order volume.

Key Principle:
Order-item data is aggregated to order level before being used
in higher-level KPI calculations to prevent double counting.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. CREATE ORDER-LEVEL FINANCIAL VIEW
-- ============================================================

CREATE OR ALTER VIEW analytics.order_financials
AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,

    COUNT(oi.order_item_id) AS item_count,

    SUM(oi.price) AS merchandise_value,

    SUM(oi.freight_value) AS freight_value,

    SUM(
        oi.price + oi.freight_value
    ) AS customer_order_value

FROM core.orders AS o

INNER JOIN core.order_items AS oi
    ON o.order_id = oi.order_id

GROUP BY
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp;
GO


-- ============================================================
-- 2. VERIFY ORDER-LEVEL FINANCIAL VIEW
-- ============================================================

SELECT
    COUNT(*) AS orders_with_items,

    SUM(item_count) AS total_item_rows,

    CAST(
        SUM(merchandise_value)
        AS DECIMAL(18,2)
    ) AS total_merchandise_value,

    CAST(
        SUM(freight_value)
        AS DECIMAL(18,2)
    ) AS total_freight_value

FROM analytics.order_financials;
GO

-- ============================================================
-- 3. OVERALL DELIVERED COMMERCIAL KPIs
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
        AS DECIMAL(18,2)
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
-- 4. MONTHLY DELIVERED REVENUE AND AOV TREND
-- ============================================================

SELECT
    DATEFROMPARTS(
        YEAR(order_purchase_timestamp),
        MONTH(order_purchase_timestamp),
        1
    ) AS order_month,

    COUNT(*) AS delivered_orders,

    CAST(
        SUM(merchandise_value)
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        SUM(freight_value)
        AS DECIMAL(18,2)
    ) AS freight_value,

    CAST(
        AVG(merchandise_value)
        AS DECIMAL(18,2)
    ) AS average_order_value,

    CAST(
        AVG(CAST(item_count AS DECIMAL(18,2)))
        AS DECIMAL(10,2)
    ) AS average_items_per_order

FROM analytics.order_financials

WHERE order_status = 'delivered'

GROUP BY
    DATEFROMPARTS(
        YEAR(order_purchase_timestamp),
        MONTH(order_purchase_timestamp),
        1
    )

ORDER BY
    order_month;
GO

-- ============================================================
-- 5. MONTH-OVER-MONTH REVENUE AND ORDER GROWTH
-- ============================================================

;WITH monthly_performance AS
(
    SELECT
        DATEFROMPARTS(
            YEAR(order_purchase_timestamp),
            MONTH(order_purchase_timestamp),
            1
        ) AS order_month,

        COUNT(*) AS delivered_orders,

        SUM(merchandise_value) AS merchandise_revenue,

        AVG(merchandise_value) AS average_order_value

    FROM analytics.order_financials

    WHERE
        order_status = 'delivered'
        AND order_purchase_timestamp >= '2017-01-01'

    GROUP BY
        DATEFROMPARTS(
            YEAR(order_purchase_timestamp),
            MONTH(order_purchase_timestamp),
            1
        )
),

monthly_with_prior AS
(
    SELECT
        order_month,
        delivered_orders,
        merchandise_revenue,
        average_order_value,

        LAG(delivered_orders)
            OVER (ORDER BY order_month)
            AS prior_month_orders,

        LAG(merchandise_revenue)
            OVER (ORDER BY order_month)
            AS prior_month_revenue

    FROM monthly_performance
)

SELECT
    order_month,

    delivered_orders,

    CAST(
        merchandise_revenue
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        average_order_value
        AS DECIMAL(18,2)
    ) AS average_order_value,

    CAST(
        (
            delivered_orders - prior_month_orders
        ) * 100.0
        / NULLIF(prior_month_orders, 0)
        AS DECIMAL(10,2)
    ) AS order_growth_pct,

    CAST(
        (
            merchandise_revenue - prior_month_revenue
        ) * 100.0
        / NULLIF(prior_month_revenue, 0)
        AS DECIMAL(10,2)
    ) AS revenue_growth_pct

FROM monthly_with_prior

ORDER BY order_month;
GO

-- ============================================================
-- 6. REVENUE GROWTH DRIVER ANALYSIS
-- ============================================================

;WITH monthly_performance AS
(
    SELECT
        DATEFROMPARTS(
            YEAR(order_purchase_timestamp),
            MONTH(order_purchase_timestamp),
            1
        ) AS order_month,

        COUNT(*) AS delivered_orders,

        SUM(merchandise_value) AS merchandise_revenue,

        AVG(merchandise_value) AS average_order_value

    FROM analytics.order_financials

    WHERE
        order_status = 'delivered'
        AND order_purchase_timestamp >= '2017-01-01'

    GROUP BY
        DATEFROMPARTS(
            YEAR(order_purchase_timestamp),
            MONTH(order_purchase_timestamp),
            1
        )
),

growth AS
(
    SELECT
        order_month,
        delivered_orders,
        merchandise_revenue,
        average_order_value,

        LAG(delivered_orders)
            OVER (ORDER BY order_month)
            AS prior_orders,

        LAG(merchandise_revenue)
            OVER (ORDER BY order_month)
            AS prior_revenue,

        LAG(average_order_value)
            OVER (ORDER BY order_month)
            AS prior_aov

    FROM monthly_performance
)

SELECT
    order_month,

    delivered_orders,

    CAST(
        merchandise_revenue
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        average_order_value
        AS DECIMAL(18,2)
    ) AS average_order_value,

    CAST(
        (delivered_orders - prior_orders)
        * 100.0
        / NULLIF(prior_orders, 0)
        AS DECIMAL(10,2)
    ) AS order_growth_pct,

    CAST(
        (average_order_value - prior_aov)
        * 100.0
        / NULLIF(prior_aov, 0)
        AS DECIMAL(10,2)
    ) AS aov_growth_pct,

    CAST(
        (merchandise_revenue - prior_revenue)
        * 100.0
        / NULLIF(prior_revenue, 0)
        AS DECIMAL(10,2)
    ) AS revenue_growth_pct,

    CASE
        WHEN ABS(
            (delivered_orders - prior_orders)
            * 100.0
            / NULLIF(prior_orders, 0)
        )
        >
        ABS(
            (average_order_value - prior_aov)
            * 100.0
            / NULLIF(prior_aov, 0)
        )
        THEN 'Order Volume'

        WHEN prior_orders IS NULL
            OR prior_aov IS NULL
        THEN 'N/A'

        ELSE 'Average Order Value'
    END AS primary_growth_driver

FROM growth

ORDER BY order_month;
GO

-- ============================================================
-- 7. PRODUCT CATEGORY REVENUE PERFORMANCE
-- ============================================================

SELECT
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,

    COUNT(DISTINCT oi.order_id) AS delivered_orders,

    COUNT(*) AS items_sold,

    CAST(
        SUM(oi.price)
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        AVG(oi.price)
        AS DECIMAL(18,2)
    ) AS average_item_price,

    CAST(
        SUM(oi.freight_value)
        AS DECIMAL(18,2)
    ) AS freight_value,

    CAST(
        SUM(oi.freight_value)
        / NULLIF(SUM(oi.price), 0)
        * 100
        AS DECIMAL(10,2)
    ) AS freight_to_revenue_pct

FROM core.order_items AS oi

INNER JOIN core.orders AS o
    ON oi.order_id = o.order_id

INNER JOIN core.products AS p
    ON oi.product_id = p.product_id

LEFT JOIN core.product_category_translation AS t
    ON p.product_category_name = t.product_category_name

WHERE
    o.order_status = 'delivered'

GROUP BY
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'Unknown'
    )

ORDER BY
    merchandise_revenue DESC;
GO

-- ============================================================
-- 8. CATEGORY REVENUE VS FREIGHT EFFICIENCY
-- ============================================================

;WITH category_performance AS
(
    SELECT
        COALESCE(
            t.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,

        COUNT(DISTINCT oi.order_id) AS delivered_orders,

        COUNT(*) AS items_sold,

        SUM(oi.price) AS merchandise_revenue,

        SUM(oi.freight_value) AS freight_value,

        SUM(oi.freight_value)
            / NULLIF(SUM(oi.price), 0)
            * 100 AS freight_to_revenue_pct

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN core.products AS p
        ON oi.product_id = p.product_id

    LEFT JOIN core.product_category_translation AS t
        ON p.product_category_name = t.product_category_name

    WHERE
        o.order_status = 'delivered'

    GROUP BY
        COALESCE(
            t.product_category_name_english,
            p.product_category_name,
            'Unknown'
        )
)

SELECT
    product_category,

    delivered_orders,

    items_sold,

    CAST(
        merchandise_revenue
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        freight_value
        AS DECIMAL(18,2)
    ) AS freight_value,

    CAST(
        freight_to_revenue_pct
        AS DECIMAL(10,2)
    ) AS freight_to_revenue_pct,

    DENSE_RANK() OVER (
        ORDER BY merchandise_revenue DESC
    ) AS revenue_rank,

    DENSE_RANK() OVER (
        ORDER BY freight_to_revenue_pct ASC
    ) AS freight_efficiency_rank

FROM category_performance

WHERE
    delivered_orders >= 500

ORDER BY
    merchandise_revenue DESC;
GO

-- ============================================================
-- 9. SELLER REVENUE CONCENTRATION
-- ============================================================

;WITH seller_performance AS
(
    SELECT
        oi.seller_id,

        COUNT(DISTINCT oi.order_id) AS delivered_orders,

        COUNT(*) AS items_sold,

        SUM(oi.price) AS merchandise_revenue,

        SUM(oi.freight_value) AS freight_value

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    WHERE
        o.order_status = 'delivered'

    GROUP BY
        oi.seller_id
),

ranked_sellers AS
(
    SELECT
        seller_id,
        delivered_orders,
        items_sold,
        merchandise_revenue,
        freight_value,

        ROW_NUMBER() OVER (
            ORDER BY merchandise_revenue DESC
        ) AS revenue_rank,

        COUNT(*) OVER () AS total_sellers,

        SUM(merchandise_revenue) OVER () AS total_revenue,

        SUM(merchandise_revenue) OVER
        (
            ORDER BY merchandise_revenue DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_revenue

    FROM seller_performance
)

SELECT TOP 20
    seller_id,

    delivered_orders,

    items_sold,

    CAST(
        merchandise_revenue
        AS DECIMAL(18,2)
    ) AS merchandise_revenue,

    CAST(
        merchandise_revenue
        / NULLIF(total_revenue, 0)
        * 100
        AS DECIMAL(10,2)
    ) AS revenue_share_pct,

    CAST(
        cumulative_revenue
        / NULLIF(total_revenue, 0)
        * 100
        AS DECIMAL(10,2)
    ) AS cumulative_revenue_share_pct,

    revenue_rank

FROM ranked_sellers

ORDER BY revenue_rank;
GO

-- ============================================================
-- 10. TOP 10 PERCENT OF SELLERS — REVENUE SHARE
-- ============================================================

;WITH seller_performance AS
(
    SELECT
        oi.seller_id,
        SUM(oi.price) AS merchandise_revenue

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    WHERE
        o.order_status = 'delivered'

    GROUP BY
        oi.seller_id
),

ranked_sellers AS
(
    SELECT
        seller_id,
        merchandise_revenue,

        ROW_NUMBER() OVER (
            ORDER BY merchandise_revenue DESC
        ) AS revenue_rank,

        COUNT(*) OVER () AS total_sellers

    FROM seller_performance
)

SELECT
    COUNT(*) AS sellers_in_top_10_pct,

    CAST(
        SUM(merchandise_revenue)
        AS DECIMAL(18,2)
    ) AS top_10_pct_revenue,

    CAST(
        SUM(merchandise_revenue)
        /
        NULLIF(
            (
                SELECT SUM(merchandise_revenue)
                FROM seller_performance
            ),
            0
        )
        * 100
        AS DECIMAL(10,2)
    ) AS top_10_pct_revenue_share

FROM ranked_sellers

WHERE revenue_rank <= CEILING(total_sellers * 0.10);
GO

-- ============================================================
-- 11. SELLER REVENUE CONCENTRATION BY PERCENTILE
-- ============================================================

;WITH seller_performance AS
(
    SELECT
        oi.seller_id,
        SUM(oi.price) AS merchandise_revenue

    FROM core.order_items AS oi

    INNER JOIN core.orders AS o
        ON oi.order_id = o.order_id

    WHERE
        o.order_status = 'delivered'

    GROUP BY
        oi.seller_id
),

ranked_sellers AS
(
    SELECT
        seller_id,
        merchandise_revenue,

        ROW_NUMBER() OVER (
            ORDER BY merchandise_revenue DESC
        ) AS revenue_rank,

        COUNT(*) OVER () AS total_sellers,

        SUM(merchandise_revenue) OVER () AS total_revenue

    FROM seller_performance
)

SELECT
    'Top 1%' AS seller_group,

    CAST(
        SUM(
            CASE
                WHEN revenue_rank <= CEILING(total_sellers * 0.01)
                THEN merchandise_revenue
                ELSE 0
            END
        )
        / MAX(total_revenue)
        * 100
        AS DECIMAL(10,2)
    ) AS revenue_share_pct

FROM ranked_sellers

UNION ALL

SELECT
    'Top 5%',

    CAST(
        SUM(
            CASE
                WHEN revenue_rank <= CEILING(total_sellers * 0.05)
                THEN merchandise_revenue
                ELSE 0
            END
        )
        / MAX(total_revenue)
        * 100
        AS DECIMAL(10,2)
    )

FROM ranked_sellers

UNION ALL

SELECT
    'Top 10%',

    CAST(
        SUM(
            CASE
                WHEN revenue_rank <= CEILING(total_sellers * 0.10)
                THEN merchandise_revenue
                ELSE 0
            END
        )
        / MAX(total_revenue)
        * 100
        AS DECIMAL(10,2)
    )

FROM ranked_sellers

UNION ALL

SELECT
    'Top 20%',

    CAST(
        SUM(
            CASE
                WHEN revenue_rank <= CEILING(total_sellers * 0.20)
                THEN merchandise_revenue
                ELSE 0
            END
        )
        / MAX(total_revenue)
        * 100
        AS DECIMAL(10,2)
    )

FROM ranked_sellers;
GO