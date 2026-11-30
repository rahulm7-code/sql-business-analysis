from pathlib import Path
import csv


PROJECT_ROOT = Path(__file__).resolve().parents[1]

SOURCE_FILE = (
    PROJECT_ROOT
    / "data"
    / "raw"
    / "olist_order_reviews_dataset.csv"
)

OUTPUT_DIR = PROJECT_ROOT / "data" / "processed"

OUTPUT_FILE = (
    OUTPUT_DIR
    / "olist_order_reviews_clean.csv"
)


def clean_text(value):
    if value is None:
        return value

    return (
        value
        .replace("\r\n", " ")
        .replace("\n", " ")
        .replace("\r", " ")
    )


def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    row_count = 0

    with SOURCE_FILE.open(
        "r",
        encoding="utf-8",
        newline=""
    ) as source:

        reader = csv.DictReader(source)

        with OUTPUT_FILE.open(
            "w",
            encoding="utf-8",
            newline=""
        ) as output:

            writer = csv.DictWriter(
                output,
                fieldnames=reader.fieldnames,
                quoting=csv.QUOTE_MINIMAL
            )

            writer.writeheader()

            for row in reader:
                row["review_comment_title"] = clean_text(
                    row["review_comment_title"]
                )

                row["review_comment_message"] = clean_text(
                    row["review_comment_message"]
                )

                writer.writerow(row)
                row_count += 1

    print(f"Rows processed: {row_count:,}")
    print(f"Output: {OUTPUT_FILE}")

    if row_count != 99_224:
        raise SystemExit(
            f"Unexpected row count: {row_count:,}"
        )

    print("Review preprocessing complete.")


if __name__ == "__main__":
    main()