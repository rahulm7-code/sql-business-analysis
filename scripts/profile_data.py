from pathlib import Path

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = PROJECT_ROOT / "data" / "raw"

FILES = [
    "olist_customers_dataset.csv",
    "olist_orders_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_payments_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_products_dataset.csv",
    "olist_sellers_dataset.csv",
    "olist_geolocation_dataset.csv",
    "product_category_name_translation.csv",
]


def profile_file(file_path: Path) -> None:
    """Print basic structural and data-quality information for one CSV."""
    print("\n" + "=" * 80)
    print(f"FILE: {file_path.name}")
    print("=" * 80)

    df = pd.read_csv(file_path, low_memory=False)

    print(f"Rows: {len(df):,}")
    print(f"Columns: {len(df.columns)}")
    print(f"Duplicate rows: {df.duplicated().sum():,}")

    print("\nColumns:")
    for column in df.columns:
        null_count = df[column].isna().sum()
        null_pct = (null_count / len(df) * 100) if len(df) else 0

        print(
            f"  {column:<40} "
            f"dtype={str(df[column].dtype):<12} "
            f"nulls={null_count:>8,} "
            f"({null_pct:6.2f}%)"
        )


def main() -> None:
    print("Olist Source Data Profile")
    print(f"Source directory: {RAW_DATA_DIR}")

    missing_files = [
        filename
        for filename in FILES
        if not (RAW_DATA_DIR / filename).exists()
    ]

    if missing_files:
        print("\nMissing required files:")
        for filename in missing_files:
            print(f"  - {filename}")
        raise SystemExit(1)

    for filename in FILES:
        profile_file(RAW_DATA_DIR / filename)

    print("\n" + "=" * 80)
    print("Profiling complete.")
    print("=" * 80)


if __name__ == "__main__":
    main()