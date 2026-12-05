-- Walmart Sales Analysis
-- 04: risk KPIs with RAG status
--
-- KPI                  Green      Amber       Red
-- Data quality score   >= 99.5%   98 - 99.5%  < 98%
-- Cash exposure        < 30%      30 - 40%    > 40%
-- Low-rating rate      < 10%      10 - 20%    > 20%
-- Revenue volatility   < 25%      25 - 50%    > 50%

USE walmart_sales;

-- R1. Data quality score: % of invoices with no correction
SELECT ROUND(100 * (1 - SUM(quantity_was_fixed) / COUNT(*)), 1) AS data_quality_score_pct,
       SUM(quantity_was_fixed)                                   AS invoices_corrected,
       CASE WHEN 1 - SUM(quantity_was_fixed) / COUNT(*) >= 0.995 THEN 'Green'
            WHEN 1 - SUM(quantity_was_fixed) / COUNT(*) >= 0.98  THEN 'Amber'
            ELSE 'Red' END                                       AS status
FROM sales;

-- R2. Cash exposure: % of revenue paid in cash
SELECT ROUND(100 * SUM(CASE WHEN payment = 'Cash' THEN total END) / SUM(total), 1) AS cash_exposure_pct,
       CASE WHEN SUM(CASE WHEN payment = 'Cash' THEN total END) / SUM(total) > 0.40 THEN 'Red'
            WHEN SUM(CASE WHEN payment = 'Cash' THEN total END) / SUM(total) > 0.30 THEN 'Amber'
            ELSE 'Green' END                                                         AS status
FROM sales;

-- R3. Low-rating rate: % of invoices rated below 5
SELECT ROUND(100 * AVG(rating < 5), 1) AS low_rating_rate_pct,
       SUM(rating < 5)                 AS low_rated_invoices,
       CASE WHEN AVG(rating < 5) > 0.20 THEN 'Red'
            WHEN AVG(rating < 5) > 0.10 THEN 'Amber'
            ELSE 'Green' END           AS status
FROM sales;

-- R4. Revenue volatility: std dev / average of daily revenue
WITH daily AS (
    SELECT sale_date, SUM(total) AS revenue
    FROM sales
    GROUP BY sale_date
)
SELECT ROUND(AVG(revenue), 0)                              AS avg_daily_revenue,
       ROUND(STDDEV_SAMP(revenue), 0)                      AS std_dev,
       ROUND(100 * STDDEV_SAMP(revenue) / AVG(revenue), 1) AS revenue_volatility_pct,
       CASE WHEN STDDEV_SAMP(revenue) / AVG(revenue) > 0.50 THEN 'Red'
            WHEN STDDEV_SAMP(revenue) / AVG(revenue) > 0.25 THEN 'Amber'
            ELSE 'Green' END                               AS status
FROM daily;

-- R5. Branch risk flags: revenue >10% below average, low-rating rate > 20%, cash share > 40%
WITH b AS (
    SELECT branch, city,
           SUM(total)                                                  AS revenue,
           AVG(rating < 5)                                             AS low_rating_rate,
           SUM(CASE WHEN payment = 'Cash' THEN total END) / SUM(total) AS cash_share
    FROM sales
    GROUP BY branch, city
)
SELECT branch, city,
       ROUND(revenue, 0)                                    AS revenue,
       ROUND(100 * revenue / AVG(revenue) OVER () - 100, 1) AS vs_avg_branch_pct,
       ROUND(100 * low_rating_rate, 1)                      AS low_rating_rate_pct,
       ROUND(100 * cash_share, 1)                           AS cash_share_pct,
       (revenue < 0.9 * AVG(revenue) OVER ())
     + (low_rating_rate > 0.20)
     + (cash_share > 0.40)                                  AS risk_flags
FROM b
ORDER BY risk_flags DESC, revenue;
