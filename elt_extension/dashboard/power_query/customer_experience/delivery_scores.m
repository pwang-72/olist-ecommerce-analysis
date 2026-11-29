let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Result = Value.NativeQuery(
        Database,
        "
        SELECT delivery_score
        FROM `gen-lang-client-0697353147.olist_dev.fct_order_experience`
        WHERE delivery_score IS NOT NULL
            AND delivery_attributable
        "
    ),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"delivery_score", type number}})
in
    #"Changed Type"
