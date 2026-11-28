SELECT
    r.order_id,
    check_result.field_name,
    check_result.raw_value

FROM {{ source('olist_raw', 'orders') }} AS r

JOIN {{ ref('stg_orders') }} AS s
    USING (order_id)

CROSS JOIN UNNEST([
    STRUCT(
        'order_purchase_timestamp' AS field_name,
        r.order_purchase_timestamp AS raw_value,
        s.order_purchase_timestamp AS converted_value
    ),
    STRUCT(
        'order_approved_at',
        r.order_approved_at,
        s.order_approved_at
    ),
    STRUCT(
        'order_delivered_carrier_date',
        r.order_delivered_carrier_date,
        s.order_delivered_carrier_date
    ),
    STRUCT(
        'order_delivered_customer_date',
        r.order_delivered_customer_date,
        s.order_delivered_customer_date
    ),
    STRUCT(
        'order_estimated_delivery_date',
        r.order_estimated_delivery_date,
        s.order_estimated_delivery_date
    )
]) AS check_result

WHERE
    check_result.raw_value IS NOT NULL
    AND TRIM(check_result.raw_value) != ''
    AND check_result.converted_value IS NULL
