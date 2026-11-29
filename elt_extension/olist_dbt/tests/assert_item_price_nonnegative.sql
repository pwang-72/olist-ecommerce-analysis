SELECT
    order_id,
    order_item_id,
    price
FROM {{ ref('stg_order_items') }}
WHERE price < 0