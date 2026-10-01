# Retail analytics pipeline with dbt + DuckDB

Two years of a real UK online gift retailer's invoices (1,067,371 lines) turned into tested, documented tables
an analyst can trust: sales, customers, products, monthly revenue and cohort retention. Built the way analytics
teams do it: **dbt** models in layers (staging → intermediate → marts), a **seed** for business rules, **31 data
tests**, and dbt's generated **docs site with the lineage graph**. Runs locally on **DuckDB**; no server, no account.

**dbt docs (lineage, every model, column and test):** https://mrrishit909.github.io/projects/retail-dbt/docs/

## Steps

| Step | Files | What it does |
|---|---|---|
| 1 | `download.py` | UCI Online Retail II (45 MB zip, not committed) → one CSV from its two Excel sheets |
| 2 | `models/staging/` | the CSV as a dbt source; typed lines; the sheets' duplicated 1–9 Dec 2010 removed; exact repeated lines removed |
| 3 | `seeds/stock_code_kinds.csv`, `models/intermediate/` | 28 odd stock codes classified (postage, fees, manual, vouchers, tests…); every line gets one type |
| 4 | `models/marts/` | `fct_sales`, `dim_customers` (RFM), `dim_products`, `mart_monthly_revenue`, `mart_cohort_retention` |
| 5 | `export.py` → `results/`, `docs/` | the numbers below, and dbt's single-file docs site |
| 6 | `charts.py` → `charts/` | monthly sales, cohort heatmap, segments |
| 7 | `check.py` | recounts the headline numbers from the raw CSV in pandas (no dbt) and compares |
| 8 | marts | net out cancellations for products and customers (see below) |

## Run it

```
python3 -m venv venv && SSL_CERT_FILE=/etc/ssl/cert.pem ./venv/bin/pip install dbt-duckdb openpyxl pandas matplotlib
./venv/bin/python download.py
export DBT_PROFILES_DIR=.
./venv/bin/dbt build                      # seed + 7 models + 31 tests, ~5 s
./venv/bin/dbt docs generate --static
./venv/bin/python export.py && ./venv/bin/python charts.py && ./venv/bin/python check.py
```
(`SSL_CERT_FILE` is only needed with the python.org build of Python, which ships without certificates.)

## What the raw data got wrong, and the test that guards each fix

| Problem found | Lines | Fix | Guarded by |
|---|---:|---|---|
| The two Excel sheets both contain 1–9 Dec 2010 | 22,523 | keep the newer sheet's copy | `assert_sheet_overlap_is_identical` (the copies match line for line) |
| The same item, quantity and price twice on one invoice in the same minute | 11,812 | keep once (treated as double entry) | `unique` on `line_id` |
| Stock codes that aren't products (postage, Amazon fees, bank charges, manual, test items, vouchers) | 4,606 | seed file classifies all 28 | `assert_every_stock_code_is_classified` |
| Cancellations (C-invoices) | 19,104 | separate line type; netted out of products and customers | `accepted_values` on `line_type` |
| Zero-price or negative-quantity lines on normal invoices | 5,963 | `stock_adjustment`, not sales | `assert_sales_are_positive` |
| No customer ID | 13.1% of sales revenue | kept in revenue, left out of customer tables | `assert_revenue_reconciles` |

## Results

- **£19.64M** gross product sales from 1,003,357 lines, 39,516 orders and 5,852 known customers (Dec 2009 – 9 Dec 2011).
  Cancellations took back **£1.46M (7.4%)**. Net **£18.18M**.
- **Barely growing:** net sales Dec 2010 – Nov 2011 were £8.94M vs £8.83M a year earlier (+1.3%).
  Both years peak in November (£1.43M and £1.45M gross).
- **Two giant cancelled orders:** 80,995 units of a paper-craft bird (£168,469.60, 9 Dec 2011) and 74,215 storage jars
  (£77,183.60, 18 Jan 2011), each cancelled within minutes. On gross revenue the paper-craft bird ranked as the 4th-best
  product of the two years. Net of cancellations, the top product is the Regency 3-tier cake stand (£314,045).
- **Customers:** about 20% of each month's new customers buy again the next month (Jan–Nov 2010 cohorts), with a
  bump back up at month 12 (the next Christmas). The "Champions" segment is 25.1% of customers and 70.8% of net revenue.
- 85.5% of sales are to the UK.

The Dec 2009 "cohort" is everyone already buying when the data starts, not new customers. It's flagged
(`is_data_start_cohort`) and left out of the retention averages.

## Check

`dbt build` runs the 31 tests. `check.py` then redoes the key logic from outside in pandas: line counts after the
overlap and repeats, sale lines and revenue (by month), cancellations, order counts, the 5,852 customers and
new-customer counts per month, and one cohort (Jan 2010: 368 customers, 79 back in Feb). All match dbt.

## Data

Daqing Chen, *Online Retail II*, UCI Machine Learning Repository (2019), https://doi.org/10.24432/C5CG6D,
CC BY 4.0. The raw file isn't committed; `download.py` fetches it.

## Not done

- No scheduler or CI (dbt Cloud, Airflow, GitHub Actions); it's built and tested on demand.
- No incremental models or snapshots: the data is a fixed two-year file.
- Exact repeated lines are assumed to be double entries; if they were real repeat purchases, revenue would be
  understated by their value.
- RFM segments use simple quintile rules, not a fitted model.
