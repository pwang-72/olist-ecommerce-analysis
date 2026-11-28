SELECT order_id
FROM {{ ref('fct_orders') }}
WHERE completed
  AND item_data_available IS NOT TRUE