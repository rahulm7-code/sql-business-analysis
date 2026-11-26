# Data Directory

Raw source data is intentionally **not committed** to this repository.

## Create the local dataset

From the repository root:

```bash
pip install -r requirements.txt
python scripts/download_data.py
```

The expected structure after download is:

```text
data/
├── README.md
└── raw/
    ├── olist_customers_dataset.csv
    ├── olist_orders_dataset.csv
    ├── olist_order_items_dataset.csv
    ├── olist_order_payments_dataset.csv
    ├── olist_order_reviews_dataset.csv
    ├── olist_products_dataset.csv
    ├── olist_sellers_dataset.csv
    ├── olist_geolocation_dataset.csv
    └── product_category_name_translation.csv
```

`data/raw/` is excluded by `.gitignore`.

This keeps the repository lightweight while making the data-acquisition step reproducible.
