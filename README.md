# Pharmacy Sales Analytics: MySQL Star Schema and Tableau

Two years of pharmacy sales, modelled as a star schema in MySQL and analysed to answer one question: **why did revenue fall 5.6% in a year?**

**Short answer:** overall, the number of invoices stayed flat and the average invoice fell 5.4%. Two regions drove most of it for different reasons: North lost invoices, while South's invoices got smaller. Diabetes products lost the most by category.

> **About the data.** This is a sample dataset from my data analyst internship at Ethics Infotech (May to July 2026). It does not describe a real pharmacy chain, and the original files are not published here. A script creates made-up files with the same columns, so you can still run everything.

**Tools:** MySQL 8 · SQL (CTEs, window functions, views, constraints) · Tableau · Python (sample data and charts)

## Contents

- [Key findings](#key-findings)
- [Tableau dashboards](#tableau-dashboards)
- [Recommendations](#recommendations)
- [Data model](#data-model)
- [Run it yourself](#run-it-yourself)
- [Connect Tableau](#connect-tableau)
- [Data quality](#data-quality)
- [Limits](#limits)
- [Project structure](#project-structure)

## Key findings

| Measure | FY 2022-23 | FY 2023-24 | Change |
|---|---:|---:|---:|
| Net revenue | ₹96.35 lakh | ₹91.01 lakh | **-5.6%** |
| Gross sales (before discounts) | ₹108.21 lakh | ₹102.08 lakh | -5.7% |
| Invoices | 2,502 | 2,498 | -0.2% |
| Units sold | 14,141 | 13,630 | -3.6% |
| Average invoice value | ₹3,851 | ₹3,643 | **-5.4%** |
| Gross margin | 28.1% | 28.1% | no change |

![Executive dashboard for FY 2023-24](images/dashboard_executive.png)

Fiscal years run from April to March. Net revenue = quantity × selling rate − discount, before GST.

**1. Overall, invoices got smaller, not fewer.** The invoice count barely moved, but each one was worth less.

**2. Two regions explain most of it, for opposite reasons.** North and South together account for about 91% of the net fall. The company-wide average hides this.

| Region | Net revenue | Invoices | Average invoice |
|---|---:|---:|---:|
| North | -10.0% | **-10.5%** | +0.6% |
| South | -9.9% | +0.9% | **-10.7%** |
| East | -4.1% | -1.4% | -2.7% |
| West | +2.1% | +13.5% | -10.0% |

![Change in net revenue by region](images/region_change.png)

**3. Diabetes products fell 13.0%,** which equals 74% of the total net fall. Vitamins and Pain Relief were roughly flat.

**4. Sales are strongly seasonal.** August to November brings in about 48% of revenue, so stock decisions matter most before August.

![Monthly net revenue for both fiscal years](images/monthly_revenue.png)

**5. The two best-selling individual products depend on weaker suppliers.** Counted by product ID over both years, Gliclazide 80mg and Linagliptin 5mg come from vendors with fill rates of 79% and 76%, against an average of 87%. (The dashboard ranks products by name for 2023-24 only, so its order differs.)

## Tableau dashboards

The main outcome of the internship was a set of four linked dashboards with 19 KPIs. I presented them to the manager, the project lead and my analyst mentor.

| Dashboard | What it answers | Main views |
|---|---|---|
| **Executive** | How is the business doing overall? | Revenue, gross sales, gross profit, invoices, monthly trend, region and category split, top stores |
| **Product** | What sells, and what earns? | Average margin, basket value, prescription against over-the-counter share, top products |
| **Store performance** | Which stores and formats do well? | Profit per store, store type, cluster, store efficiency, six-month revenue forecast |
| **Supply chain** | Can suppliers be relied on? | Fill rate, lead time, vendor rating, top vendors, rating against fill rate |

Every page has year-on-year comparisons, a date range control and a switch between revenue, profit and invoices.

### Product analytics

![Product dashboard](images/dashboard_product.png)

### Store performance

![Store dashboard with a six-month forecast](images/dashboard_store.png)

### Supply chain

![Supply chain dashboard](images/dashboard_supply_chain.png)

**Workbook:** [`tableau/pharmacy_sales_dashboard.twb`](tableau/pharmacy_sales_dashboard.twb). It holds the layout and formulas but no data, so charts stay empty until it is linked to the four CSVs in `data/`. If Tableau asks for a missing extract or file, point it to that folder.

## Recommendations

1. **Protect the best-sellers first.** Find a second supplier for top products whose vendor fills less than 80% of orders.
2. **Stock up before August,** because the peak season carries nearly half the year.
3. **Treat North and South differently.** North needs its invoice count back; South needs larger baskets. Check Diabetes products first in both.
4. **Start recording daily stock levels.** Without them, nobody can tell a stock-out from falling demand.

## Data model

```mermaid
erDiagram
    dim_date    ||--o{ fact_sales : "date_key"
    dim_store   ||--o{ fact_sales : "store_id"
    dim_product ||--o{ fact_sales : "product_id"
    dim_vendor  ||--o{ fact_sales : "vendor_id"

    fact_sales {
        int invoice_no PK
        date date_key FK
        int store_id FK
        int product_id FK
        int vendor_id FK
        int qty_sold
        decimal gross_sales "computed"
        decimal net_revenue "computed"
        decimal gross_profit "computed"
    }
    dim_date {
        date date_key PK
        char fiscal_year
        int fiscal_month
    }
    dim_store {
        int store_id PK
        varchar region
        varchar store_type
    }
    dim_product {
        int product_id PK
        varchar category
        varchar brand
        decimal purchase_rate
    }
    dim_vendor {
        int vendor_id PK
        decimal fill_rate_pct
        int lead_time_days
    }
```

| Table | Rows | One row is |
|---|---:|---|
| `fact_sales` | 5,000 | one invoice: one product sold at one store on one day |
| `dim_product` | 2,000 | one product |
| `dim_store` | 1,000 | one store |
| `dim_vendor` | 1,500 | one vendor (404 of them supply a product) |
| `dim_date` | 731 | one calendar day, 1 April 2022 to 31 March 2024 |

### Design choices

- **A true star.** In the source files, vendors link to products, not to sales. The load step copies `vendor_id` onto each sale, so every dimension is one join away.
- **Measures are defined once.** Gross sales, net revenue and gross profit are computed columns in the fact table, so every report uses the same formula.
- **A date table with Indian fiscal years.** It includes days with no sales, so gaps show up and year-on-year comparisons are simple.
- **Rules live in the database.** Foreign keys stop sales for unknown stores or products, and check constraints reject negative discounts and zero quantities.

## Run it yourself

You need MySQL 8.0 or later and Python 3. The scripts are for macOS and Linux.

```bash
# 1. Create made-up data (skip this if you have the original CSVs in data/)
python3 scripts/generate_sample_data.py

# 2. Allow MySQL to load local files (one time, as an admin user)
mysql -u root -p -e "SET GLOBAL local_infile = 1;"

# 3. Build the database, run the checks and print the analysis
./run.sh root
```

`run.sh` deletes and rebuilds the `pharmacy_sales` database each time. The generated data will not reproduce the figures above.

## Connect Tableau

**Tableau Desktop:** choose Connect → MySQL, then enter server `localhost`, port `3306`, your username and password. Select the `pharmacy_sales` database and drag in `vw_sales`. It already combines all five tables, so no joins are needed. Tableau may ask you to install the MySQL driver first.

**Tableau Public:** it cannot connect to MySQL. Run `./scripts/export_for_tableau.sh root` and open `data/vw_sales.tsv` as a text file.

The internship dashboards were built directly on the CSV files. This SQL layer was added in December 2026, so the joins and formulas sit in one tested place.

## Data quality

| Check | Result |
|---|---|
| Negative revenue, prices above MRP, mismatched MRP, blank names | 0 issues |
| Sales dated before the store's opening year | 438 invoices (8.8%) |
| Revenue from stores marked Inactive | 23.4% |
| Revenue from vendors marked Inactive | 26.0% |

The last three would need answers from the business if this were real data. They are kept in the analysis and reported here, not silently removed.

## Limits

- **It cannot prove stock-outs.** There are no stock levels. Sales through vendors with fill rates under 85% fell more (-9.6% against -3.0%), but a shuffle test on the invoices gave p ≈ 0.41, so a gap this size could easily be chance.
- **The overall fall is also uncertain.** With 5,000 invoices of very different sizes, resampling gives a range of about -13% to +2%.
- **Each store has about five invoices over two years,** so rankings of single stores or products are weak evidence.

## Project structure

```text
├── run.sh                        builds everything in order
├── sql/
│   ├── 01_schema.sql             tables, keys and constraints
│   ├── 02_load.sql               CSV load through staging tables
│   ├── 03_quality_checks.sql     data checks
│   ├── 04_views.sql              reporting views for Tableau
│   └── 05_analysis.sql           six business questions
├── scripts/
│   ├── generate_sample_data.py   made-up data with the same columns
│   ├── make_charts.py            charts used in this README
│   └── export_for_tableau.sh     file export for Tableau Public
├── tableau/
│   └── pharmacy_sales_dashboard.twb   four dashboards (no data inside)
├── images/
└── data/                         CSVs go here (not published)
```

## Author

**Gracy Tanna**, B.Tech Data Science, Economics and Business, Plaksha University
[LinkedIn](https://www.linkedin.com/in/gracy-tanna-5b1568369/) · [GitHub](https://github.com/gracytanna04)
