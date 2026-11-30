/*
Project: SQL Business Analysis — Olist E-Commerce
File: 08_payment_analysis.sql

Purpose:
Analyze payment behavior, payment-method mix,
installments, and multi-method transactions.

Key Principle:
An order may contain multiple payment rows.
Payment data must therefore be aggregated to order level
before calculating order-level payment metrics.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. CREATE ORDER-LEVEL PAYMENT SUMMARY
-- ============================================================

CREATE OR ALTER VIEW analytics.order_payment_summary
AS
SELECT
    order_id,

    COUNT(*) AS payment_row_count,

    COUNT(DISTINCT payment_type)
        AS distinct_payment_methods,

    SUM(payment_value)
        AS total_payment_value,

    MAX(payment_installments)
        AS maximum_installments

FROM core.order_payments

GROUP BY
    order_id;
GO


-- ============================================================
-- 2. VERIFY ORDER-LEVEL PAYMENT SUMMARY
-- ============================================================

SELECT
    COUNT(*) AS orders_with_payment,

    SUM(payment_row_count) AS total_payment_rows,

    CAST(
        SUM(total_payment_value)
        AS DECIMAL(18,2)
    ) AS total_payment_value,

    MAX(payment_row_count)
        AS maximum_payment_rows_per_order,

    MAX(distinct_payment_methods)
        AS maximum_payment_methods_per_order

FROM analytics.order_payment_summary;
GO

-- ============================================================
-- 3. PAYMENT METHOD MIX
-- ============================================================

SELECT
    payment_type,

    COUNT(*) AS payment_rows,

    COUNT(DISTINCT order_id) AS orders_using_method,

    CAST(
        SUM(payment_value)
        AS DECIMAL(18,2)
    ) AS payment_value,

    CAST(
        SUM(payment_value) * 100.0
        / SUM(SUM(payment_value)) OVER ()
        AS DECIMAL(10,2)
    ) AS payment_value_share_pct,

    CAST(
        AVG(CAST(payment_value AS DECIMAL(18,2)))
        AS DECIMAL(18,2)
    ) AS average_payment_row_value,

    CAST(
        AVG(CAST(payment_installments AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS average_installments

FROM core.order_payments

GROUP BY
    payment_type

ORDER BY
    payment_value DESC;
GO

-- ============================================================
-- 4. CREDIT CARD INSTALLMENTS VS ORDER VALUE
-- ============================================================

;WITH credit_card_orders AS
(
    SELECT
        order_id,

        MAX(payment_installments) AS installments,

        SUM(payment_value) AS credit_card_payment_value

    FROM core.order_payments

    WHERE payment_type = 'credit_card'

    GROUP BY
        order_id
)

SELECT
    CASE
        WHEN installments = 1 THEN '1'
        WHEN installments BETWEEN 2 AND 3 THEN '2-3'
        WHEN installments BETWEEN 4 AND 6 THEN '4-6'
        WHEN installments BETWEEN 7 AND 12 THEN '7-12'
        ELSE '13+'
    END AS installment_band,

    COUNT(*) AS orders,

    CAST(
        AVG(
            CAST(credit_card_payment_value AS DECIMAL(18,2))
        )
        AS DECIMAL(18,2)
    ) AS average_order_payment_value,

    CAST(
        MIN(credit_card_payment_value)
        AS DECIMAL(18,2)
    ) AS minimum_order_payment_value,

    CAST(
        MAX(credit_card_payment_value)
        AS DECIMAL(18,2)
    ) AS maximum_order_payment_value

FROM credit_card_orders

GROUP BY
    CASE
        WHEN installments = 1 THEN '1'
        WHEN installments BETWEEN 2 AND 3 THEN '2-3'
        WHEN installments BETWEEN 4 AND 6 THEN '4-6'
        WHEN installments BETWEEN 7 AND 12 THEN '7-12'
        ELSE '13+'
    END

ORDER BY
    CASE
        WHEN CASE
                WHEN installments = 1 THEN '1'
                WHEN installments BETWEEN 2 AND 3 THEN '2-3'
                WHEN installments BETWEEN 4 AND 6 THEN '4-6'
                WHEN installments BETWEEN 7 AND 12 THEN '7-12'
                ELSE '13+'
             END = '1' THEN 1
        WHEN CASE
                WHEN installments = 1 THEN '1'
                WHEN installments BETWEEN 2 AND 3 THEN '2-3'
                WHEN installments BETWEEN 4 AND 6 THEN '4-6'
                WHEN installments BETWEEN 7 AND 12 THEN '7-12'
                ELSE '13+'
             END = '2-3' THEN 2
        WHEN CASE
                WHEN installments = 1 THEN '1'
                WHEN installments BETWEEN 2 AND 3 THEN '2-3'
                WHEN installments BETWEEN 4 AND 6 THEN '4-6'
                WHEN installments BETWEEN 7 AND 12 THEN '7-12'
                ELSE '13+'
             END = '4-6' THEN 3
        WHEN CASE
                WHEN installments = 1 THEN '1'
                WHEN installments BETWEEN 2 AND 3 THEN '2-3'
                WHEN installments BETWEEN 4 AND 6 THEN '4-6'
                WHEN installments BETWEEN 7 AND 12 THEN '7-12'
                ELSE '13+'
             END = '7-12' THEN 4
        ELSE 5
    END;
GO

-- ============================================================
-- 5. SINGLE VS MULTI-PAYMENT-METHOD ORDERS
-- ============================================================

SELECT
    CASE
        WHEN distinct_payment_methods = 1
            THEN 'Single Payment Method'
        ELSE 'Multiple Payment Methods'
    END AS payment_method_structure,

    COUNT(*) AS orders,

    CAST(
        COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS order_share_pct,

    CAST(
        AVG(
            CAST(total_payment_value AS DECIMAL(18,2))
        )
        AS DECIMAL(18,2)
    ) AS average_order_payment_value,

    CAST(
        AVG(
            CAST(payment_row_count AS DECIMAL(10,2))
        )
        AS DECIMAL(10,2)
    ) AS average_payment_rows_per_order

FROM analytics.order_payment_summary

GROUP BY
    CASE
        WHEN distinct_payment_methods = 1
            THEN 'Single Payment Method'
        ELSE 'Multiple Payment Methods'
    END

ORDER BY
    orders DESC;
GO

-- ============================================================
-- 6. MULTI-PAYMENT-METHOD COMBINATIONS
-- ============================================================

;WITH multi_method_orders AS
(
    SELECT
        order_id

    FROM core.order_payments

    GROUP BY
        order_id

    HAVING
        COUNT(DISTINCT payment_type) > 1
),

order_methods AS
(
    SELECT DISTINCT
        p.order_id,
        p.payment_type

    FROM core.order_payments AS p

    INNER JOIN multi_method_orders AS m
        ON p.order_id = m.order_id
),

method_combinations AS
(
    SELECT
        m1.order_id,

        STRING_AGG(
            m1.payment_type,
            ' + '
        ) WITHIN GROUP (
            ORDER BY m1.payment_type
        ) AS payment_method_combination

    FROM order_methods AS m1

    GROUP BY
        m1.order_id
)

SELECT
    payment_method_combination,

    COUNT(*) AS orders,

    CAST(
        COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS share_of_multi_method_orders_pct

FROM method_combinations

GROUP BY
    payment_method_combination

ORDER BY
    orders DESC;
GO