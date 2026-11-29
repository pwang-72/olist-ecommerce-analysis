# Olist E-Commerce Analysis — BigQuery and dbt ELT Extension

This extension migrates the construction of analytical datasets for the [original Olist analysis](../README.md) from local Python workflows to a cloud-based ELT architecture. Python loads the original and prepared datasets into BigQuery; dbt builds and tests reusable analytical models. The resulting BigQuery models support downstream Python analysis in [Jupyter](notebooks/dbt_model_validation.ipynb) and [two Power BI reports](dashboard/) covering Business Performance and Customer Experience. Both reports use Import mode and can be refreshed directly from BigQuery.

**Technology stack:** Python, Google BigQuery, dbt Core, SQL, Jupyter, pandas, Power BI, Power Query (M), Git.

## Architecture

![Cloud ELT architecture](docs/elt_architecture.svg)

Data is organized into three BigQuery datasets:

- **Raw source data (`olist_raw`):** Preserves the original Olist source tables and fields.
- **Python-prepared source data (`olist_prepared`):** Stores outputs from the original Python preprocessing workflow, including resolved geography, review-to-entity attribution, and constructed review scores.
- **dbt transformation models (`olist_dev`):** Organizes SQL transformations into staging, intermediate, and marts layers, covering data standardization, entity integration, analytical grain management, and reusable business logic.

## dbt model design

![dbt lineage](docs/dbt_lineage.svg)

The lineage diagram is generated from the November 26, 2026 dbt manifest: 11 registered sources, 11 models (7 views and 4 tables), and 25 direct source/model dependency edges. The 43 test nodes are omitted for readability. 

| Model                         | Grain                                 | Model purpose                                                |
| ----------------------------- | ------------------------------------- | ------------------------------------------------------------ |
| **Staging**                   |                                       |                                                              |
| `stg_orders`                  | Order                                 | Provides order status and standardized timestamps covering the purchase, approval, and delivery lifecycle. |
| `stg_order_items`             | Order item                            | Provides standardized item records containing product and seller identifiers, item prices, freight charges, and shipping deadlines. |
| `stg_products`                | Product                               | Provides product identifiers and their original Portuguese category names. |
| `stg_customers`               | Customer record                       | Provides standardized customer locations and representative geographic coordinates for regional and delivery analysis. |
| `stg_sellers`                 | Seller                                | Provides standardized seller locations and representative geographic coordinates for seller and delivery analysis. |
| **Intermediate**              |                                       |                                                              |
| `int_review_dimension_scores` | Order × evaluation dimension          | Resolves multiple evaluations of the same order by retaining the latest non-null score for each of the Product, Seller, and Delivery dimensions. |
| **Marts**                     |                                       |                                                              |
| `dim_products`                | Product                               | Provides English product category names for consistent category-level analysis. |
| `fct_orders`                  | Order                                 | Provides order-level commercial measures, customer geography, completion status, and fulfillment information. |
| `fct_order_items`             | Order item                            | Supports product, category, and seller performance analysis by combining item records with translated categories and order context. |
| `fct_order_delivery`          | Delivery-attributable completed order | Supports delivery performance analysis through date eligibility, delivery lateness, and estimated seller–customer distance. |
| `fct_order_experience`        | Scored order                          | Consolidates Product, Seller, and Delivery scores, together with entity attribution and lifecycle-based eligibility indicators, for customer experience analysis. |

Staging and intermediate models, along with the product dimension, are materialized as views; the four analytical fact models are materialized as tables.

### Analytical Data Model

![Analytical data model](docs/analytical_data_model.svg)

The analytical data model provides a guide to the datasets available for downstream analysis, illustrating what information each model contains, the granularity of its records, and how it can be joined with other models.

The diagram focuses on models that directly support business performance and customer experience analysis, including the four fact models, the product dimension, and the customer and seller geographic lookup views. Models used primarily for upstream transformations are omitted, as their dependencies are already documented in the dbt lineage diagram.

The diagram shows selected fields, logical join keys, and relationship cardinalities. Primary and foreign keys are not explicitly declared in BigQuery, where such constraints are not enforced. Key integrity is assessed through dbt uniqueness, non-null, composite-key, and referential integrity tests.

### Business Rules and Transformation Logic

- **Analytical grain:** Item quantities and merchandise values are aggregated before joining with order-level records to prevent double counting. A separate item-level fact supports product, category, and seller analysis.
- **Commercial activity:** Completed commercial activity is defined using orders recorded as delivered. Merchandise value is calculated from item prices, excluding freight charges.
- **Geography and delivery:** Unresolved geographic records are retained rather than excluded. Delivery metrics account for timestamp validity and coordinate availability. Seller–customer distance is calculated as a straight-line distance rather than an actual transportation distance.
- **Review selection:** The latest non-null evaluation is retained independently for each order and experience dimension. Tied latest evaluations are preserved for uniqueness testing rather than resolved arbitrarily.
- **Experience eligibility:** Product evaluations require unambiguous attribution, completed order status, valid receipt timing, and review submission on or after receipt. Seller and Delivery evaluations require unambiguous attribution but may include noncompleted orders. Delivery review timing is retained separately for analyses that distinguish reviews submitted before and after delivery.

Report-specific aggregations are performed during downstream consumption, keeping the dbt models reusable across analytical notebooks and dashboards.

## Data Quality and Analytical Validation

The dbt models are validated through automated data quality tests and analytical reconciliation against the original Python-based analysis.

### Data Quality Testing

The project includes **43 dbt data tests**: 24 non-null, 8 uniqueness, 6 relationship, and 5 singular tests. In addition to conventional structural integrity checks, custom singular tests validate project-specific requirements:

| Singular test                        | Validation rule                                              |
| ------------------------------------ | ------------------------------------------------------------ |
| `assert_order_item_key_unique`       | The combination of order ID and item number uniquely identifies an item record. |
| `assert_item_price_nonnegative`      | Item prices are non-negative.                                |
| `assert_orders_timestamp_casts`      | Nonblank source order lifecycle timestamps are successfully converted to the target data type. |
| `assert_completed_orders_have_items` | Completed orders have associated item records.               |
| `assert_review_dimension_key_unique` | Each selected order–experience dimension combination contains at most one record. |

### Analytical Reconciliation

The [validation notebook](notebooks/dbt_model_validation.ipynb) compares results from the dbt models against the original Python-based analysis, covering:

- Commercial activity: order counts, item quantities, and merchandise value.
- Delivery performance: eligible order populations, timestamp validity, and distance availability.
- Customer experience: review selection, entity attribution, and evaluation eligibility across the Product, Seller, and Delivery dimensions.

The reconciliation also demonstrates direct retrieval of BigQuery models for downstream analysis in Jupyter and pandas.

Selected reference metrics match the original analysis. Minor numerical differences may arise from the native BigQuery geographic distance calculation compared with the original Python Haversine implementation.

## Reproduction Workflow

The workflow assumes that the original Olist source data and the Python-prepared datasets are available. Data preparation is documented in the [main project README](../README.md).

### 1. Environment and warehouse setup

- Configure a Google Cloud project with billing and the BigQuery and BigQuery Storage APIs enabled.
- Ensure that the authenticated account has the required BigQuery permissions (Data Editor, Job User, and Read Session User).
- Use a consistent dataset location (EU in this implementation).
- Set up the Python and dbt environment using [environment.yml](environment.yml).
- Configure Google Application Default Credentials and set the `GOOGLE_CLOUD_PROJECT` environment variable.
- Use the [example dbt profile](olist_dbt/profiles.example.yml) to configure `~/.dbt/profiles.yml` for OAuth authentication and the `olist_dev` target dataset.

### 2. Extract and Load

Run the Python [ingestion scripts](pipeline/) to populate two BigQuery datasets:

| Target dataset   | Input data                                                   |
| ---------------- | ------------------------------------------------------------ |
| `olist_raw`      | Original Olist relational CSV files, including order, product, customer, seller, and review records. |
| `olist_prepared` | Prepared geographic data, representative coordinates, review-to-entity attribution, translated review records, and dimension-specific evaluation scores. |

### 3. Transform

From the [dbt project directory](olist_dbt/), execute:

```
dbt debug
dbt build
```

The dbt project transforms the source data into staging, intermediate, and mart models within `olist_dev`. The build also executes the configured data quality tests.

### 4. Validate

Run the [validation notebook](notebooks/dbt_model_validation.ipynb) to reconcile the resulting models against the original Python-based analysis and verify their suitability for downstream analytical use.

### 5. Consume

Open the Power BI reports and replace the original Google Cloud project ID in the Power Query connection settings and native SQL queries with the target project ID before refreshing. Both reports use Import mode. The corresponding Power Query definitions are available in the [Power Query directory](dashboard/power_query/).



For further development and maintenance, interactive dbt documentation provides model-level lineage, column metadata, compiled SQL, and test definitions. It can be generated and viewed from the [dbt project directory](olist_dbt/) using:

```
dbt docs generate
dbt docs serve
```
