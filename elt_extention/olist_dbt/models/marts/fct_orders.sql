{{ config(materialized='table') }}

WITH order_item_totals AS (

    SELECT
        order_id,
        COUNT(*) AS ordered_units,
        SUM(price) AS ordered_merchandise_value,
        COUNT(DISTINCT seller_id) AS n_unique_sellers

    FROM {{ ref('stg_order_items') }}

    GROUP BY order_id

)

SELECT
    o.order_id,
    o.customer_id,
    c.state_name,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    DATE_TRUNC(
        DATE(o.order_purchase_timestamp),
        MONTH
    ) AS purchase_month,

    i.ordered_units,
    i.ordered_merchandise_value,
    i.n_unique_sellers,

    i.order_id IS NOT NULL AS item_data_available,
    o.order_status = 'delivered' AS completed,

    DATE_DIFF(
        DATE(o.order_delivered_customer_date),
        DATE(o.order_purchase_timestamp),
        DAY
    ) AS delivery_days,

    DATE_DIFF(
        DATE(o.order_delivered_customer_date),
        DATE(o.order_estimated_delivery_date),
        DAY
    ) AS days_after_estimate,

    DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
        AS is_late

FROM {{ ref('stg_orders') }} AS o

LEFT JOIN {{ ref('stg_customers') }} AS c
    ON o.customer_id = c.customer_id

LEFT JOIN order_item_totals AS i
    ON o.order_id = i.order_id
