from pathlib import Path

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW = PROJECT_ROOT / "data" / "raw"


def load(filename):
    return pd.read_csv(RAW / filename, low_memory=False)


def orphan_count(child, child_col, parent, parent_col):
    return (~child[child_col].isin(parent[parent_col])).sum()


def main():
    customers = load("olist_customers_dataset.csv")
    orders = load("olist_orders_dataset.csv")
    items = load("olist_order_items_dataset.csv")
    payments = load("olist_order_payments_dataset.csv")
    reviews = load("olist_order_reviews_dataset.csv")
    products = load("olist_products_dataset.csv")
    sellers = load("olist_sellers_dataset.csv")
    translations = load("product_category_name_translation.csv")
    geo = load("olist_geolocation_dataset.csv")

    print("=" * 80)
    print("KEY UNIQUENESS")
    print("=" * 80)

    print(
        "customers.customer_id unique:",
        customers["customer_id"].is_unique
    )
    print(
        "orders.order_id unique:",
        orders["order_id"].is_unique
    )
    print(
        "products.product_id unique:",
        products["product_id"].is_unique
    )
    print(
        "sellers.seller_id unique:",
        sellers["seller_id"].is_unique
    )
    print(
        "translations.product_category_name unique:",
        translations["product_category_name"].is_unique
    )

    print(
        "order_items composite key duplicates:",
        items.duplicated(["order_id", "order_item_id"]).sum()
    )

    print(
        "payments composite key duplicates:",
        payments.duplicated(
            ["order_id", "payment_sequential"]
        ).sum()
    )

    print(
        "review_id duplicates:",
        reviews["review_id"].duplicated().sum()
    )

    print("\n" + "=" * 80)
    print("CUSTOMER IDENTITY")
    print("=" * 80)

    print(
        "customer_id count:",
        customers["customer_id"].nunique()
    )

    print(
        "customer_unique_id count:",
        customers["customer_unique_id"].nunique()
    )

    orders_per_customer = (
        customers.groupby("customer_unique_id")["customer_id"]
        .nunique()
    )

    print(
        "customers with more than one customer_id:",
        (orders_per_customer > 1).sum()
    )

    print(
        "maximum customer_ids for one unique customer:",
        orders_per_customer.max()
    )

    print("\n" + "=" * 80)
    print("FOREIGN KEY COVERAGE")
    print("=" * 80)

    print(
        "orders.customer_id missing from customers:",
        orphan_count(
            orders,
            "customer_id",
            customers,
            "customer_id"
        )
    )

    print(
        "items.order_id missing from orders:",
        orphan_count(
            items,
            "order_id",
            orders,
            "order_id"
        )
    )

    print(
        "items.product_id missing from products:",
        orphan_count(
            items,
            "product_id",
            products,
            "product_id"
        )
    )

    print(
        "items.seller_id missing from sellers:",
        orphan_count(
            items,
            "seller_id",
            sellers,
            "seller_id"
        )
    )

    print(
        "payments.order_id missing from orders:",
        orphan_count(
            payments,
            "order_id",
            orders,
            "order_id"
        )
    )

    print(
        "reviews.order_id missing from orders:",
        orphan_count(
            reviews,
            "order_id",
            orders,
            "order_id"
        )
    )

    product_categories = products[
        "product_category_name"
    ].dropna()

    print(
        "product categories missing translation:",
        (~product_categories.isin(
            translations["product_category_name"]
        )).sum()
    )

    print("\n" + "=" * 80)
    print("RELATIONSHIP CARDINALITY")
    print("=" * 80)

    item_counts = items.groupby("order_id").size()
    payment_counts = payments.groupby("order_id").size()
    review_counts = reviews.groupby("order_id").size()
    seller_counts = items.groupby("order_id")["seller_id"].nunique()

    print("orders with multiple items:", (item_counts > 1).sum())
    print("max items in one order:", item_counts.max())

    print(
        "orders with multiple payment rows:",
        (payment_counts > 1).sum()
    )
    print(
        "max payment rows in one order:",
        payment_counts.max()
    )

    print(
        "orders with multiple review rows:",
        (review_counts > 1).sum()
    )
    print(
        "max review rows in one order:",
        review_counts.max()
    )

    print(
        "orders fulfilled by multiple sellers:",
        (seller_counts > 1).sum()
    )
    print(
        "max sellers in one order:",
        seller_counts.max()
    )

    print("\n" + "=" * 80)
    print("ORDER STATUS DISTRIBUTION")
    print("=" * 80)

    print(
        orders["order_status"]
        .value_counts(dropna=False)
        .to_string()
    )

    print("\n" + "=" * 80)
    print("ORDER DATE RANGE")
    print("=" * 80)

    purchase_dates = pd.to_datetime(
        orders["order_purchase_timestamp"],
        errors="coerce"
    )

    print("Earliest purchase:", purchase_dates.min())
    print("Latest purchase:", purchase_dates.max())

    print("\n" + "=" * 80)
    print("GEOLOCATION")
    print("=" * 80)

    print(
        "geolocation rows:",
        f"{len(geo):,}"
    )

    print(
        "full duplicate rows:",
        f"{geo.duplicated().sum():,}"
    )

    print(
        "distinct ZIP prefixes:",
        f"{geo['geolocation_zip_code_prefix'].nunique():,}"
    )

    print("\n" + "=" * 80)
    print("Relationship profiling complete.")
    print("=" * 80)


if __name__ == "__main__":
    main()