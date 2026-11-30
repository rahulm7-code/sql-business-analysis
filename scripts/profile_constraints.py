from pathlib import Path

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW = PROJECT_ROOT / "data" / "raw"


def load(filename):
    return pd.read_csv(RAW / filename, low_memory=False)


def main():
    customers = load("olist_customers_dataset.csv")
    orders = load("olist_orders_dataset.csv")
    items = load("olist_order_items_dataset.csv")
    payments = load("olist_order_payments_dataset.csv")
    reviews = load("olist_order_reviews_dataset.csv")
    products = load("olist_products_dataset.csv")
    translations = load("product_category_name_translation.csv")
    geo = load("olist_geolocation_dataset.csv")

    print("=" * 80)
    print("REVIEW KEY VALIDATION")
    print("=" * 80)

    print(
        "duplicate review_id values:",
        reviews["review_id"].duplicated().sum()
    )

    print(
        "duplicate (review_id, order_id) combinations:",
        reviews.duplicated(["review_id", "order_id"]).sum()
    )

    print(
        "review score min:",
        reviews["review_score"].min()
    )

    print(
        "review score max:",
        reviews["review_score"].max()
    )

    print("\n" + "=" * 80)
    print("ORDER TIMESTAMP VALIDATION")
    print("=" * 80)

    date_columns = [
        "order_purchase_timestamp",
        "order_approved_at",
        "order_delivered_carrier_date",
        "order_delivered_customer_date",
        "order_estimated_delivery_date",
    ]

    for column in date_columns:
        orders[column] = pd.to_datetime(
            orders[column],
            errors="coerce"
        )

        print(
            f"{column} invalid/null after parsing:",
            orders[column].isna().sum()
        )

    print(
        "approved before purchase:",
        (
            orders["order_approved_at"]
            < orders["order_purchase_timestamp"]
        ).sum()
    )

    print(
        "carrier handoff before purchase:",
        (
            orders["order_delivered_carrier_date"]
            < orders["order_purchase_timestamp"]
        ).sum()
    )

    print(
        "customer delivery before carrier handoff:",
        (
            orders["order_delivered_customer_date"]
            < orders["order_delivered_carrier_date"]
        ).sum()
    )

    print(
        "estimated delivery before purchase:",
        (
            orders["order_estimated_delivery_date"]
            < orders["order_purchase_timestamp"]
        ).sum()
    )

    print("\n" + "=" * 80)
    print("MISSING DELIVERY DATES BY ORDER STATUS")
    print("=" * 80)

    status_profile = (
        orders.groupby("order_status")
        .agg(
            orders=("order_id", "count"),
            missing_approval=("order_approved_at", lambda x: x.isna().sum()),
            missing_carrier=("order_delivered_carrier_date", lambda x: x.isna().sum()),
            missing_delivery=("order_delivered_customer_date", lambda x: x.isna().sum()),
        )
        .sort_values("orders", ascending=False)
    )

    print(status_profile.to_string())

    print("\n" + "=" * 80)
    print("ITEM VALUE CHECKS")
    print("=" * 80)

    print("price <= 0:", (items["price"] <= 0).sum())
    print("freight_value < 0:", (items["freight_value"] < 0).sum())

    print("minimum price:", items["price"].min())
    print("maximum price:", items["price"].max())

    print("minimum freight:", items["freight_value"].min())
    print("maximum freight:", items["freight_value"].max())

    print("\n" + "=" * 80)
    print("PAYMENT PROFILE")
    print("=" * 80)

    print(
        payments["payment_type"]
        .value_counts(dropna=False)
        .to_string()
    )

    print(
        "\ninstallments min:",
        payments["payment_installments"].min()
    )

    print(
        "installments max:",
        payments["payment_installments"].max()
    )

    print(
        "zero installments:",
        (payments["payment_installments"] == 0).sum()
    )

    print(
        "payment value <= 0:",
        (payments["payment_value"] <= 0).sum()
    )

    print("\n" + "=" * 80)
    print("PRODUCT CATEGORY TRANSLATION")
    print("=" * 80)

    source_categories = set(
        products["product_category_name"]
        .dropna()
        .unique()
    )

    translated_categories = set(
        translations["product_category_name"]
        .dropna()
        .unique()
    )

    missing_categories = sorted(
        source_categories - translated_categories
    )

    print(
        "distinct source categories:",
        len(source_categories)
    )

    print(
        "distinct translated categories:",
        len(translated_categories)
    )

    print(
        "distinct source categories without translation:",
        len(missing_categories)
    )

    for category in missing_categories:
        count = (
            products["product_category_name"] == category
        ).sum()

        print(f"  {category}: {count} products")

    print("\n" + "=" * 80)
    print("GEOLOCATION ZIP BEHAVIOR")
    print("=" * 80)

    geo_dedup = geo.drop_duplicates()

    coordinates_per_zip = (
        geo_dedup.groupby("geolocation_zip_code_prefix")
        .size()
    )

    print(
        "rows after exact duplicate removal:",
        f"{len(geo_dedup):,}"
    )

    print(
        "ZIP prefixes with multiple coordinate rows:",
        f"{(coordinates_per_zip > 1).sum():,}"
    )

    print(
        "maximum rows for one ZIP prefix after dedupe:",
        coordinates_per_zip.max()
    )

    print("\n" + "=" * 80)
    print("Constraint profiling complete.")
    print("=" * 80)


if __name__ == "__main__":
    main()