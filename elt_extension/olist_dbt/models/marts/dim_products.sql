{{ config(materialized='view') }}

SELECT
    p.product_id,
    t.product_category_name_english AS product_category_name

FROM {{ ref('stg_products') }} AS p

LEFT JOIN {{ source(
    'olist_raw',
    'product_category_translation'
) }} AS t
    ON p.product_category_name = t.product_category_name