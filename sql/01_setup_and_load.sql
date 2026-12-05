-- Walmart Sales Analysis
-- 01: create database and table, load the CSV

CREATE DATABASE IF NOT EXISTS walmart_sales;
USE walmart_sales;

DROP TABLE IF EXISTS raw_sales;

CREATE TABLE raw_sales (
    invoice_id       VARCHAR(15)   NOT NULL,
    branch           VARCHAR(30)   NOT NULL,
    city             VARCHAR(30)   NOT NULL,
    customer_type    VARCHAR(10)   NOT NULL,
    gender           VARCHAR(10)   NOT NULL,
    product_name     VARCHAR(50)   NOT NULL,
    product_line     VARCHAR(50)   NOT NULL,
    unit_price       DECIMAL(10,2) NOT NULL,
    quantity         INT           NOT NULL,
    vat              DECIMAL(12,4) NOT NULL,
    total            DECIMAL(12,4) NOT NULL,
    sale_datetime    DATETIME      NOT NULL,
    sale_time        TIME          NOT NULL,
    payment          VARCHAR(20)   NOT NULL,
    cogs             DECIMAL(12,2) NOT NULL,
    gross_margin_pct DECIMAL(12,9),
    gross_income     DECIMAL(12,4),
    rating           DECIMAL(3,1),
    time_of_day      VARCHAR(10),
    day_name         VARCHAR(10),
    month_name       VARCHAR(10),
    product_category VARCHAR(5),
    PRIMARY KEY (invoice_id)
);

SET GLOBAL local_infile = 1;

-- update the path to where the CSV is saved
LOAD DATA LOCAL INFILE '/Users/arnavjain/Desktop/walmart-sales-analysis/data/walmart_sales.csv'
INTO TABLE raw_sales
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

SELECT @@warning_count AS load_warnings;

-- row count check (expected 1000)
SELECT COUNT(*) AS rows_loaded,
       IF(COUNT(*) = 1000, 'PASS', 'FAIL') AS status
FROM raw_sales;
