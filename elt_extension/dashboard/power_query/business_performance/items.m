let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Schema = Database{[Name="olist_dev", Kind="Schema"]}[Data],
    Fact = Schema{[Name="fct_order_items", Kind="Table"]}[Data],
    Filtered = Table.SelectRows(Fact, each [completed] = true),
    Result = Table.SelectColumns(Filtered, {"order_id", "product_id", "category", "price"}),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"order_id", type text}, {"product_id", type text}, {"category", type text}, {"price", type number}}),
    #"Replaced Value" = Table.ReplaceValue(#"Changed Type","bed_bath_table","Bed, Bath & Table",Replacer.ReplaceText,{"category"}),
    #"Replaced Value1" = Table.ReplaceValue(#"Replaced Value","computers_accessories","Computers & Accessories",Replacer.ReplaceText,{"category"}),
    #"Replaced Value2" = Table.ReplaceValue(#"Replaced Value1","health_beauty","Health & Beauty",Replacer.ReplaceText,{"category"}),
    #"Replaced Value3" = Table.ReplaceValue(#"Replaced Value2","watches_gifts","Watches & Gifts",Replacer.ReplaceText,{"category"}),
    #"Replaced Value4" = Table.ReplaceValue(#"Replaced Value3","sports_leisure","Sports & Leisure",Replacer.ReplaceText,{"category"}),
    #"Replaced Value5" = Table.ReplaceValue(#"Replaced Value4","furniture_decor","Furniture & Decor",Replacer.ReplaceText,{"category"})
in
    #"Replaced Value5"
