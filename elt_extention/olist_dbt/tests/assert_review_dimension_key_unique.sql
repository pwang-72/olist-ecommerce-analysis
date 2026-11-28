SELECT
    order_id,
    dimension,
    COUNT(*) AS n_records

FROM {{ ref('int_review_dimension_scores') }}

GROUP BY order_id, dimension

HAVING COUNT(*) > 1