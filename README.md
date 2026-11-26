# SQL Business Analysis — Olist E-Commerce

SQL Server / T-SQL business-analysis portfolio project using the public Olist Brazilian E-Commerce dataset.

## Project Status

**Phase 1 — Reproducible data acquisition, data model, KPI definitions, and analytical questions**

SQL analysis and findings will be added after the source files are downloaded, profiled, and loaded. No analytical results are stated in advance.

## Objective

Use a real relational commerce dataset to demonstrate an end-to-end analytical workflow across:

- reproducible public-data acquisition
- relational data modeling
- data profiling and quality checks
- SQL Server / T-SQL analysis
- revenue and order performance
- customer repeat behavior
- product/category performance
- seller performance
- payment behavior
- freight and fulfillment
- delivery reliability
- customer reviews / Voice of Customer
- cross-functional business recommendations

## Dataset

The project uses the **Brazilian E-Commerce Public Dataset by Olist**, published on Kaggle.

The source contains approximately 100,000 anonymized commercial orders from Brazil between 2016 and 2018.

See [`SOURCE.md`](SOURCE.md) for source, licensing, source files, and reproducibility notes.

## Reproducible Data Acquisition

The raw dataset is **not committed to GitHub**.

Instead, the project includes a small Python acquisition script that downloads the public dataset programmatically through KaggleHub and validates that the nine expected source CSVs are present.

### Prerequisites

- Python 3.11+
- pip

### Setup

```bash
python -m venv .venv
```

Activate the environment using the command appropriate for your operating system, then install the dependency:

```bash
pip install -r requirements.txt
```

Download and validate the source files:

```bash
python scripts/download_data.py
```

The script writes the source CSVs to:

```text
data/raw/
```

For this public dataset, authentication may not be required. If Kaggle requires authentication for your environment, configure Kaggle credentials locally. Credentials must never be committed to this repository.

## Analytical Workflow

```text
Kaggle Public Dataset
        ↓
Programmatic Data Acquisition
        ↓
Source File Validation
        ↓
Data Profiling
        ↓
Relational Modeling
        ↓
SQL Server Load
        ↓
Data Quality Checks
        ↓
KPI Analysis
        ↓
Cross-Functional Insights
        ↓
Business Recommendations
```

## Core Data Model

```mermaid
erDiagram
    CUSTOMERS ||--|| ORDERS : "customer_id"
    ORDERS ||--o{ ORDER_ITEMS : "order_id"
    ORDERS ||--o{ PAYMENTS : "order_id"
    ORDERS ||--o{ REVIEWS : "order_id"
    PRODUCTS ||--o{ ORDER_ITEMS : "product_id"
    SELLERS ||--o{ ORDER_ITEMS : "seller_id"
    CATEGORY_TRANSLATION ||--o{ PRODUCTS : "product_category_name"
```

See [`docs/data_model.md`](docs/data_model.md) for grain, relationships, and join-risk notes.

## Headline KPIs

- Delivered Merchandise Revenue
- Freight Value
- Average Order Value
- Average Items per Delivered Order
- Repeat Customer Rate
- 90-Day Repeat Purchase Rate
- Average Days to Second Purchase
- On-Time Delivery Rate
- Average Order-to-Delivery Time
- Freight-to-Price Ratio
- Average Review Score
- Low Review Rate

See [`docs/kpi_definitions.md`](docs/kpi_definitions.md) for exact definitions.

## Centerpiece Business Question

> **Are delivery delays associated with poorer customer experience?**

Delivered orders will be segmented into:

- Early
- On Time
- 1–3 Days Late
- 4–7 Days Late
- 8+ Days Late

Review scores will then be compared across those groups.

The project will report observed associations from the data without treating correlation as proof of causation.

## Repository Structure

```text
sql-business-analysis/
├── README.md
├── SOURCE.md
├── requirements.txt
├── .gitignore
├── scripts/
│   └── download_data.py
├── data/
│   └── README.md
├── docs/
│   ├── data_model.md
│   ├── kpi_definitions.md
│   └── business_questions.md
├── diagrams/
│   └── erd.mmd
└── sql/
```

## Important Modeling Principle

The source contains multiple one-to-many relationships. Those tables will be aggregated to the required analytical grain **before** they are joined together. This prevents inflated revenue, payment, freight, and review metrics.

## Planned SQL Modules

1. Database setup and table creation
2. Source profiling and data-quality checks
3. Revenue and product analysis
4. Customer and repeat-purchase analysis
5. Fulfillment and seller analysis
6. Payment analysis
7. Customer-experience analysis
8. Advanced geographic analysis

## Scope Boundary

The KaggleHub script is included only to make data acquisition reproducible. This repository remains primarily a **SQL business-analysis project**, not a Python data-engineering or API-integration project.

## Disclaimer

This repository is an independent portfolio analysis using a public dataset.

No proprietary employer, customer, or client data is included.
