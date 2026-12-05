# Walmart Sales Analysis — SQL + Tableau

End-to-end retail sales analysis: raw CSV → data-quality checks and cleaning in **MySQL** → 25 business questions answered with SQL → an interactive **Tableau** dashboard.

**Live dashboard:** [View on Tableau Public](https://public.tableau.com/app/profile/arnav.jain3470/viz/WalmartSalesAnalysis_17964088342160/WalmartSalesDashboard)

![Dashboard](images/dashboard.png)

---

## Business problem

A supermarket chain with **15 branches in 5 Indian cities** wants to understand what drives its sales: which products, cities, days and hours bring in revenue, who its customers are, and where it can act to grow.

## Dataset

| | |
|---|---|
| Rows | 1,000 invoices (one row = one sale) |
| Period | 1 Jan – 30 Mar 2019 (89 trading days) |
| Coverage | 15 branches · 5 cities (Bangalore, Delhi, Hyderabad, Mumbai, Pune) · 6 product lines · 30 products |
| Key fields | branch, city, customer type, gender, product, unit price, quantity, VAT, total, date, time, payment method, rating |

> Note: this is a sample retail dataset used for learning (adapted from the Kaggle *Supermarket Sales* dataset). It is not official Walmart data.

## Tools

- **MySQL 8** (MySQL Workbench): loading, data-quality checks, cleaning, analysis
- **Tableau Public**: interactive dashboard
- SQL techniques: `CREATE TABLE … AS SELECT`, `LOAD DATA`, CTEs, `GROUP BY` / `HAVING`, `CASE`, window functions (`RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`, running totals, moving averages, `SUM(...) OVER (PARTITION BY …)`)

## Project structure

```
walmart-sales-analysis/
├── data/
│   └── walmart_sales.csv            # raw data (1,000 rows)
├── sql/
│   ├── 01_setup_and_load.sql        # create database + table, load CSV, row-count check
│   ├── 02_data_cleaning.sql         # 8 data-quality checks + clean table `sales`
│   ├── 03_analysis.sql              # 25 business questions (basic → window functions)
│   └── 04_risk_kpis.sql             # 4 risk & control KPIs with limits and RAG status
├── tableau/
│   ├── walmart_sales_clean.csv      # clean table exported for Tableau
│   └── Walmart Sales Analysis.twb   # Tableau workbook
├── images/
│   └── dashboard.png
└── README.md
```

## Workflow

**1. Load** (`01_setup_and_load.sql`): creates the `raw_sales` table with proper types (`DECIMAL` for money, `DATETIME`, a primary key on `invoice_id`), loads the CSV, and checks that all 1,000 rows arrived with 0 warnings.

**2. Check and clean** (`02_data_cleaning.sql`): eight data-quality checks on the raw table, then a clean `sales` table. The raw table is never modified.

| Check | Result | Action |
|---|---|---|
| Duplicate invoice IDs | 0 | — |
| Missing values / blank text | 0 | — |
| Impossible values (qty ≤ 0, price ≤ 0, rating outside 1–10) | 0 | — |
| Do the numbers add up? (`cogs = price × qty`, `vat = 5%`, `total = cogs + vat`) | **1 row fails** | Invoice `102-06-2002` had quantity **14**, but its cost and total only work for **5**. Quantity corrected and flagged (`quantity_was_fixed = 1`) |
| Pre-calculated columns (day, month, time of day) correct? | 0 errors | Recalculated in SQL anyway |
| Useless columns | `gross_margin_pct` is identical on every row; `product_category` compares single invoices, not products | Dropped |

**3. Analyse** (`03_analysis.sql`): 25 questions in 6 sections: overview, products, time, cities and branches, customers, and advanced window functions (rank within city, top 3 per branch, Pareto, 7-day moving average, week-over-week growth).

**4. Risk & control KPIs** (`04_risk_kpis.sql`): four indicators, each with a limit and a Red / Amber / Green status, the way risk teams report them. The same formulas are Tableau calculated fields, so the dashboard and the SQL always agree.

| Risk KPI | What it measures | Limit | Result | Status |
|---|---|---|---|---|
| Cash exposure | % of revenue paid in cash (handling and theft risk) | under 30% | **34.7%** | Watch |
| Low-rating rate | % of invoices rated below 5/10 (customer dissatisfaction) | under 10% | **15.3%** | Watch |
| Revenue volatility | Daily revenue swing: std. deviation ÷ average (coefficient of variation) | under 25% | **42.1%** | Watch |
| Data quality score | % of invoices that passed every check without correction | 99.5% or above | **99.9%** | Within limit |

A branch-level view in the same file flags **Hinjawadi (Pune)** as the highest-risk branch: revenue 17% below the branch average and 45% of revenue in cash.

**5. Visualise** (Tableau): one page with sales KPI cards, a row of colour-coded risk tiles, revenue by product line and city (leader highlighted), a weekly trend with an average line, and a day × hour heatmap. City, Customer Type and Month filters apply to every chart, including the risk tiles.

## Key insights

| # | Finding | Evidence |
|---|---|---|
| 1 | **Revenue is spread evenly, with no single product, line or city dominating.** It takes **23 of 30 products** to reach 80% of revenue (no 80/20 rule here). Product lines are within 14% of each other, and every city holds 19–21% of revenue. | Q3, Q12, Q21 |
| 2 | **Evenings are the busiest time of day:** 43% of invoices happen after 4 PM, and **7 PM is the peak hour** (113 invoices). Mornings bring only 19%. | Q9, Q10 |
| 3 | **Saturday is the strongest day** (₹56.1K revenue, highest average bill ₹342). **Monday is the weakest** (₹37.9K, average bill ₹303). | Q8 |
| 4 | **Health and beauty is the only product line below average** (₹49.2K vs a ₹53.8K line average), even though male customers buy it more than any other line. | Q5, Q6 |
| 5 | **Female customers spend about 8% more per bill** (₹335 vs ₹311) with an almost identical number of invoices (501 vs 499). | Q16 |
| 6 | Customer types and payment methods are evenly split (Elite, Basic and Prime each ~33%; e-wallet, cash and card each 31–35%), so no single segment carries the business. | Q14, Q15 |

| 7 | **Three of four risk KPIs are on Watch.** A third of revenue is cash, 15% of customers rate below 5, and daily revenue swings by 42%. Filtered to Pune, volatility reaches 72% (Breach). | 04 R1–R5 |

## Recommendations

1. **Staff for the evening peak**: schedule more counter staff from 4 PM to 8 PM, especially around 7 PM.
2. **Lift mornings and Mondays**: try morning-only or Monday offers to move demand into the quietest slots.
3. **Review Health and beauty**: check pricing and range, since it's the one line below average.
4. **Focus promotions on Saturdays**: it's already the highest-spend day, so it's the best day for bundles and upselling.
5. **Reduce cash exposure**: nudge customers toward card and e-wallet (small digital-payment offers), starting with the branches above 40% cash (Hinjawadi, Bandra, Connaught Place).
6. **Follow up low ratings**: Koramangala (25%) and Gachibowli (23%) have the highest share of ratings below 5, so review service there first.

## Limitations

- Only **3 months** of data (Jan–Mar 2019), so seasonal or yearly trends can't be measured.
- One invoice had to be corrected. The fix is documented and flagged in the data.
- No customer IDs, so repeat purchases and customer lifetime value can't be analysed.

## How to run

1. Install MySQL 8 and allow local file loading (in MySQL Workbench: connection → Advanced → `OPT_LOCAL_INFILE=1`).
2. In `sql/01_setup_and_load.sql`, update the CSV path to where you saved `data/walmart_sales.csv`.
3. Run the SQL files in order: `01` → `02` → `03` → `04`.
4. Open `tableau/Walmart Sales Analysis.twb` in Tableau, or view the live dashboard on Tableau Public.
