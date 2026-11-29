let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Result = Value.NativeQuery(
        Database,
        "
        SELECT COUNT(*) AS reviews, CAST(review_score AS INT64) AS review_score
        FROM `gen-lang-client-0697353147.olist_raw.order_reviews`
        GROUP BY review_score
        "
    ),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"reviews", Int64.Type}, {"review_score", Int64.Type}})
in
    #"Changed Type"
