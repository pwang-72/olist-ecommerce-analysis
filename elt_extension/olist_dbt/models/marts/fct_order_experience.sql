
{{ config(materialized='table') }}

WITH selected_scores AS (

    SELECT
        order_id,

        MAX(IF(dimension = 'product', score, NULL))
            AS product_score,

        MAX(IF(dimension = 'seller', score, NULL))
            AS seller_score,

        MAX(IF(dimension = 'delivery', score, NULL))
            AS delivery_score,

        MAX(IF(dimension = 'product', source_review_id, NULL))
            AS product_review_id,

        MAX(IF(dimension = 'seller', source_review_id, NULL))
            AS seller_review_id,

        MAX(IF(dimension = 'delivery', source_review_id, NULL))
            AS delivery_review_id,

        MAX(IF(dimension = 'product', review_answer_timestamp, NULL))
            AS product_review_submitted_at,

        MAX(IF(dimension = 'delivery', review_answer_timestamp, NULL))
            AS delivery_review_submitted_at

    FROM {{ ref('int_review_dimension_scores') }}

    GROUP BY order_id

),

order_attribution AS (

    SELECT DISTINCT
        order_id,
        product_id,
        seller_id,
        product_attributable,
        seller_attributable,
        delivery_attributable

    FROM {{ source('olist_prepared', 'review_entity_attribution') }}

)

SELECT
    s.order_id,

    a.product_id,
    a.seller_id,

    s.product_score,
    s.seller_score,
    s.delivery_score,

    s.product_review_id,
    s.seller_review_id,
    s.delivery_review_id,

    a.product_attributable,
    a.seller_attributable,
    a.delivery_attributable,

    o.order_status,

    COALESCE(
        o.completed
        AND o.order_delivered_customer_date
            >= o.order_purchase_timestamp
        AND s.product_review_submitted_at
            >= o.order_delivered_customer_date,
        FALSE
    ) AS product_received_before_review,

    CASE
        WHEN o.order_delivered_customer_date
                >= o.order_purchase_timestamp
            AND s.delivery_review_submitted_at IS NOT NULL
        THEN s.delivery_review_submitted_at
            < o.order_delivered_customer_date
    END AS delivery_review_before_delivery

FROM selected_scores AS s

LEFT JOIN order_attribution AS a
    ON s.order_id = a.order_id

LEFT JOIN {{ ref('fct_orders') }} AS o
    ON s.order_id = o.order_id
