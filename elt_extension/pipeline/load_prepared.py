import os
from pathlib import Path
from google.cloud import bigquery
import pandas as pd


PROJECT_ID = os.environ["GOOGLE_CLOUD_PROJECT"]
DATASET_ID = "olist_prepared"

PROJECT_ROOT = Path(__file__).resolve().parents[2]
PROCESSED_DIR = PROJECT_ROOT / "data" / "processed"

client = bigquery.Client(project=PROJECT_ID, location="EU")
dataset = bigquery.Dataset(f"{PROJECT_ID}.{DATASET_ID}")
dataset.location = "EU"
client.create_dataset(dataset, exists_ok=True)

tables = [
    "customers_geo_processed",
    "sellers_geo_processed",
    "geo_lookup",
    "review_entity_attribution",
]

job_config = bigquery.LoadJobConfig(
    source_format=bigquery.SourceFormat.PARQUET,
    write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
)

for table_name in tables:

    file_path = PROCESSED_DIR / f"{table_name}.parquet"
    table_id = f"{PROJECT_ID}.{DATASET_ID}.{table_name}"

    print(f"Uploading {table_name}...", flush=True)

    with file_path.open("rb") as file:
        job = client.load_table_from_file(
            file,
            table_id,
            size=file_path.stat().st_size,
            job_config=job_config,
            location="EU",
        )

    job.result()

    table = client.get_table(table_id)
    print(f"{table_name}: {table.num_rows:,} rows loaded")


csv_tables = {
    "reviews_translated": pd.read_csv(
        PROCESSED_DIR / "reviews_translated.csv",
        usecols=[
            "review_id",
            "order_id",
            "review_comment_message",
            "review_answer_timestamp",
        ],
        parse_dates=["review_answer_timestamp"],
    ),
    "categorized_score": pd.read_csv(
        PROCESSED_DIR / "categorized_score.csv",
        usecols=["review_pt", "category", "score"],
    ),
}

for table_name, df in csv_tables.items():

    table_id = f"{PROJECT_ID}.{DATASET_ID}.{table_name}"

    job_config = bigquery.LoadJobConfig(
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
    )

    job = client.load_table_from_dataframe(
        df,
        table_id,
        job_config=job_config,
        location="EU",
    )

    job.result()

    print(f"{table_name}: {len(df):,} rows loaded")
