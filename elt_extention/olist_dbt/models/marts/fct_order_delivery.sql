
{{ config(materialized='table') }}

WITH delivery_attribution AS (

    SELECT DISTINCT
        order_id,
        seller_id
    FROM {{ source('olist_prepared', 'review_entity_attribution') }}
    WHERE delivery_attributable

),

delivery_orders AS (

    SELECT
        o.order_id,
        o.customer_id,
        a.seller_id,
        o.order_purchase_timestamp,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,

        COALESCE(
            o.order_delivered_customer_date
                >= o.order_purchase_timestamp
            AND DATE(o.order_estimated_delivery_date)
                >= DATE(o.order_purchase_timestamp),
            FALSE
        ) AS date_valid,

        c.latitude AS customer_lat,
        c.longitude AS customer_lng,
        s.latitude AS seller_lat,
        s.longitude AS seller_lng

    FROM {{ ref('fct_orders') }} AS o

    INNER JOIN delivery_attribution AS a
        ON o.order_id = a.order_id

    LEFT JOIN {{ ref('stg_customers') }} AS c
        ON o.customer_id = c.customer_id

    LEFT JOIN {{ ref('stg_sellers') }} AS s
        ON a.seller_id = s.seller_id

    WHERE o.completed

)

SELECT
    *,

    CASE WHEN date_valid THEN
        GREATEST(
            DATE_DIFF(
                DATE(order_delivered_customer_date),
                DATE(order_estimated_delivery_date),
                DAY
            ),
            0
        )
    END AS days_late,

    CASE WHEN date_valid THEN
        DATE(order_delivered_customer_date)
            > DATE(order_estimated_delivery_date)
    END AS late_delivery,

    CASE WHEN date_valid THEN
        ST_DISTANCE(
            ST_GEOGPOINT(customer_lng, customer_lat),
            ST_GEOGPOINT(seller_lng, seller_lat)
        ) / 1000
    END AS distance_km

FROM delivery_orders
