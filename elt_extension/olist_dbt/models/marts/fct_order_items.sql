{{ config(materialized='table') }}

SELECT
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    i.price,
    i.freight_value,
    i.shipping_limit_date,

    COALESCE(
        p.product_category_name,
        'Uncategorized'
    ) AS category,

    o.purchase_month,
    o.completed

FROM {{ ref('stg_order_items') }} AS i

LEFT JOIN {{ ref('dim_products') }} AS p
    ON i.product_id = p.product_id

LEFT JOIN {{ ref('fct_orders') }} AS o
    ON i.order_id = o.order_id
