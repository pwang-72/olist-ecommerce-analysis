
{{ config(materialized='view') }}

WITH dimension_candidates AS (

    SELECT
        r.order_id,
        r.review_id AS source_review_id,
        CAST(r.review_answer_timestamp AS DATETIME)
            AS review_answer_timestamp,
        s.category AS dimension,
        s.score

    FROM {{ source('olist_prepared', 'review_entity_attribution') }} AS a

    INNER JOIN {{ source('olist_prepared', 'reviews_translated') }} AS r
        ON a.review_id = r.review_id
        AND a.order_id = r.order_id

    INNER JOIN {{ source('olist_prepared', 'categorized_score') }} AS s
        ON r.review_comment_message = s.review_pt

    WHERE s.category IN ('product', 'seller', 'delivery')
        AND s.score IS NOT NULL

)

SELECT
    order_id,
    dimension,
    source_review_id,
    review_answer_timestamp,
    score

FROM dimension_candidates

QUALIFY RANK() OVER (
    PARTITION BY order_id, dimension
    ORDER BY review_answer_timestamp DESC
) = 1
