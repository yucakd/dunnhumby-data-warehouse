/*
===============================================================================
Quality Checks: Silver Layer
===============================================================================
Script Purpose:
    This script performs basic quality checks for data consistency, accuracy,
    and standardization across the 'silver' layer. It includes checks for:
    - Null or duplicate keys.
    - Unwanted spaces and empty strings in text fields.
    - Data standardization and consistency.
    - Invalid ranges and orders.
    - Referential integrity between related tables.
    - Row count reconciliation between bronze and silver.

Usage Notes:
    - Run these checks after loading the Silver layer.
    - Each query states its expectation. Investigate any difference.
    - Queries marked "Expectation: No Results" should return zero rows.
===============================================================================
*/

USE DunnhumbyDataWarehouse;
GO

-- ====================================================================
-- Checking 'silver.campaign_desc'
-- ====================================================================
-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results
SELECT
    campaign_id,
    COUNT(*) AS row_count
FROM silver.campaign_desc
GROUP BY campaign_id
HAVING COUNT(*) > 1 OR campaign_id IS NULL;

-- Check for Unwanted Spaces
-- Expectation: No Results
SELECT
    campaign_type
FROM silver.campaign_desc
WHERE campaign_type != TRIM(campaign_type);

-- Data Standardization & Consistency
-- Expectation: TypeA (5), TypeB (19), TypeC (6)
SELECT
    campaign_type,
    COUNT(*) AS campaign_count
FROM silver.campaign_desc
GROUP BY campaign_type
ORDER BY campaign_type;

-- Check for Invalid Date Orders (End Day < Start Day)
-- Expectation: No Results
SELECT
    campaign_id,
    start_day,
    end_day
FROM silver.campaign_desc
WHERE end_day < start_day;

-- ====================================================================
-- Checking 'silver.campaign_table'
-- ====================================================================
-- Check for NULLs or Duplicates in Composite Key (household_key + campaign_id)
-- Expectation: No Results
SELECT
    household_key,
    campaign_id,
    COUNT(*) AS row_count
FROM silver.campaign_table
GROUP BY household_key, campaign_id
HAVING COUNT(*) > 1 OR household_key IS NULL OR campaign_id IS NULL;

-- Check Campaign Type Consistency with silver.campaign_desc
-- Expectation: No Results
SELECT
    t.household_key,
    t.campaign_id,
    t.campaign_type AS table_type,
    d.campaign_type AS desc_type
FROM silver.campaign_table t
LEFT JOIN silver.campaign_desc d
    ON t.campaign_id = d.campaign_id
WHERE d.campaign_id IS NULL
   OR t.campaign_type != d.campaign_type;

-- Check Households Missing in silver.transaction_data
-- Expectation: No Results
SELECT DISTINCT
    c.household_key
FROM silver.campaign_table c
WHERE NOT EXISTS (
    SELECT 1
    FROM silver.transaction_data t
    WHERE t.household_key = c.household_key
);

-- ====================================================================
-- Checking 'silver.coupon'
-- ====================================================================
-- Check for Duplicates in Composite Key (coupon_upc + product_id + campaign_id)
-- Expectation: No Results (duplicates were removed with DISTINCT)
SELECT
    coupon_upc,
    product_id,
    campaign_id,
    COUNT(*) AS row_count
FROM silver.coupon
GROUP BY coupon_upc, product_id, campaign_id
HAVING COUNT(*) > 1;

-- Check for NULLs
-- Expectation: No Results
SELECT *
FROM silver.coupon
WHERE coupon_upc IS NULL
   OR product_id IS NULL
   OR campaign_id IS NULL;

-- Check coupon_upc for Spaces or Length Other Than 11
-- Expectation: No Results
SELECT
    coupon_upc,
    LEN(coupon_upc) AS upc_length
FROM silver.coupon
WHERE coupon_upc != TRIM(coupon_upc)
   OR LEN(coupon_upc) != 11;

-- Check Products and Campaigns Missing in Parent Tables
-- Expectation: 0 and 0
SELECT
    (SELECT COUNT(DISTINCT c.product_id)
     FROM silver.coupon c
     WHERE NOT EXISTS (SELECT 1 FROM silver.product p WHERE p.product_id = c.product_id)) AS missing_products,
    (SELECT COUNT(DISTINCT c.campaign_id)
     FROM silver.coupon c
     WHERE NOT EXISTS (SELECT 1 FROM silver.campaign_desc d WHERE d.campaign_id = c.campaign_id)) AS missing_campaigns;

-- ====================================================================
-- Checking 'silver.coupon_redempt'
-- ====================================================================
-- Check for NULLs
-- Expectation: No Results
SELECT *
FROM silver.coupon_redempt
WHERE household_key IS NULL
   OR day_no IS NULL
   OR coupon_upc IS NULL
   OR campaign_id IS NULL;

-- Check coupon_upc for Spaces or Length Other Than 11
-- Expectation: No Results
SELECT
    coupon_upc,
    LEN(coupon_upc) AS upc_length
FROM silver.coupon_redempt
WHERE coupon_upc != TRIM(coupon_upc)
   OR LEN(coupon_upc) != 11;

-- Check (coupon_upc + campaign_id) Missing in silver.coupon
-- Expectation: No Results
SELECT DISTINCT
    r.coupon_upc,
    r.campaign_id
FROM silver.coupon_redempt r
WHERE NOT EXISTS (
    SELECT 1
    FROM silver.coupon c
    WHERE c.coupon_upc  = r.coupon_upc
      AND c.campaign_id = r.campaign_id
);

-- Check (household_key + campaign_id) Missing in silver.campaign_table
-- Expectation: No Results
SELECT DISTINCT
    r.household_key,
    r.campaign_id
FROM silver.coupon_redempt r
WHERE NOT EXISTS (
    SELECT 1
    FROM silver.campaign_table t
    WHERE t.household_key = r.household_key
      AND t.campaign_id   = r.campaign_id
);

-- Check Redemptions Outside the Campaign Date Window
-- Expectation: No Results
SELECT
    r.household_key,
    r.day_no,
    r.campaign_id,
    d.start_day,
    d.end_day
FROM silver.coupon_redempt r
JOIN silver.campaign_desc d
    ON r.campaign_id = d.campaign_id
WHERE r.day_no < d.start_day
   OR r.day_no > d.end_day;

-- ====================================================================
-- Checking 'silver.causal_data'
-- ====================================================================
-- Check for NULLs or Duplicates in Composite Key (product_id + store_id + week_no)
-- Expectation: No Results (duplicates were merged during the load)
SELECT
    product_id,
    store_id,
    week_no,
    COUNT(*) AS row_count
FROM silver.causal_data
GROUP BY product_id, store_id, week_no
HAVING COUNT(*) > 1 OR product_id IS NULL OR store_id IS NULL OR week_no IS NULL;

-- Data Standardization & Consistency (display)
-- Expectation: No 'n/a' value (every code should be translated)
SELECT
    display_desc,
    COUNT(*) AS row_count
FROM silver.causal_data
GROUP BY display_desc
ORDER BY display_desc;

-- Data Standardization & Consistency (mailer)
-- Expectation: No 'n/a' value (every code should be translated)
SELECT
    mailer_desc,
    COUNT(*) AS row_count
FROM silver.causal_data
GROUP BY mailer_desc
ORDER BY mailer_desc;

-- ====================================================================
-- Checking 'silver.hh_demographic'
-- ====================================================================
-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results
SELECT
    household_key,
    COUNT(*) AS row_count
FROM silver.hh_demographic
GROUP BY household_key
HAVING COUNT(*) > 1 OR household_key IS NULL;

-- Data Standardization & Consistency
-- Expectation: marital_status only Married, Single, n/a
SELECT DISTINCT marital_status      FROM silver.hh_demographic ORDER BY marital_status;
-- Expectation: no 'Unknown' value left
SELECT DISTINCT homeowner_desc      FROM silver.hh_demographic ORDER BY homeowner_desc;
SELECT DISTINCT hh_comp_desc        FROM silver.hh_demographic ORDER BY hh_comp_desc;
-- Expectation: no 'None/Unknown' value left
SELECT DISTINCT kid_category_desc   FROM silver.hh_demographic ORDER BY kid_category_desc;
SELECT DISTINCT age_desc            FROM silver.hh_demographic ORDER BY age_desc;
SELECT DISTINCT income_desc         FROM silver.hh_demographic ORDER BY income_desc;
SELECT DISTINCT household_size_desc FROM silver.hh_demographic ORDER BY household_size_desc;

-- ====================================================================
-- Checking 'silver.product'
-- ====================================================================
-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results
SELECT
    product_id,
    COUNT(*) AS row_count
FROM silver.product
GROUP BY product_id
HAVING COUNT(*) > 1 OR product_id IS NULL;

-- Check for Unwanted Spaces and Double Spaces
-- Expectation: No Results
SELECT *
FROM silver.product
WHERE department           != TRIM(department)
   OR brand                != TRIM(brand)
   OR commodity_desc       != TRIM(commodity_desc)
   OR sub_commodity_desc   != TRIM(sub_commodity_desc)
   OR curr_size_of_product != TRIM(curr_size_of_product)
   OR commodity_desc       LIKE '%  %'
   OR sub_commodity_desc   LIKE '%  %'
   OR curr_size_of_product LIKE '%  %';

-- Check for Empty Strings (they should be 'n/a')
-- Expectation: No Results
SELECT *
FROM silver.product
WHERE TRIM(department)           = ''
   OR TRIM(brand)                = ''
   OR TRIM(commodity_desc)       = ''
   OR TRIM(sub_commodity_desc)   = ''
   OR TRIM(curr_size_of_product) = '';

-- Check Coupon Carrier Products (empty department became 'n/a')
-- Expectation: 15 rows
SELECT
    COUNT(*) AS coupon_carrier_products
FROM silver.product
WHERE department = 'n/a';

-- Check curr_size_of_product Starting with an Unexpected Symbol
-- Expectation: No Results (allowed starts: digit, letter, '(', '<', '>')
SELECT
    curr_size_of_product,
    COUNT(*) AS row_count
FROM silver.product
WHERE curr_size_of_product NOT LIKE '[0-9A-Za-z(<>]%'
GROUP BY curr_size_of_product;

-- Data Standardization & Consistency
SELECT DISTINCT department FROM silver.product ORDER BY department;
SELECT DISTINCT brand      FROM silver.product ORDER BY brand;

-- ====================================================================
-- Checking 'silver.transaction_data'
-- ====================================================================
-- Check for NULLs in All Columns
-- Expectation: No Results (trans_time NULL would mean a failed TRY_CONVERT)
SELECT *
FROM silver.transaction_data
WHERE household_key     IS NULL
   OR basket_id         IS NULL
   OR day_no            IS NULL
   OR product_id        IS NULL
   OR quantity          IS NULL
   OR sales_value       IS NULL
   OR store_id          IS NULL
   OR retail_disc       IS NULL
   OR trans_time        IS NULL
   OR week_no           IS NULL
   OR coupon_disc       IS NULL
   OR coupon_match_disc IS NULL;

-- Check for Duplicates in Grain (basket_id + product_id)
-- Expectation: No Results
SELECT
    basket_id,
    product_id,
    COUNT(*) AS row_count
FROM silver.transaction_data
GROUP BY basket_id, product_id
HAVING COUNT(*) > 1;

-- Check Baskets with More Than One Household, Day or Store
-- Expectation: No Results
SELECT
    basket_id
FROM silver.transaction_data
GROUP BY basket_id
HAVING COUNT(DISTINCT household_key) > 1
    OR COUNT(DISTINCT day_no)        > 1
    OR COUNT(DISTINCT store_id)      > 1;

-- Check for Negative Quantity or Negative Sales Value
-- Expectation: No Results
SELECT *
FROM silver.transaction_data
WHERE quantity < 0
   OR sales_value < 0;

-- Check Discount Signs (coupon discounts are stored as negative or zero)
-- Expectation: No Results
SELECT *
FROM silver.transaction_data
WHERE coupon_disc > 0
   OR coupon_match_disc > 0;

-- Check Positive retail_disc (informational)
-- Expectation: about 10 rows. Rare, kept as in the source.
SELECT
    COUNT(*) AS positive_retail_disc_rows
FROM silver.transaction_data
WHERE retail_disc > 0;

-- Check week_no Consistency with day_no (a week spans at most 7 days)
-- Expectation: No Results
SELECT
    week_no,
    MIN(day_no) AS first_day,
    MAX(day_no) AS last_day
FROM silver.transaction_data
GROUP BY week_no
HAVING MAX(day_no) - MIN(day_no) > 6;

-- Check Products Missing in silver.product
-- Expectation: 0
SELECT
    COUNT(DISTINCT t.product_id) AS missing_products
FROM silver.transaction_data t
WHERE NOT EXISTS (
    SELECT 1
    FROM silver.product p
    WHERE p.product_id = t.product_id
);

-- ====================================================================
-- Row Count Reconciliation: bronze vs silver
-- ====================================================================
-- Expectation: diff = 0 everywhere, except
--   coupon      = 5164  (duplicate rows removed)
--   causal_data = 15245 (duplicate keys merged)
SELECT table_name, bronze_rows, silver_rows, bronze_rows - silver_rows AS diff
FROM (
    SELECT 'campaign_desc' AS table_name,
           (SELECT COUNT(*) FROM bronze.campaign_desc) AS bronze_rows,
           (SELECT COUNT(*) FROM silver.campaign_desc) AS silver_rows
    UNION ALL SELECT 'campaign_table',
           (SELECT COUNT(*) FROM bronze.campaign_table),
           (SELECT COUNT(*) FROM silver.campaign_table)
    UNION ALL SELECT 'coupon',
           (SELECT COUNT(*) FROM bronze.coupon),
           (SELECT COUNT(*) FROM silver.coupon)
    UNION ALL SELECT 'coupon_redempt',
           (SELECT COUNT(*) FROM bronze.coupon_redempt),
           (SELECT COUNT(*) FROM silver.coupon_redempt)
    UNION ALL SELECT 'causal_data',
           (SELECT COUNT(*) FROM bronze.causal_data),
           (SELECT COUNT(*) FROM silver.causal_data)
    UNION ALL SELECT 'hh_demographic',
           (SELECT COUNT(*) FROM bronze.hh_demographic),
           (SELECT COUNT(*) FROM silver.hh_demographic)
    UNION ALL SELECT 'product',
           (SELECT COUNT(*) FROM bronze.product),
           (SELECT COUNT(*) FROM silver.product)
    UNION ALL SELECT 'transaction_data',
           (SELECT COUNT(*) FROM bronze.transaction_data),
           (SELECT COUNT(*) FROM silver.transaction_data)
) t
ORDER BY table_name;