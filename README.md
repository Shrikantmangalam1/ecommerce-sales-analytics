# E-Commerce Sales Analytics (Python, Excel, SQL, Power BI)

An end-to-end analysis of e-commerce orders from 2011 to 2014, completed during a one-month data analytics internship at Primeor Solutions.

| Total sales | Total profit | Orders | Average discount |
|---|---|---|---|
| $12.63M | $1.47M | 25,747 | 14.3% |

**Contents:** [Level 1: Cleaning and Excel](#level-1-data-cleaning-and-excel-analysis) · [Level 2: SQL](#level-2-sql-analysis) · [Level 3: Power BI](#level-3-power-bi-dashboard) · [Sales drop investigation](#investigation-why-do-sales-drop-at-the-start-of-each-quarter) · [Repository structure](#repository-structure)

---

## Level 1: Data cleaning and Excel analysis

### Step 1: Clean the raw data (Python, pandas)

Notebook: [`Internship_data_cleaning.ipynb`](ecommerce-sales-analytics/python/Internship_data_cleaning.ipynb). The raw data had 51,325 rows and the cleaned data has 51,265.

1. Converted mixed `order_date` and `ship_date` formats to real dates.
2. Removed 54 exact duplicate rows.
3. Reviewed rows sharing an `order_id` and `product_id`. Removed 1 re-entry with a missing name and 5 copies that differed slightly in shipping cost. Kept 4 pairs with large shipping gaps, as they may be separate shipments.
4. Recovered 58 of 78 missing customer names from other lines of the same order, and set the other 20 to `Unknown`.
5. Converted `sales` from text with commas to numbers.
6. Checked that `year` matches `order_date` and that no order ships before it was placed.

The Excel workbook also adds `order_month` and `ship_month` columns, and its `Task-1` sheet holds the cleaning log.

### Step 2: Basic analysis (Excel)

In `Final_cleaned_dataset & Excel Task.xlsx` (zipped in [`Excel/`](ecommerce-sales-analytics/Excel)), calculated total sales, total profit, average discount, the top 5 products by sales, the top 5 loss-making products and region-wise sales.

![Excel Task 2: basic analysis](ecommerce-sales-analytics/Excel/Task2.png)

### Step 3: Pivot tables and charts (Excel)

Built sales by region, profit by category, segment-wise sales and the monthly sales trend.

![Excel Task 3: pivot tables and charts](ecommerce-sales-analytics/Excel/Task3.png)

**Note on profit:** the Excel analysis was done before the 14 missing profit values were filled (see Level 2), so its total profit is $1,467,474.74. SQL and Power BI use the filled data and show $1,467,700.54 and $1,467,701.

---

## Level 2: SQL analysis

### Step 1: Fill missing profit (Python)

Notebook: [`Filling_nulls.ipynb`](ecommerce-sales-analytics/python/Filling_nulls.ipynb). 14 missing profit values were filled with the median profit of their category. The cleaned dataset used for the SQL import is in [`Data/`](ecommerce-sales-analytics/Data) (`stg_orders.csv`, with the same content in `cleaned_data.csv`). These filled values are estimates.

### Step 2: Import into PostgreSQL

[`stg_orders.sql`](ecommerce-sales-analytics/SQL_task/stg_orders.sql) creates the staging table `stg_orders`, which the CSV is imported into.

### Step 3: Build the star schema

Run these scripts in order. Each one checks the data before building its table.

| Script | Builds | Notes |
|---|---|---|
| [`dim_customer.sql`](ecommerce-sales-analytics/SQL_task/dim_customer.sql) | `dim_customer` (798 rows) | A customer is `customer_name` plus `segment` |
| [`dim_geography.sql`](ecommerce-sales-analytics/SQL_task/dim_geography.sql) | `dim_geography` (1,119 rows) | Austria relabelled EU / Central and Mongolia APAC / North Asia, with a backup table |
| [`dim_product.sql`](ecommerce-sales-analytics/SQL_task/dim_product.sql) | `dim_product` (10,766 rows) | A product is `product_id` plus `product_name`, because some IDs cover more than one product |
| [`Fact_table.sql`](ecommerce-sales-analytics/SQL_task/Fact_table.sql) | `fact_orders` (51,265 rows) | Totals checked against staging |

`order_id` is reused across customers, so an order is counted as a unique `order_id`, customer and order date.

The design decisions and checks behind the schema are written up in [`DATA_MODELING_REPORT_2.docx`](ecommerce-sales-analytics/Reports/DATA_MODELING_REPORT_2.docx).

### Step 4: Answer the business questions

[`Complete_sql_task.sql`](ecommerce-sales-analytics/SQL_task/Complete_sql_task.sql) holds the ten queries: top 10 products by profit, top 10 customers by sales, region-wise sales, category-wise average profit, highest discount category, loss-making orders, monthly sales trend, market-wise revenue, top sub-categories and ship mode usage. The written report is in [`Level_2_Data_Analysis_SQL.docx`](ecommerce-sales-analytics/Reports/Level%202%20Data%20Analysis%20SQL.docx).

### Step 5: Insights

- APAC generates the most revenue, about 28% of sales.
- Furniture has the lowest total profit and the highest average discount (about 16.8%).
- Standard Class is the most used shipping mode, at about 60% of order lines.

---

## Level 3: Power BI dashboard

### Step 1: Model the data

Connected Power BI directly to the PostgreSQL database and imported the star schema tables, then added a date table (`dim_date`, 2011 to 2014) and created the relationships. CSV exports of the four tables are in [`Powerbi Tables/`](ecommerce-sales-analytics/Power_bi_task/Powerbi%20Tables.zip).

![Power BI data model](ecommerce-sales-analytics/Power_bi_task/Data%20Model.png)

The model is a star schema: `fact_orders` sits in the centre, with one-to-many relationships from `dim_product`, `dim_geography`, `dim_customer` and `dim_date`. `dim_date` has two relationships to the fact table: an active one on `order_date`, and an inactive one on `ship_date` (the dotted line) that measures can switch on when needed.

### Step 2: Write DAX measures

Total sales, total profit, total orders, average discount and profit margin, checked against SQL.

### Step 3: Build three pages

File: [`Internship_dashboard.pbix`](ecommerce-sales-analytics/Power_bi_task/Internship_dashboard.pbix). Each page has Year, Market and Segment slicers, with arrow buttons between pages.

![Executive Overview](ecommerce-sales-analytics/Power_bi_task/page1_overview.png)
![Sales Analysis](ecommerce-sales-analytics/Power_bi_task/page2_sales.png)
![Product and Customer Insights](ecommerce-sales-analytics/Power_bi_task/page3_products_customers.png)

### Step 4: Findings

- Sales grew every year, from $2.26M in 2011 to $4.29M in 2014.
- Furniture's profit margin is about 7%, against roughly 14% for Technology and Office Supplies.
- Tables is the only sub-category with an overall loss.
- The top known customer accounts for about 0.3% of sales.

---

## Investigation: why do sales drop at the start of each quarter?

Sales rise through each quarter, peak in its last month and fall back in the first month of the next. The last month of a quarter holds about 40% of all sales (an even spread would give 33.3%) and is the highest month in 14 of 16 quarters. Sales fall every year in January, April, July and October, and also in February.

The investigation was done in SQL: [`Sales_drop/drop.sql`](ecommerce-sales-analytics/Sales_drop/drop.sql). The full write-up is in [Why Do Sales Drop at the Start of Each Quarter: A Hypothesis-Testing Report](ecommerce-sales-analytics/Sales_drop/Why%20Do%20Sales%20Drop%20at%20the%20Start%20of%20Each%20Quarter%20A%20Hypothesis-Testing%20Report.docx).

**What changes: orders or order value?** From June to July, orders fell by 38% to 47% in every year and active customers by 28% to 38%, while sales per order stayed roughly flat (between -6% and +7%). The swing comes from the number of orders and customers, not from the value of each order.

**Four hypotheses were then tested:**

| # | Hypothesis | Test | Result | Verdict |
|---|---|---|---|---|
| 1 | Discounts are heavier in the last month of the quarter | Average discount by month in quarter, per year | Between 13.8% and 15.0% in every year | Not supported |
| 2 | One category or region drives the peak | Share of sales in quarter-end months, against the 40% baseline | Categories 39.2% to 41.3%; regions 34.3% (North Asia) to 44.0% (West); all above 33.3% | Not supported |
| 3 | One customer segment drives the peak | Share of order lines in quarter-end months | 40.7%, 39.7% and 39.9%, against 40.2% overall | Not supported |
| 4 | Orders rush into the last days of the month | Share of order lines on day 21 or later | 33.7% in quarter-end months, 34.7% in others | Not supported |

**Conclusion:** the quarterly rhythm is business-wide. It appears in every category, region and segment, with no late-month rush, and the cause is not visible in this dataset. The checks are observational and compare sizes and consistency, not formal significance tests. The next step is to ask whether sales targets, incentives, customer budget cycles or campaign calendars line up with the peaks.

---

## Repository structure

```
Data/              cleaned datasets (zipped)
Python/            cleaning notebooks
Sales_drop/        SQL investigation of the quarterly sales drop
Excel/             workbook (zipped) and Task 2 and 3 screenshots
SQL/               staging, dimension, fact and analysis scripts
Power BI/          dashboard file and page screenshots
Powerbi Tables/    CSV exports of the star schema tables (zipped)
Reports/           data modeling, SQL reports and why do sales drop
```

## Notes

- Large files are stored as `.zip` to stay within GitHub's upload limit. Unzip them before use.
- The raw dataset is not included, so the cleaning notebook cannot be rerun from scratch.
- SQL stores profit to two decimals, so its total differs from the Python-filled data by less than $1.
- Some product names still contain extra or non-standard spaces.

## Author

Shrikant
