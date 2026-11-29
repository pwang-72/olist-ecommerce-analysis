let
    Source = GoogleBigQuery.Database([Implementation="2.0", BillingProject="gen-lang-client-0697353147"]),
    Database = Source{[Name="gen-lang-client-0697353147", Kind="Database"]}[Data],
    Result = Value.NativeQuery(
        Database,
        "
        WITH commercial AS (
            SELECT category, SUM(price) AS merchandise_value
            FROM `gen-lang-client-0697353147.olist_dev.fct_order_items`
            WHERE completed
            GROUP BY category
        ),
        experience AS (
            SELECT
                COALESCE(p.product_category_name, 'Uncategorized') AS category,
                COUNT(DISTINCT e.order_id) AS product_review_orders,
                AVG(e.product_score) AS mean_product_score,
                SAFE_DIVIDE(COUNTIF(e.product_score < 3), COUNT(*)) AS low_product_score_share
            FROM `gen-lang-client-0697353147.olist_dev.fct_order_experience` AS e
            LEFT JOIN `gen-lang-client-0697353147.olist_dev.dim_products` AS p ON e.product_id = p.product_id
            WHERE e.product_score IS NOT NULL
                AND e.product_attributable
                AND e.product_received_before_review
            GROUP BY category
        )
        SELECT c.merchandise_value,
            COALESCE(e.product_review_orders, 0) AS product_review_orders,
            e.mean_product_score,
            e.low_product_score_share,
            c.category
        FROM commercial AS c
        LEFT JOIN experience AS e ON c.category = e.category
        "
    ),
    #"Changed Type" = Table.TransformColumnTypes(Result, {{"merchandise_value", type number}, {"product_review_orders", Int64.Type}, {"mean_product_score", type number}, {"low_product_score_share", type number}, {"category", type text}}),
    #"Replaced Value" = Table.ReplaceValue(#"Changed Type","bed_bath_table","Bed, Bath & Table",Replacer.ReplaceText,{"category"}),
    #"Replaced Value1" = Table.ReplaceValue(#"Replaced Value","computers_accessories","Computers & Accessories",Replacer.ReplaceText,{"category"}),
    #"Replaced Value2" = Table.ReplaceValue(#"Replaced Value1","health_beauty","Health & Beauty",Replacer.ReplaceText,{"category"}),
    #"Replaced Value3" = Table.ReplaceValue(#"Replaced Value2","watches_gifts","Watches & Gifts",Replacer.ReplaceText,{"category"}),
    #"Replaced Value4" = Table.ReplaceValue(#"Replaced Value3","sports_leisure","Sports & Leisure",Replacer.ReplaceText,{"category"}),
    #"Replaced Value5" = Table.ReplaceValue(#"Replaced Value4","furniture_decor","Furniture & Decor",Replacer.ReplaceText,{"category"})
in
    #"Replaced Value5"
