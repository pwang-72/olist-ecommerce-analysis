let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Result = Value.NativeQuery(
        Database,
        "
        SELECT product_score
        FROM `gen-lang-client-0697353147.olist_dev.fct_order_experience`
        WHERE product_score IS NOT NULL
            AND product_attributable
            AND product_received_before_review
        "
    ),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"product_score", type number}})
in
    #"Changed Type"
