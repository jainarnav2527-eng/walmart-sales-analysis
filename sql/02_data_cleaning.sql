-- Walmart Sales Analysis
-- 02: data quality checks on raw_sales, then build the clean table `sales`

USE walmart_sales;

-- duplicate invoice ids
SELECT invoice_id, COUNT(*) AS times
FROM raw_sales
GROUP BY invoice_id
HAVING COUNT(*) > 1;

-- null values
SELECT SUM(branch IS NULL)       AS branch_nulls,
       SUM(city IS NULL)         AS city_nulls,
       SUM(product_line IS NULL) AS product_line_nulls,
       SUM(unit_price IS NULL)   AS price_nulls,
       SUM(quantity IS NULL)     AS quantity_nulls,
       SUM(total IS NULL)        AS total_nulls,
       SUM(rating IS NULL)       AS rating_nulls
FROM raw_sales;

-- blank text values
SELECT COUNT(*) AS blank_rows
FROM raw_sales
WHERE TRIM(branch) = '' OR TRIM(city) = '' OR TRIM(product_line) = ''
   OR TRIM(payment) = '' OR TRIM(customer_type) = '';

-- invalid values
SELECT SUM(quantity <= 0)               AS bad_quantity,
       SUM(unit_price <= 0)             AS bad_price,
       SUM(rating NOT BETWEEN 1 AND 10) AS bad_rating
FROM raw_sales;

-- arithmetic check: cogs = price * qty, vat = 5% of cogs, total = cogs + vat
SELECT invoice_id, unit_price, quantity, cogs, vat, total,
       unit_price * quantity AS expected_cogs
FROM raw_sales
WHERE ABS(unit_price * quantity - cogs) > 0.01
   OR ABS(cogs * 0.05 - vat)            > 0.01
   OR ABS(cogs + vat - total)           > 0.01;
-- 1 row: invoice 102-06-2002 has quantity 14, but cogs and total match quantity 5

-- check the derived columns in the csv
SELECT SUM(day_name   <> DAYNAME(sale_datetime))   AS wrong_day_name,
       SUM(month_name <> MONTHNAME(sale_datetime)) AS wrong_month_name,
       SUM(time_of_day <> CASE WHEN HOUR(sale_time) < 12 THEN 'Morning'
                               WHEN HOUR(sale_time) < 16 THEN 'Afternoon'
                               ELSE 'Evening' END) AS wrong_time_of_day
FROM raw_sales;

-- gross_margin_pct has one value for every row, so it is dropped
-- product_category is also dropped (it compares invoices, not products)
SELECT COUNT(DISTINCT gross_margin_pct) AS distinct_margin_values
FROM raw_sales;

-- date range
SELECT MIN(DATE(sale_datetime))            AS first_day,
       MAX(DATE(sale_datetime))            AS last_day,
       COUNT(DISTINCT DATE(sale_datetime)) AS trading_days
FROM raw_sales;


-- clean table
DROP TABLE IF EXISTS sales;

CREATE TABLE sales (PRIMARY KEY (invoice_id)) AS
SELECT invoice_id,
       TRIM(branch)        AS branch,
       TRIM(city)          AS city,
       TRIM(customer_type) AS customer_type,
       TRIM(gender)        AS gender,
       TRIM(product_name)  AS product_name,
       TRIM(product_line)  AS product_line,
       unit_price,
       CASE WHEN ABS(unit_price * quantity - cogs) > 0.01
            THEN ROUND(cogs / unit_price)
            ELSE quantity
       END                                        AS quantity,
       (ABS(unit_price * quantity - cogs) > 0.01) AS quantity_was_fixed,
       vat,
       total,
       cogs,
       gross_income,
       rating,
       payment,
       DATE(sale_datetime)      AS sale_date,
       sale_time,
       HOUR(sale_time)          AS sale_hour,
       DAYNAME(sale_datetime)   AS day_name,
       DAYOFWEEK(sale_datetime) AS day_number,
       MONTHNAME(sale_datetime) AS month_name,
       MONTH(sale_datetime)     AS month_number,
       CASE WHEN HOUR(sale_time) < 12 THEN 'Morning'
            WHEN HOUR(sale_time) < 16 THEN 'Afternoon'
            ELSE 'Evening' END  AS time_of_day
FROM raw_sales;

-- validate the clean table
SELECT COUNT(*)                                      AS total_rows,
       SUM(quantity_was_fixed)                       AS quantities_fixed,
       SUM(ABS(unit_price * quantity - cogs) > 0.01) AS rows_still_wrong,
       IF(COUNT(*) = 1000
          AND SUM(ABS(unit_price * quantity - cogs) > 0.01) = 0, 'PASS', 'FAIL') AS status
FROM sales;
