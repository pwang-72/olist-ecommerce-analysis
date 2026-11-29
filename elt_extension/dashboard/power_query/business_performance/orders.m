let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Schema = Database{[Name="olist_dev", Kind="Schema"]}[Data],
    Fact = Schema{[Name="fct_orders", Kind="Table"]}[Data],
    Filtered = Table.SelectRows(Fact, each [completed] = true),
    Result = Table.SelectColumns(Filtered, {"order_id", "purchase_month", "state_name"}),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"order_id", type text}, {"purchase_month", type date}, {"state_name", type text}})
in
    #"Changed Type"
