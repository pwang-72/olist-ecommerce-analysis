import csv
import os
from pathlib import Path
from google.cloud import bigquery

PROJECT_ID = os.environ["GOOGLE_CLOUD_PROJECT"]
DATASET_ID = "olist_raw"
LOCATION = "EU"

PROJECT_ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = PROJECT_ROOT / "data" / "raw"

SOURCE_FILES = {
    "olist_customers_dataset.csv": "customers",
    "olist_geolocation_dataset.csv": "geolocation",
    "olist_order_items_dataset.csv": "order_items",
    "olist_order_payments_dataset.csv": "order_payments",
    "olist_order_reviews_dataset.csv": "order_reviews",
    "olist_orders_dataset.csv": "orders",
    "olist_products_dataset.csv": "products",
    "olist_sellers_dataset.csv": "sellers",
    "product_category_name_translation.csv": "product_category_translation",
}

client = bigquery.Client(project=PROJECT_ID)
dataset = bigquery.Dataset(f"{PROJECT_ID}.{DATASET_ID}")
dataset.location = LOCATION
client.create_dataset(dataset, exists_ok=True)

for filename, table_name in SOURCE_FILES.items():
    csv_path = DATA_DIR / filename
    table_id = f"{PROJECT_ID}.{DATASET_ID}.{table_name}"

    with csv_path.open("r", encoding="utf-8-sig", newline="") as f:
        reader = csv.reader(f)
        columns = next(reader)
        source_rows = sum(1 for _ in reader)

    schema = [
        bigquery.SchemaField(column, "STRING")
        for column in columns
    ]

    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        schema=schema,
        skip_leading_rows=1,
        allow_quoted_newlines=True,
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
        max_bad_records=0,
    )

    with csv_path.open("rb") as f:
        job = client.load_table_from_file(
            f,
            table_id,
            job_config=job_config,
            location=LOCATION,
        )

    job.result()

    table = client.get_table(table_id)

    assert table.num_rows == source_rows, (
        f"{table_name}: row count mismatch"
    )

    print(
        f"{table_name}: {table.num_rows:,} rows, "
        f"{len(table.schema)} columns — verified"
    )

print("\nAll nine raw tables loaded successfully.")
