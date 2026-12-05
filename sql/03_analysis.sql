-- Walmart Sales Analysis
-- 03: business questions

USE walmart_sales;


-- ===== Overview =====

-- Q1. Headline KPIs
SELECT COUNT(*)                    AS total_invoices,
       ROUND(SUM(total), 2)        AS total_revenue,
       SUM(quantity)               AS units_sold,
       ROUND(AVG(total), 2)        AS avg_bill,
       ROUND(SUM(gross_income), 2) AS gross_income,
       ROUND(AVG(rating), 2)       AS avg_rating
FROM sales;

-- Q2. Branches in each city
SELECT city,
       COUNT(DISTINCT branch)                        AS branches,
       GROUP_CONCAT(DISTINCT branch ORDER BY branch) AS branch_names
FROM sales
GROUP BY city
ORDER BY city;


-- ===== Products =====

-- Q3. Revenue, units and rating by product line
SELECT product_line,
       COUNT(*)              AS invoices,
       SUM(quantity)         AS units_sold,
       ROUND(SUM(total), 2)  AS revenue,
       ROUND(AVG(rating), 2) AS avg_rating
FROM sales
GROUP BY product_line
ORDER BY revenue DESC;

-- Q4. Top 10 products by revenue
SELECT product_name,
       product_line,
       SUM(quantity)        AS units_sold,
       ROUND(SUM(total), 2) AS revenue
FROM sales
GROUP BY product_name, product_line
ORDER BY revenue DESC
LIMIT 10;

-- Q5. Product lines above / below the average line revenue
WITH line_revenue AS (
    SELECT product_line, SUM(total) AS revenue
    FROM sales
    GROUP BY product_line
)
SELECT product_line,
       ROUND(revenue, 2)              AS revenue,
       ROUND(AVG(revenue) OVER (), 2) AS avg_line_revenue,
       IF(revenue > AVG(revenue) OVER (), 'Above average', 'Below average') AS performance
FROM line_revenue
ORDER BY revenue DESC;

-- Q6. Product line popularity by gender
SELECT gender, product_line, COUNT(*) AS invoices
FROM sales
GROUP BY gender, product_line
ORDER BY gender, invoices DESC;


-- ===== Time =====

-- Q7. Revenue by month
SELECT month_number, month_name,
       COUNT(*)             AS invoices,
       ROUND(SUM(total), 2) AS revenue
FROM sales
GROUP BY month_number, month_name
ORDER BY month_number;

-- Q8. Revenue by day of week
SELECT day_number, day_name,
       COUNT(*)             AS invoices,
       ROUND(SUM(total), 2) AS revenue,
       ROUND(AVG(total), 2) AS avg_bill
FROM sales
GROUP BY day_number, day_name
ORDER BY revenue DESC;

-- Q9. Sales by time of day
SELECT time_of_day,
       COUNT(*)              AS invoices,
       ROUND(SUM(total), 2)  AS revenue,
       ROUND(AVG(rating), 2) AS avg_rating
FROM sales
GROUP BY time_of_day
ORDER BY invoices DESC;

-- Q10. Sales by hour
SELECT sale_hour,
       COUNT(*)             AS invoices,
       ROUND(SUM(total), 2) AS revenue
FROM sales
GROUP BY sale_hour
ORDER BY sale_hour;

-- Q11. Weekday sales by time of day
SELECT day_name, time_of_day, COUNT(*) AS invoices
FROM sales
WHERE day_name NOT IN ('Saturday', 'Sunday')
GROUP BY day_number, day_name, time_of_day
ORDER BY day_number, FIELD(time_of_day, 'Morning', 'Afternoon', 'Evening');


-- ===== Cities and branches =====

-- Q12. Revenue and share of total by city
SELECT city,
       ROUND(SUM(total), 2)                                 AS revenue,
       ROUND(100 * SUM(total) / SUM(SUM(total)) OVER (), 1) AS revenue_share_pct
FROM sales
GROUP BY city
ORDER BY revenue DESC;

-- Q13. Branches selling more units than the average branch
WITH branch_units AS (
    SELECT branch, city, SUM(quantity) AS units_sold
    FROM sales
    GROUP BY branch, city
)
SELECT branch, city, units_sold,
       ROUND(AVG(units_sold) OVER (), 1) AS avg_branch_units
FROM branch_units
WHERE units_sold > (SELECT AVG(units_sold) FROM branch_units)
ORDER BY units_sold DESC;

-- Q14. Payment methods
SELECT payment,
       COUNT(*)             AS invoices,
       ROUND(SUM(total), 2) AS revenue,
       ROUND(AVG(total), 2) AS avg_bill
FROM sales
GROUP BY payment
ORDER BY invoices DESC;


-- ===== Customers =====

-- Q15. Customer types
SELECT customer_type,
       COUNT(*)              AS invoices,
       ROUND(SUM(total), 2)  AS revenue,
       ROUND(AVG(total), 2)  AS avg_bill,
       ROUND(AVG(rating), 2) AS avg_rating
FROM sales
GROUP BY customer_type
ORDER BY revenue DESC;

-- Q16. Gender split
SELECT gender,
       COUNT(*)             AS invoices,
       ROUND(SUM(total), 2) AS revenue,
       ROUND(AVG(total), 2) AS avg_bill
FROM sales
GROUP BY gender;

-- Q17. Gender split by branch
SELECT branch, gender, COUNT(*) AS invoices
FROM sales
GROUP BY branch, gender
ORDER BY branch, gender;

-- Q18. Average rating by branch and time of day
SELECT branch, time_of_day, ROUND(AVG(rating), 2) AS avg_rating
FROM sales
GROUP BY branch, time_of_day
ORDER BY branch, avg_rating DESC;


-- ===== Window functions =====

-- Q19. Product rank by revenue within each city
SELECT city, product_name,
       ROUND(SUM(total), 2) AS revenue,
       RANK() OVER (PARTITION BY city ORDER BY SUM(total) DESC) AS rank_in_city
FROM sales
GROUP BY city, product_name
ORDER BY city, rank_in_city;

-- Q20. Top 3 products per branch
WITH ranked AS (
    SELECT branch, product_name,
           ROUND(SUM(total), 2) AS revenue,
           DENSE_RANK() OVER (PARTITION BY branch ORDER BY SUM(total) DESC) AS rnk
    FROM sales
    GROUP BY branch, product_name
)
SELECT branch, rnk, product_name, revenue
FROM ranked
WHERE rnk <= 3
ORDER BY branch, rnk;

-- Q21. Pareto: cumulative share of revenue by product
WITH product_revenue AS (
    SELECT product_name, SUM(total) AS revenue
    FROM sales
    GROUP BY product_name
)
SELECT ROW_NUMBER() OVER (ORDER BY revenue DESC) AS product_rank,
       product_name,
       ROUND(revenue, 2) AS revenue,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC)
                 / SUM(revenue) OVER (), 1)      AS cumulative_pct
FROM product_revenue
ORDER BY revenue DESC;

-- Q22. Daily revenue with 7-day moving average
WITH daily AS (
    SELECT sale_date, SUM(total) AS revenue
    FROM sales
    GROUP BY sale_date
)
SELECT sale_date,
       ROUND(revenue, 2) AS revenue,
       ROUND(AVG(revenue) OVER (ORDER BY sale_date
                                ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS moving_avg_7d
FROM daily
ORDER BY sale_date;

-- Q23. Week-over-week revenue growth
-- first and last weeks are partial
WITH weekly AS (
    SELECT YEARWEEK(sale_date, 1) AS year_week,
           MIN(sale_date)         AS week_start,
           SUM(total)             AS revenue
    FROM sales
    GROUP BY YEARWEEK(sale_date, 1)
)
SELECT week_start,
       ROUND(revenue, 2)                                      AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY year_week), 2)       AS prev_week,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY year_week))
                 / LAG(revenue) OVER (ORDER BY year_week), 1) AS wow_growth_pct
FROM weekly
ORDER BY year_week;

-- Q24. Branch share of city revenue
SELECT city, branch,
       ROUND(SUM(total), 2) AS revenue,
       ROUND(100 * SUM(total) / SUM(SUM(total)) OVER (PARTITION BY city), 1) AS share_of_city_pct
FROM sales
GROUP BY city, branch
ORDER BY city, revenue DESC;

-- Q25. Large baskets (more than 2x the average bill) by product line
WITH bills AS (
    SELECT invoice_id, product_line, total,
           AVG(total) OVER () AS avg_bill
    FROM sales
)
SELECT product_line,
       COUNT(*)                AS big_baskets,
       ROUND(MIN(avg_bill), 2) AS avg_bill,
       ROUND(AVG(total), 2)    AS avg_big_basket
FROM bills
WHERE total > 2 * avg_bill
GROUP BY product_line
ORDER BY big_baskets DESC;
