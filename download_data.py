"""Download and validate the public Olist dataset from Kaggle.

This script keeps raw source files outside version control while making
the data-acquisition step reproducible.
"""

from pathlib import Path

import kagglehub


DATASET_HANDLE = "olistbr/brazilian-ecommerce"

PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = PROJECT_ROOT / "data" / "raw"

EXPECTED_FILES = {
    "olist_customers_dataset.csv",
    "olist_orders_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_payments_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_products_dataset.csv",
    "olist_sellers_dataset.csv",
    "olist_geolocation_dataset.csv",
    "product_category_name_translation.csv",
}


def validate_source_files(raw_data_dir: Path) -> None:
    """Verify that every CSV required by the SQL project is available."""
    downloaded_files = {
        path.name for path in raw_data_dir.rglob("*.csv") if path.is_file()
    }

    missing_files = EXPECTED_FILES - downloaded_files

    if missing_files:
        print("\nDownload completed, but expected source files are missing:")
        for filename in sorted(missing_files):
            print(f"  - {filename}")
        raise SystemExit(1)

    print(f"\nValidated {len(EXPECTED_FILES)} expected source CSV files.")


def main() -> None:
    """Download the dataset to data/raw and validate the expected files."""
    RAW_DATA_DIR.mkdir(parents=True, exist_ok=True)

    print(f"Dataset: {DATASET_HANDLE}")
    print(f"Destination: {RAW_DATA_DIR}")
    print("Downloading public Olist dataset from Kaggle...")

    downloaded_path = kagglehub.dataset_download(
        DATASET_HANDLE,
        output_dir=str(RAW_DATA_DIR),
    )

    print(f"Download resolved to: {downloaded_path}")

    validate_source_files(RAW_DATA_DIR)

    print("\nData acquisition complete.")
    print("The raw files are ready for profiling and SQL loading.")


if __name__ == "__main__":
    main()
