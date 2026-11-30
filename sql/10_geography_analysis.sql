/*
Project: SQL Business Analysis — Olist E-Commerce
File: 10_geography_analysis.sql

Purpose:
Analyze approximate seller-to-customer geographic distance
and its relationship with freight cost and delivery performance.

Important:
Olist provides ZIP-prefix-level geolocation rather than exact
customer and seller coordinates. Distances are therefore
approximate and should be interpreted as geographic indicators,
not precise route distances.
*/

USE OlistBusinessAnalysis;
GO


-- ============================================================
-- 1. VERIFY GEOLOCATION MATCH COVERAGE
-- ============================================================

SELECT
    COUNT(*) AS order_item_rows,

    SUM(
        CASE
            WHEN cg.geolocation_zip_code_prefix IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS customer_geo_matches,

    SUM(
        CASE
            WHEN sg.geolocation_zip_code_prefix IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS seller_geo_matches,

    SUM(
        CASE
            WHEN cg.geolocation_zip_code_prefix IS NOT NULL
             AND sg.geolocation_zip_code_prefix IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS complete_geo_matches,

    CAST(
        SUM(
            CASE
                WHEN cg.geolocation_zip_code_prefix IS NOT NULL
                 AND sg.geolocation_zip_code_prefix IS NOT NULL
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS complete_geo_match_rate_pct

FROM core.order_items AS oi

INNER JOIN core.orders AS o
    ON oi.order_id = o.order_id

INNER JOIN core.customers AS c
    ON o.customer_id = c.customer_id

INNER JOIN core.sellers AS s
    ON oi.seller_id = s.seller_id

LEFT JOIN core.geolocation_zip AS cg
    ON c.customer_zip_code_prefix
       = cg.geolocation_zip_code_prefix

LEFT JOIN core.geolocation_zip AS sg
    ON s.seller_zip_code_prefix
       = sg.geolocation_zip_code_prefix;
GO

-- ============================================================
-- 2. CREATE ORDER-ITEM GEOGRAPHIC DISTANCE VIEW
-- ============================================================

CREATE OR ALTER VIEW analytics.order_item_distance
AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.seller_id,
    oi.product_id,

    oi.price,
    oi.freight_value,

    c.customer_state,
    s.seller_state,

    cg.representative_latitude AS customer_lat,
    cg.representative_longitude AS customer_lng,

    sg.representative_latitude AS seller_lat,
    sg.representative_longitude AS seller_lng,

    geography::Point(
        sg.representative_latitude,
        sg.representative_longitude,
        4326
    ).STDistance(
        geography::Point(
            cg.representative_latitude,
            cg.representative_longitude,
            4326
        )
    ) / 1000.0 AS approximate_distance_km

FROM core.order_items AS oi

INNER JOIN core.orders AS o
    ON oi.order_id = o.order_id

INNER JOIN core.customers AS c
    ON o.customer_id = c.customer_id

INNER JOIN core.sellers AS s
    ON oi.seller_id = s.seller_id

INNER JOIN core.geolocation_zip AS cg
    ON c.customer_zip_code_prefix
       = cg.geolocation_zip_code_prefix

INNER JOIN core.geolocation_zip AS sg
    ON s.seller_zip_code_prefix
       = sg.geolocation_zip_code_prefix;
GO

-- ============================================================
-- 3. VERIFY DISTANCE CALCULATION
-- ============================================================

SELECT
    COUNT(*) AS geo_matched_item_rows,

    CAST(
        AVG(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS average_distance_km,

    CAST(
        MIN(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS minimum_distance_km,

    CAST(
        MAX(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS maximum_distance_km

FROM analytics.order_item_distance;
GO

-- ============================================================
-- 4. PROFILE DISTANCE DISTRIBUTION AND EXTREME VALUES
-- ============================================================

SELECT DISTINCT
    COUNT(*) OVER () AS geo_matched_item_rows,

    CAST(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (
            ORDER BY approximate_distance_km
        )
        OVER ()
        AS DECIMAL(18,2)
    ) AS median_distance_km,

    CAST(
        PERCENTILE_CONT(0.90)
        WITHIN GROUP (
            ORDER BY approximate_distance_km
        )
        OVER ()
        AS DECIMAL(18,2)
    ) AS p90_distance_km,

    CAST(
        PERCENTILE_CONT(0.95)
        WITHIN GROUP (
            ORDER BY approximate_distance_km
        )
        OVER ()
        AS DECIMAL(18,2)
    ) AS p95_distance_km,

    CAST(
        PERCENTILE_CONT(0.99)
        WITHIN GROUP (
            ORDER BY approximate_distance_km
        )
        OVER ()
        AS DECIMAL(18,2)
    ) AS p99_distance_km

FROM analytics.order_item_distance;
GO


-- ============================================================
-- 5. COUNT EXTREME DISTANCE VALUES
-- ============================================================

SELECT
    SUM(
        CASE
            WHEN approximate_distance_km > 3000
            THEN 1
            ELSE 0
        END
    ) AS rows_over_3000_km,

    SUM(
        CASE
            WHEN approximate_distance_km > 5000
            THEN 1
            ELSE 0
        END
    ) AS rows_over_5000_km,

    CAST(
        SUM(
            CASE
                WHEN approximate_distance_km > 3000
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / COUNT(*)
        AS DECIMAL(10,4)
    ) AS pct_over_3000_km

FROM analytics.order_item_distance;
GO

-- ============================================================
-- 6. INSPECT EXTREME DISTANCE RECORDS
-- ============================================================

SELECT TOP 10
    order_id,
    order_item_id,
    seller_id,
    customer_state,
    seller_state,

    CAST(
        customer_lat
        AS DECIMAL(10,6)
    ) AS customer_lat,

    CAST(
        customer_lng
        AS DECIMAL(10,6)
    ) AS customer_lng,

    CAST(
        seller_lat
        AS DECIMAL(10,6)
    ) AS seller_lat,

    CAST(
        seller_lng
        AS DECIMAL(10,6)
    ) AS seller_lng,

    CAST(
        approximate_distance_km
        AS DECIMAL(18,2)
    ) AS approximate_distance_km

FROM analytics.order_item_distance

ORDER BY
    approximate_distance_km DESC;
GO

-- ============================================================
-- 7. CREATE CLEAN DISTANCE VIEW
--    Exclude geographically implausible coordinates
-- ============================================================

CREATE OR ALTER VIEW analytics.order_item_distance_clean
AS
SELECT
    *

FROM analytics.order_item_distance

WHERE
    customer_lat BETWEEN -35 AND 6
    AND customer_lng BETWEEN -75 AND -28

    AND seller_lat BETWEEN -35 AND 6
    AND seller_lng BETWEEN -75 AND -28;
GO


-- ============================================================
-- 8. VERIFY CLEAN DISTANCE DATA
-- ============================================================

SELECT
    COUNT(*) AS cleaned_geo_item_rows,

    CAST(
        COUNT(*) * 100.0
        / 112096
        AS DECIMAL(10,2)
    ) AS retained_pct,

    CAST(
        AVG(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS average_distance_km,

    CAST(
        MIN(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS minimum_distance_km,

    CAST(
        MAX(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS maximum_distance_km

FROM analytics.order_item_distance_clean;
GO

-- ============================================================
-- 9. DISTANCE VS FREIGHT COST
-- ============================================================

;WITH delivered_items AS
(
    SELECT
        d.*,

        CASE
            WHEN approximate_distance_km < 100
                THEN '0-99 km'

            WHEN approximate_distance_km < 500
                THEN '100-499 km'

            WHEN approximate_distance_km < 1000
                THEN '500-999 km'

            WHEN approximate_distance_km < 2000
                THEN '1000-1999 km'

            ELSE '2000+ km'
        END AS distance_band

    FROM analytics.order_item_distance_clean AS d

    INNER JOIN core.orders AS o
        ON d.order_id = o.order_id

    WHERE
        o.order_status = 'delivered'
)

SELECT
    distance_band,

    COUNT(*) AS item_rows,

    CAST(
        AVG(approximate_distance_km)
        AS DECIMAL(18,2)
    ) AS average_distance_km,

    CAST(
        AVG(freight_value)
        AS DECIMAL(18,2)
    ) AS average_freight_value,

    CAST(
        AVG(price)
        AS DECIMAL(18,2)
    ) AS average_item_price,

    CAST(
        SUM(freight_value)
        / NULLIF(SUM(price), 0)
        * 100
        AS DECIMAL(10,2)
    ) AS freight_to_price_pct

FROM delivered_items

GROUP BY
    distance_band

ORDER BY
    CASE distance_band
        WHEN '0-99 km' THEN 1
        WHEN '100-499 km' THEN 2
        WHEN '500-999 km' THEN 3
        WHEN '1000-1999 km' THEN 4
        WHEN '2000+ km' THEN 5
    END;
GO

-- ============================================================
-- 10. CREATE ORDER-LEVEL DISTANCE SUMMARY
-- ============================================================

CREATE OR ALTER VIEW analytics.order_distance_summary
AS
SELECT
    order_id,

    AVG(approximate_distance_km)
        AS average_order_distance_km,

    MAX(approximate_distance_km)
        AS maximum_order_distance_km

FROM analytics.order_item_distance_clean

GROUP BY
    order_id;
GO


-- ============================================================
-- 11. DISTANCE VS DELIVERY PERFORMANCE
-- ============================================================

;WITH order_delivery AS
(
    SELECT
        d.order_id,
        d.delivery_days,
        d.on_time_flag,

        od.maximum_order_distance_km,

        CASE
            WHEN od.maximum_order_distance_km < 100
                THEN '0-99 km'

            WHEN od.maximum_order_distance_km < 500
                THEN '100-499 km'

            WHEN od.maximum_order_distance_km < 1000
                THEN '500-999 km'

            WHEN od.maximum_order_distance_km < 2000
                THEN '1000-1999 km'

            ELSE '2000+ km'
        END AS distance_band

    FROM analytics.delivery_performance AS d

    INNER JOIN analytics.order_distance_summary AS od
        ON d.order_id = od.order_id
)

SELECT
    distance_band,

    COUNT(*) AS delivered_orders,

    CAST(
        AVG(maximum_order_distance_km)
        AS DECIMAL(18,2)
    ) AS average_max_distance_km,

    CAST(
        AVG(CAST(delivery_days AS DECIMAL(18,2)))
        AS DECIMAL(10,2)
    ) AS average_delivery_days,

    CAST(
        SUM(
            CASE
                WHEN on_time_flag = 0
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / COUNT(*)
        AS DECIMAL(10,2)
    ) AS late_delivery_rate_pct

FROM order_delivery

GROUP BY
    distance_band

ORDER BY
    CASE distance_band
        WHEN '0-99 km' THEN 1
        WHEN '100-499 km' THEN 2
        WHEN '500-999 km' THEN 3
        WHEN '1000-1999 km' THEN 4
        WHEN '2000+ km' THEN 5
    END;
GO

