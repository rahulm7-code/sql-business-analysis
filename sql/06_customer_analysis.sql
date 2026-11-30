/*
Project: SQL Business Analysis — Olist E-Commerce
File: 06_customer_analysis.sql

Purpose:
Analyze customer purchasing behavior, repeat activity,
and time to second purchase.

Key Principle:
customer_unique_id is used to represent the same customer
across multiple orders. customer_id is order-specific and
must not be used for repeat-purchase analysis.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. CREATE CUSTOMER ORDER HISTORY VIEW
-- ============================================================

CREATE OR ALTER VIEW analytics.customer_order_history
AS
SELECT
    c.customer_unique_id,
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,

    ROW_NUMBER() OVER
    (
        PARTITION BY c.customer_unique_id
        ORDER BY
            o.order_purchase_timestamp,
            o.order_id
    ) AS customer_order_number

FROM core.customers AS c

INNER JOIN core.orders AS o
    ON c.customer_id = o.customer_id;
GO


-- ============================================================
-- 2. VERIFY CUSTOMER ORDER HISTORY
-- ============================================================

SELECT
    COUNT(*) AS total_order_rows,

    COUNT(DISTINCT customer_unique_id)
        AS unique_customers,

    MAX(customer_order_number)
        AS maximum_orders_for_one_customer

FROM analytics.customer_order_history;
GO

-- ============================================================
-- 3. REPEAT CUSTOMER RATE
-- ============================================================

;WITH delivered_customer_orders AS
(
    SELECT
        customer_unique_id,
        COUNT(*) AS delivered_order_count

    FROM analytics.customer_order_history

    WHERE order_status = 'delivered'

    GROUP BY
        customer_unique_id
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
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS repeat_customer_rate_pct

FROM delivered_customer_orders;
GO

-- ============================================================
-- 4. DAYS TO SECOND DELIVERED PURCHASE
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        customer_unique_id,
        order_id,
        order_purchase_timestamp,

        ROW_NUMBER() OVER
        (
            PARTITION BY customer_unique_id
            ORDER BY
                order_purchase_timestamp,
                order_id
        ) AS delivered_order_number

    FROM analytics.customer_order_history

    WHERE order_status = 'delivered'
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
        customer_unique_id,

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
-- 5. 90-DAY REPEAT PURCHASE RATE
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        customer_unique_id,
        order_id,
        order_purchase_timestamp,

        ROW_NUMBER() OVER
        (
            PARTITION BY customer_unique_id
            ORDER BY
                order_purchase_timestamp,
                order_id
        ) AS delivered_order_number

    FROM analytics.customer_order_history

    WHERE order_status = 'delivered'
),

customer_purchase_dates AS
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

observation_window AS
(
    SELECT
        MAX(order_purchase_timestamp) AS dataset_end_date

    FROM analytics.customer_order_history

    WHERE order_status = 'delivered'
),

eligible_customers AS
(
    SELECT
        c.customer_unique_id,
        c.first_purchase_date,
        c.second_purchase_date

    FROM customer_purchase_dates AS c

    CROSS JOIN observation_window AS o

    WHERE
        c.first_purchase_date <= DATEADD(
            DAY,
            -90,
            o.dataset_end_date
        )
)

SELECT
    COUNT(*) AS eligible_customers,

    SUM(
        CASE
            WHEN second_purchase_date IS NOT NULL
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
                WHEN second_purchase_date IS NOT NULL
                     AND second_purchase_date <= DATEADD(
                         DAY,
                         90,
                         first_purchase_date
                     )
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS repeat_purchase_90_day_rate_pct

FROM eligible_customers;
GO

-- ============================================================
-- 6. REPEAT CUSTOMER RATE BY STATE
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        c.customer_unique_id,
        c.customer_state,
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
        customer_state,
        delivered_order_count

    FROM delivered_orders

    WHERE delivered_order_number = 1
)

SELECT
    customer_state,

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
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS repeat_customer_rate_pct

FROM customer_summary

GROUP BY
    customer_state

HAVING COUNT(*) >= 500

ORDER BY
    repeat_customer_rate_pct DESC;
GO

-- ============================================================
-- 7. 90-DAY REPEAT PURCHASE RATE BY STATE
-- ============================================================

;WITH delivered_orders AS
(
    SELECT
        c.customer_unique_id,
        c.customer_state,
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

customer_purchase_summary AS
(
    SELECT
        customer_unique_id,

        MAX(
            CASE
                WHEN delivered_order_number = 1
                THEN customer_state
            END
        ) AS first_purchase_state,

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

dataset_window AS
(
    SELECT
        MAX(order_purchase_timestamp) AS dataset_end_date

    FROM delivered_orders
),

eligible_customers AS
(
    SELECT
        c.*

    FROM customer_purchase_summary AS c

    CROSS JOIN dataset_window AS d

    WHERE
        c.first_purchase_date <= DATEADD(
            DAY,
            -90,
            d.dataset_end_date
        )
)

SELECT
    first_purchase_state AS customer_state,

    COUNT(*) AS eligible_customers,

    SUM(
        CASE
            WHEN second_purchase_date IS NOT NULL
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
                WHEN second_purchase_date IS NOT NULL
                     AND second_purchase_date <= DATEADD(
                         DAY,
                         90,
                         first_purchase_date
                     )
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS repeat_90_day_rate_pct

FROM eligible_customers

GROUP BY
    first_purchase_state

HAVING COUNT(*) >= 500

ORDER BY
    repeat_90_day_rate_pct DESC;
GO