
SELECT
    s.seller_id,
    s.zip_code_prefix,
    s.state_name,
    s.municipality_full_code,
    s.municipality_name,
    s.geo_status,
    g.representative_lat AS latitude,
    g.representative_lng AS longitude

FROM {{ source('olist_prepared', 'sellers_geo_processed') }} AS s

LEFT JOIN {{ source('olist_prepared', 'geo_lookup') }} AS g
    ON s.zip_code_prefix = g.zip_code_prefix
    AND s.state_name = g.state_name
    AND s.municipality_full_code = g.municipality_full_code
    AND s.geo_status = 'resolved'
    AND g.representative_lat BETWEEN -36 AND 7
    AND g.representative_lng BETWEEN -76 AND -30
