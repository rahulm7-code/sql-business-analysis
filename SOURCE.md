# Data Source — Olist Brazilian E-Commerce Public Dataset

## Source

- **Provider:** Olist
- **Published via:** Kaggle
- **Dataset:** Brazilian E-Commerce Public Dataset by Olist
- **Dataset handle:** `olistbr/brazilian-ecommerce`
- **Dataset URL:** https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- **License:** CC BY-NC-SA 4.0
- **Coverage:** Approximately 100,000 anonymized commercial orders placed in Brazil between 2016 and 2018

## Why This Dataset

This project uses a real public relational dataset rather than synthetic transactions. The source supports analysis across order lifecycle, customers, products, sellers, payments, freight, delivery performance, geography, and customer reviews.

## Original Files

The project expects these nine CSV files:

- `olist_customers_dataset.csv`
- `olist_orders_dataset.csv`
- `olist_order_items_dataset.csv`
- `olist_order_payments_dataset.csv`
- `olist_order_reviews_dataset.csv`
- `olist_products_dataset.csv`
- `olist_sellers_dataset.csv`
- `olist_geolocation_dataset.csv`
- `product_category_name_translation.csv`

## Acquisition Method

The dataset can be downloaded programmatically using the project's KaggleHub script:

```bash
pip install -r requirements.txt
python scripts/download_data.py
```

The script downloads the dataset into `data/raw/` and validates that all nine expected CSV files are present.

This makes the source-data step reproducible without storing the raw dataset in the Git repository.

## Authentication

KaggleHub can download ordinary public resources without authentication in many environments.

If Kaggle requires authentication, configure credentials locally using an official Kaggle authentication method.

Do not:

- hard-code a token in `download_data.py`
- commit Kaggle credentials
- commit `.env` secrets
- commit a local `.kaggle/` credential directory

## Important Dataset Notes

- An order may contain multiple items.
- Different items in the same order may be fulfilled by different sellers.
- `customer_id` links the customer table to an order.
- `customer_unique_id` is used for customer-level repeat-purchase analysis across orders.
- Orders may contain multiple payment rows.
- Review cardinality will be profiled before review metrics are collapsed to order level.
- The raw geolocation table contains repeated ZIP-code prefixes and must be aggregated before distance analysis.

## Data Handling

Raw CSV files are intentionally excluded from version control.

Row counts, null rates, duplicates, key uniqueness, date ranges, and relationship cardinalities will be calculated directly from the downloaded source files during profiling rather than copied from third-party analyses.

## Reproducibility

1. Clone the repository.
2. Create a Python environment.
3. Install `requirements.txt`.
4. Run `python scripts/download_data.py`.
5. Confirm the expected source files are present under `data/raw/`.
6. Run the SQL setup and profiling scripts in repository order.

No proprietary employer, customer, or client data is used in this project.
