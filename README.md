# Dunnhumby Data Warehouse

End-to-end SQL Server data warehouse (Bronze → Silver → Gold) for the Dunnhumby *The Complete Journey* retail dataset: `BULK INSERT` ingestion, data cleansing, star schema modeling and quality checks.

The project follows the medallion architecture and was inspired by the SQL Data Warehouse project by Data With Baraa, adapted to a different dataset and business domain (retail transactions and direct-marketing campaigns).

---

## Architecture

![High Level Architecture](docs/01-data_architecture.png)

| Layer | Object type | Load | What happens |
|---|---|---|---|
| **Bronze** | Tables | Batch, full load, truncate & insert | Raw CSV files loaded as-is with `BULK INSERT`, no transformations |
| **Silver** | Tables | Batch, full load, truncate & insert | Cleansing, standardization, data type conversion, renaming |
| **Gold** | Views | No load | Star schema (3 fact + 4 dimension views) ready for reporting |

### Data flow

![Data Flow](docs/03-data_flow.png)

---

## The Source Data

Dunnhumby – The Complete Journey contains two years of household-level shopping history for 2,500 frequent shoppers of a retailer, plus the direct-marketing campaigns and coupons they received. The dataset is published by dunnhumby and available on Kaggle.

| Table | Rows | Description |
|---|---|---|
| `transaction_data` | 2,595,732 | Every product purchased (one row per receipt line) |
| `product` | 92,353 | Product catalog: department, commodity, brand, size |
| `hh_demographic` | 801 | Demographics for a subset of households |
| `campaign_desc` | 30 | Campaign type and run dates |
| `campaign_table` | 7,208 | Which household received which campaign |
| `coupon` | 124,548 | Coupons per campaign and the products they are valid for |
| `coupon_redempt` | 2,318 | Coupons redeemed by households |
| `causal_data` | 36,786,524 | Weekly in-store display and mailer promotions per product and store |

### How the source tables relate

![Data Integration](docs/02-data_integration.png)

> Files that exceed GitHub's 100 MB limit are not stored in this repository. Download the dataset from Kaggle and place the CSV files in `datasets/` before running the Bronze load.

---

## Data Model (Gold Layer)

![Data Model](docs/04-data_model.png)

### Dimensions

| View | Grain | Description |
|---|---|---|
| `gold.dim_products` | One row per product | Department → commodity → sub-commodity hierarchy, brand (Private / National), package size, `is_coupon_adjustment` and `is_non_merchandise` flags |
| `gold.dim_households` | One row per household (2,500) | Demographics (age, income, household size and composition, kids) with `has_demographics` flag |
| `gold.dim_campaigns` | One row per campaign (30) | Campaign type (A / B / C), start and end day, duration, coupons available |
| `gold.dim_date` | One row per study day (711) | Day number, week number, approximate study year and month |

### Facts

| View | Grain | Description |
|---|---|---|
| `gold.fact_sales` | One row per basket line | Quantity, sales value, loyalty and coupon discounts, unit prices, display and mailer promotion at the time of sale |
| `gold.fact_coupon_redemptions` | One row per coupon redemption | Household, campaign, day and the number of products the coupon is valid for |
| `gold.fact_campaign_performance` | One row per household × campaign received | Coupons redeemed, sales and baskets during the campaign and during an equally long period before it |

---

## Transformations

### Bronze → Silver

- **Duplicate removal**
  - `coupon`: 5,164 exact duplicate rows removed.
  - `causal_data`: 15,245 duplicated `product_id + store_id + week_no` keys resolved. The non-zero `display` / `mailer` value is kept; when a key has two different mailer values (Interior Page Feature vs Front Page Feature, 9 keys), the Front Page Feature is kept.
- **Standardization**
  - Codes replaced with descriptions: `display` and `mailer` codes (from the dataset user guide), marital status `A / B / U` → `Married / Single / n/a`.
  - Unknown values (`Unknown`, `None/Unknown`, `UNKNOWN`) and empty strings unified as `n/a`.
  - `product`: repeated spaces collapsed, leading symbols removed from package sizes (`*    12 OZ` → `12 OZ`), leading decimals fixed (`.5 OZ` → `0.5 OZ`).
- **Data type conversion**
  - `trans_time`: `HHMM` integer → `TIME` (`2025` → `20:25:00`).
  - Monetary columns: `FLOAT` → `DECIMAL(10,2)`.
- **Renaming:** all columns in lowercase snake_case; `campaign` → `campaign_id`, `description` → `campaign_type`, `day` → `day_no`.

### Silver → Gold

- Surrogate keys generated with `ROW_NUMBER()` in the dimension views.
- `dim_households` is built from the households found in `transaction_data` (2,500) and enriched with demographics where available (801), so no sales are lost in the join.
- `fact_sales` joins promotion data from `causal_data` and labels unmatched lines as `No Promotion Record`.
- Business flags: `is_sale` (quantity > 0), `is_coupon_used`, `is_non_merchandise` (fuel and miscellaneous sales transactions), `is_coupon_adjustment`.
- `fact_campaign_performance` compares each household's sales during a campaign with an equally long period before it, and flags campaigns whose window extends past the end of the data (`has_full_campaign_window`).

---

## Data Quality

Quality checks for the Gold layer are in `tests/`. They verify:

- Uniqueness of surrogate keys in every dimension.
- Referential integrity between each fact view and its dimensions.
- No row duplication in the fact views: gold row counts equal their silver sources (`transaction_data`, `coupon_redempt`, `campaign_table`).

The `transaction_data` Silver load was reconciled against Bronze: same row count (2,595,732) and the same total `sales_value` after the `FLOAT` → `DECIMAL` conversion (8,057,463.08).

### Data characteristics worth knowing

- **Demographics cover only 801 of 2,500 households** (32%). Households without demographics show `n/a`.
- **`quantity` is not always a unit count.** Fuel (`KIOSK-GAS`) and `MISC SALES TRAN` lines carry very large quantities for small amounts; they are flagged with `is_non_merchandise`.
- **Rows with `quantity = 0`** are coupon adjustment records and are kept on purpose; use `is_sale = 1` to analyze sales.
- **`causal_data` only lists promoted product-store-week combinations** and covers weeks 9–101, so a missing record most likely means "not promoted" (or outside the covered weeks).
- **The source has no calendar dates**, only day numbers (1–711) and week numbers (1–102). `study_year` and `study_month` in `dim_date` are approximations.
- **Campaign periods overlap**, so `sales_during` in `fact_campaign_performance` must not be summed across campaigns.
- Campaign 24 ends 8 days after the sales data ends.

---

## Repository Structure

```
dunnhumby-data-warehouse/
│
├── datasets/        # Source CSV files (see note above)
├── docs/            # Architecture, data integration, data flow and data model diagrams
├── scripts/         # SQL scripts for the Bronze, Silver and Gold layers
├── tests/           # Gold layer quality checks
├── LICENSE
└── README.md
```

---

## How to Run

Requirements: SQL Server (any recent edition) and SQL Server Management Studio.

1. Download the dataset from Kaggle and place the CSV files in `datasets/`.
2. Create the `DunnhumbyDataWarehouse` database with the `bronze`, `silver` and `gold` schemas.
3. **Bronze:** create the tables and run the `BULK INSERT` load. Update the file paths to match your machine.
4. **Silver:** run `ddl_silver.sql`, then `proc_load_silver.sql`.
5. **Gold:** run `ddl_gold.sql`.
6. **Validate:** run `quality_checks_gold.sql`. Every query should return no rows.

---

## Tech Stack

SQL Server · T-SQL · SSMS · draw.io

## License

This project is licensed under the [MIT License](LICENSE).
The dataset is provided by dunnhumby; please refer to its own terms of use.


---

## Connect with Me

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-blue?logo=linkedin)](https://www.linkedin.com/in/do%C4%9Fukan-yucak-618313434/)
