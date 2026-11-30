# SQL Business Analysis — Olist E-Commerce

End-to-end SQL Server / T-SQL business analysis of the public Olist Brazilian E-Commerce dataset, covering commercial performance, customer retention, fulfillment, payments, reviews, seller concentration, and geographic delivery patterns.

## Project Status

**Complete — data acquisition, profiling, SQL Server modeling, data-quality validation, KPI analysis, and business findings are implemented.**

The project uses public data only. Raw and generated datasets are intentionally excluded from GitHub and can be reproduced locally using the included Python scripts.

## Objective

This project demonstrates an end-to-end business analysis workflow using a real relational commerce dataset.

The analysis focuses on:

- revenue and order performance
- product-category performance
- seller concentration
- repeat-customer behavior
- fulfillment and delivery reliability
- payment behavior
- customer reviews / Voice of Customer
- seller-to-customer geographic distance
- freight cost and logistics performance
- data-quality validation
- defensible business recommendations

## Dataset

The project uses the **Brazilian E-Commerce Public Dataset by Olist**, published on Kaggle.

The source contains approximately 100,000 anonymized commercial orders from Brazil between 2016 and 2018 across nine relational CSV files covering:

- customers
- orders
- order items
- payments
- reviews
- products
- sellers
- geolocation
- product-category translation

See [`SOURCE.md`](SOURCE.md) for source and reproducibility details.

## Headline Results

| KPI | Result |
|---|---:|
| Delivered orders | 96,478 |
| Delivered merchandise value | 13,221,498.11 |
| Freight value | 2,198,275.64 |
| Average order value | 137.04 |
| Average items per delivered order | 1.14 |
| Freight-to-merchandise ratio | 16.63% |
| Customers with delivered orders | 93,358 |
| Repeat customers | 2,801 |
| Repeat customer rate | 3.00% |
| 90-day repeat purchase rate | 2.28% |
| Average days to second purchase | 81.20 |
| Median days to second purchase | 29 |
| On-time delivery rate | 93.23% |
| Average delivery time | 12.50 days |
| Average review score | 4.16 |
| Low-review rate (1–2 stars) | 12.81% |

Monetary values are reported in the units provided by the source dataset.

## Key Business Findings

### 1. Delivery delays are strongly associated with poorer customer experience

This was the centerpiece business question:

> **Are delivery delays associated with poorer customer experience?**

Delivered orders were segmented into:

- Early
- On Time
- 1–3 Days Late
- 4–7 Days Late
- 8+ Days Late

The relationship was substantial:

| Delivery Segment | Avg. Review | 1-Star Rate | 1–2 Star Rate |
|---|---:|---:|---:|
| Early | 4.29 | 6.59% | 9.22% |
| On Time | 4.03 | 8.52% | 12.42% |
| 1–3 Days Late | 3.29 | 25.11% | 32.13% |
| 4–7 Days Late | 2.10 | 58.58% | 67.68% |
| 8+ Days Late | 1.70 | 69.83% | 79.29% |

The full review distribution shifts as lateness increases. Early deliveries received **62.44% 5-star reviews**, while orders delivered 8+ days late received only **7.01% 5-star reviews**.

The project describes this as an **association**, not proof of causation.

### 2. Seller shipping-limit breaches are associated with customer delivery lateness

At order level:

| Shipping Status | Orders | Late Delivery Rate | Avg. Delivery Days |
|---|---:|---:|---:|
| Shipping Limit Breached | 8,723 | 20.80% | 19.51 |
| Within Shipping Limit | 87,746 | 5.38% | 11.80 |

Orders with at least one seller shipping-limit breach had a late-delivery rate nearly four times that of orders handled within the shipping limit.

Carrier performance, geography, and other fulfillment factors may also influence final delivery outcomes.

### 3. Marketplace revenue is concentrated among a relatively small seller group

Seller revenue concentration was substantial:

| Seller Cohort | Share of Delivered Merchandise Revenue |
|---|---:|
| Top 1% | 25.92% |
| Top 5% | 53.06% |
| Top 10% | 67.11% |
| Top 20% | 82.29% |

The top 5% of sellers generated more than half of delivered merchandise revenue.

This suggests that seller retention and operational performance among high-value sellers can have an outsized relationship with marketplace results.

### 4. Revenue changes were driven more by order volume than AOV during key periods

For the 2017 holiday period:

| Month | Order Growth | AOV Growth | Revenue Growth | Primary Driver |
|---|---:|---:|---:|---|
| Nov 2017 | +62.77% | -6.39% | +52.37% | Order Volume |
| Dec 2017 | -24.37% | -2.82% | -26.50% | Order Volume |
| Jan 2018 | +28.22% | -0.68% | +27.36% | Order Volume |

Revenue movement was much more closely aligned with changes in delivered order volume than changes in average order value.

### 5. High-revenue categories vary significantly in freight efficiency

Among categories with meaningful order volume:

- **Health & Beauty** ranked #1 in delivered merchandise revenue.
- **Watches & Gifts** ranked #2 in revenue and #2 in freight efficiency.
- **Furniture Decor** ranked #6 in revenue but only #24 in freight efficiency.
- **Housewares** ranked #7 in revenue but #23 in freight efficiency.

High commercial performance does not automatically imply low logistics burden.

### 6. Customer repeat behavior is limited

Among customers with at least one delivered order:

- 93,358 customers had a delivered purchase.
- 2,801 made at least two delivered purchases.
- Overall repeat customer rate was **3.00%**.
- Among customers with a complete 90-day observation window, the 90-day repeat rate was **2.28%**.
- Median time to second purchase was **29 days**, versus an average of **81.20 days**, indicating a right-skewed repeat-purchase distribution.

### 7. Credit cards dominate payment value

Payment-method analysis found:

- Credit card: **78.34%** of recorded payment value
- Boleto: **17.92%**
- Voucher: **2.37%**
- Debit card: **1.36%**

Credit-card orders also showed a clear relationship between order value and installment count:

| Installment Band | Avg. Credit-Card Payment Value |
|---|---:|
| 1 | 96.17 |
| 2–3 | 134.67 |
| 4–6 | 181.79 |
| 7–12 | 334.82 |
| 13+ | 410.31 |

Only **2.26%** of orders used multiple payment methods, and **99.96%** of those combined credit card + voucher.

### 8. Greater geographic distance is associated with higher logistics cost and slower delivery

After matching customer and seller ZIP prefixes, **99.51%** of order-item rows had usable coordinates.

A small number of geographically implausible source coordinates were identified and excluded using a conservative Brazil coordinate boundary. Only five rows were removed from the matched dataset.

Freight results:

| Approx. Distance | Avg. Freight | Freight-to-Price |
|---|---:|---:|
| 0–99 km | 11.75 | 11.80% |
| 100–499 km | 18.35 | 15.72% |
| 500–999 km | 21.08 | 17.69% |
| 1,000–1,999 km | 29.30 | 19.36% |
| 2,000+ km | 35.88 | 22.69% |

Delivery results:

| Approx. Distance | Avg. Delivery Days | Late Delivery Rate |
|---|---:|---:|
| 0–99 km | 6.45 | 4.50% |
| 100–499 km | 11.45 | 6.10% |
| 500–999 km | 14.24 | 7.11% |
| 1,000–1,999 km | 17.87 | 9.43% |
| 2,000+ km | 21.12 | 12.09% |

Greater seller-to-customer distance was associated with higher freight cost, longer delivery time, and higher late-delivery rates.

## Customer Experience by Product Category

Among categories with at least 500 reviewed orders, **office_furniture** had the weakest average review score:

- Average review score: **3.62**
- Low-review rate: **22.64%**
- 1-star rate: **17.89%**

Delivery does not fully explain the category's performance. Even when delivered on time, office furniture averaged only **3.76 stars**, compared with **2.35 stars** when delivered late.

Across many categories, however, late orders received substantially lower review scores than on-time orders.

For example:

- Musical Instruments: **4.43 on time vs 1.91 late**
- Toys: **4.38 vs 2.13**
- Sports & Leisure: **4.37 vs 2.17**
- Baby: **4.28 vs 2.09**

## Data Quality Findings

The project explicitly profiles and preserves source anomalies instead of silently removing them.

Examples include:

- 166 carrier-handoff timestamps before purchase timestamps
- 23 customer-delivery timestamps before carrier handoff
- 8 delivered orders missing customer-delivery timestamps
- 2 payment rows with zero installments
- 9 payment rows with non-positive payment values
- 3 `not_defined` payment types
- 2 untranslated product categories
- 789 review IDs reused across multiple orders
- 814 additional review rows beyond the first occurrence of reused review IDs
- raw geolocation data containing substantial duplicate ZIP-coordinate rows

These checks are implemented in [`sql/04_data_quality.sql`](sql/04_data_quality.sql).

## Important Modeling Decisions

### Analytical grain

The source contains several one-to-many relationships:

- orders → items
- orders → payments
- orders → reviews

These tables are **not joined together directly at raw grain**.

They are first aggregated to the analytical grain required by each KPI to prevent inflated revenue, freight, payment, or review metrics.

### Customer identity

`customer_id` identifies the customer record associated with an individual order.

`customer_unique_id` is used for repeat-customer analysis because the same real customer may appear under multiple `customer_id` values.

### Reviews

Some orders contain multiple review records.

For order-level customer-experience analysis, the project selects the latest available review for each order to preserve a one-row-per-order grain.

### Geolocation

The raw geolocation dataset contains multiple coordinate records for many ZIP prefixes.

The project:

1. removes exact duplicates,
2. calculates representative coordinates per ZIP prefix,
3. preserves source-row counts,
4. validates coordinate plausibility before geographic analysis.

Distance is calculated as straight-line distance between representative ZIP-prefix coordinates and should not be interpreted as exact driving or carrier-route distance.

## Reproducible Data Acquisition

Raw source files are **not committed to GitHub**.

The project uses KaggleHub to download and validate the nine expected source CSVs.

### Prerequisites

- Python 3.11+
- pip
- SQL Server
- SQL Server Management Studio (SSMS)

### Python setup

```bash
python -m venv .venv
```

Activate the environment for your operating system, then install dependencies:

```bash
pip install -r requirements.txt
```

Download the dataset:

```bash
python scripts/download_data.py
```

The raw files are written to:

```text
data/raw/
```

Profile the source data:

```bash
python scripts/profile_data.py
python scripts/profile_relationships.py
python scripts/profile_constraints.py
```

Prepare the reviews CSV for SQL Server loading:

```bash
python scripts/prepare_reviews.py
```

This generates:

```text
data/processed/olist_order_reviews_clean.csv
```

The processed file is also excluded from GitHub because it can be regenerated locally.

## SQL Server Workflow

Run the SQL modules in order.

### 1. Create database and tables

```text
sql/01_create_tables.sql
```

Creates:

- `stg`
- `core`
- `analytics`

schemas and the required relational tables.

### 2. Load staging data

```text
sql/02_load_staging.sql
```

Before running:

1. Enable **Query → SQLCMD Mode** in SSMS.
2. Update the `DataRoot` variable near the top of the script:

```sql
:setvar DataRoot "C:\path\to\sql-business-analysis\data"
```

The script uses this single variable for all raw and processed CSV paths.

### 3. Transform staging data into the core model

```text
sql/03_transform_core.sql
```

Performs type conversion, relational loading, key enforcement, and ZIP-level geolocation aggregation.

### 4. Validate data quality

```text
sql/04_data_quality.sql
```

Checks:

- row reconciliation
- key uniqueness
- foreign-key integrity
- timestamp anomalies
- missing values
- payment anomalies
- untranslated categories
- reused review IDs

### 5. Run business analysis

```text
sql/05_revenue_analysis.sql
sql/06_customer_analysis.sql
sql/07_fulfillment_analysis.sql
sql/08_payment_analysis.sql
sql/09_customer_experience.sql
sql/10_geography_analysis.sql
sql/11_kpi_summary.sql
```

`11_kpi_summary.sql` provides a concise executive-level reproduction of the headline project KPIs.

## Analytical Workflow

```text
Kaggle Public Dataset
        ↓
Programmatic Data Acquisition
        ↓
Source Validation
        ↓
Python Data Profiling
        ↓
SQL Server Staging Layer
        ↓
Typed Relational Core Model
        ↓
Data Quality Validation
        ↓
Reusable Analytics Views
        ↓
Commercial / Customer / Fulfillment / Payment Analysis
        ↓
Customer Experience Analysis
        ↓
Geographic Logistics Analysis
        ↓
Executive KPI Summary
```

## Core Data Model

```mermaid
erDiagram
    CUSTOMERS ||--|| ORDERS : customer_id
    ORDERS ||--o{ ORDER_ITEMS : order_id
    ORDERS ||--o{ PAYMENTS : order_id
    ORDERS ||--o{ REVIEWS : order_id
    PRODUCTS ||--o{ ORDER_ITEMS : product_id
    SELLERS ||--o{ ORDER_ITEMS : seller_id
    CATEGORY_TRANSLATION ||--o{ PRODUCTS : product_category_name
```

See [`docs/data_model.md`](docs/data_model.md) for grain, relationships, and join-risk notes.

## Repository Structure

```text
sql-business-analysis/
├── README.md
├── SOURCE.md
├── requirements.txt
├── .gitignore
├── scripts/
│   ├── download_data.py
│   ├── prepare_reviews.py
│   ├── profile_data.py
│   ├── profile_relationships.py
│   └── profile_constraints.py
├── data/
│   └── README.md
├── docs/
│   ├── data_model.md
│   ├── kpi_definitions.md
│   └── business_questions.md
├── diagrams/
│   └── erd.mmd
└── sql/
    ├── 01_create_tables.sql
    ├── 02_load_staging.sql
    ├── 03_transform_core.sql
    ├── 04_data_quality.sql
    ├── 05_revenue_analysis.sql
    ├── 06_customer_analysis.sql
    ├── 07_fulfillment_analysis.sql
    ├── 08_payment_analysis.sql
    ├── 09_customer_experience.sql
    ├── 10_geography_analysis.sql
    └── 11_kpi_summary.sql
```

## Skills Demonstrated

- SQL Server
- T-SQL
- relational data modeling
- staging and core-layer design
- joins and aggregation
- CTEs
- window functions
- `ROW_NUMBER`
- `LAG`
- `PERCENTILE_CONT`
- `STRING_AGG`
- conditional aggregation
- reusable SQL views
- data-quality validation
- customer-retention analysis
- revenue analysis
- seller concentration analysis
- fulfillment analysis
- customer-experience analysis
- payment analysis
- geographic analysis
- business KPI definition
- analytical grain management
- reproducible public-data workflows

## Scope Boundary

The Python scripts support reproducible acquisition, profiling, and SQL-load preparation.

This repository remains primarily a **SQL business-analysis project**, not a Python data-engineering or API-integration project.

## Disclaimer

This repository is an independent portfolio analysis using a public dataset.

No proprietary employer, customer, or client data is included.