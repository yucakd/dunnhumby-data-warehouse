/*
===============================================================================
Quality Checks: Gold Layer
===============================================================================
Script Purpose:
    This script performs quality checks to validate the integrity, consistency,
    and accuracy of the Gold Layer. These checks ensure:
    - Uniqueness of surrogate keys in dimension tables.
    - Referential integrity between fact and dimension tables.
    - No row duplication (fan-out) when fact views join to other tables.

Usage Notes:
    - Every query is expected to return NO results.
    - Investigate and resolve any discrepancies found during the checks.
    - Fact checks can take a few minutes because the views are calculated on the fly.
===============================================================================
*/

USE DunnhumbyDataWarehouse;
GO

-- ====================================================================
-- Checking 'gold.dim_products'
-- ====================================================================
-- Check for uniqueness of product_key in gold.dim_products
-- Expectation: No results
SELECT
    product_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_products
GROUP BY product_key
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.dim_households'
-- ====================================================================
-- Check for uniqueness of household_key in gold.dim_households
-- Expectation: No results
SELECT
    household_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_households
GROUP BY household_key
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.dim_campaigns'
-- ====================================================================
-- Check for uniqueness of campaign_key in gold.dim_campaigns
-- Expectation: No results
SELECT
    campaign_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_campaigns
GROUP BY campaign_key
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.dim_date'
-- ====================================================================
-- Check for uniqueness of day_no in gold.dim_date
-- Expectation: No results
SELECT
    day_no,
    COUNT(*) AS duplicate_count
FROM gold.dim_date
GROUP BY day_no
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.fact_sales'
-- ====================================================================
-- Check the data model connectivity between fact and dimensions
-- Expectation: No results
SELECT TOP 100 f.*
FROM gold.fact_sales f
LEFT JOIN gold.dim_products p
    ON p.product_key = f.product_key
LEFT JOIN gold.dim_households h
    ON h.household_key = f.household_key
LEFT JOIN gold.dim_date d
    ON d.day_no = f.day_no
WHERE p.product_key IS NULL
   OR h.household_key IS NULL
   OR d.day_no IS NULL;

-- Check that the join did not duplicate rows: gold rows must equal silver rows
-- Expectation: No results
SELECT g.gold_rows, s.silver_rows
FROM (SELECT COUNT(*) AS gold_rows   FROM gold.fact_sales)         g
CROSS JOIN (SELECT COUNT(*) AS silver_rows FROM silver.transaction_data) s
WHERE g.gold_rows <> s.silver_rows;

-- ====================================================================
-- Checking 'gold.fact_coupon_redemptions'
-- ====================================================================
-- Check the data model connectivity between fact and dimensions
-- Expectation: No results
SELECT f.*
FROM gold.fact_coupon_redemptions f
LEFT JOIN gold.dim_households h
    ON h.household_key = f.household_key
LEFT JOIN gold.dim_campaigns c
    ON c.campaign_key = f.campaign_key
LEFT JOIN gold.dim_date d
    ON d.day_no = f.day_no
WHERE h.household_key IS NULL
   OR c.campaign_key IS NULL
   OR d.day_no IS NULL;

-- Check that the join did not duplicate rows: gold rows must equal silver rows
-- Expectation: No results
SELECT g.gold_rows, s.silver_rows
FROM (SELECT COUNT(*) AS gold_rows   FROM gold.fact_coupon_redemptions) g
CROSS JOIN (SELECT COUNT(*) AS silver_rows FROM silver.coupon_redempt) s
WHERE g.gold_rows <> s.silver_rows;

-- ====================================================================
-- Checking 'gold.fact_campaign_performance'
-- ====================================================================
-- Check the data model connectivity between fact and dimensions
-- Expectation: No results
SELECT f.*
FROM gold.fact_campaign_performance f
LEFT JOIN gold.dim_households h
    ON h.household_key = f.household_key
LEFT JOIN gold.dim_campaigns c
    ON c.campaign_key = f.campaign_key
WHERE h.household_key IS NULL
   OR c.campaign_key IS NULL;

-- Check that the join did not duplicate rows: one row per household x campaign 
-- Expectation: No results
SELECT g.gold_rows, s.silver_rows
FROM (SELECT COUNT(*) AS gold_rows   FROM gold.fact_campaign_performance) g
CROSS JOIN (SELECT COUNT(*) AS silver_rows FROM silver.campaign_table) s
WHERE g.gold_rows <> s.silver_rows;