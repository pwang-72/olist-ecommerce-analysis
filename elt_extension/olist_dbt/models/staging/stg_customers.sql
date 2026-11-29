SELECT
    c.customer_id,
    c.customer_unique_id,
    c.zip_code_prefix,
    c.state_name,
    c.municipality_full_code,
    c.municipality_name,
    c.geo_status,
    g.representative_lat AS latitude,
    g.representative_lng AS longitude

FROM {{ source('olist_prepared', 'customers_geo_processed') }} AS c

LEFT JOIN {{ source('olist_prepared', 'geo_lookup') }} AS g
    ON c.zip_code_prefix = g.zip_code_prefix
    AND c.state_name = g.state_name
    AND c.municipality_full_code = g.municipality_full_code
    AND c.geo_status = 'resolved'
    AND g.representative_lat BETWEEN -36 AND 7
    AND g.representative_lng BETWEEN -76 AND -30
