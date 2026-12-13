/*
===============================================================================
DDL Script: Create Gold Views
===============================================================================
Script Purpose:
    This script creates views for the Gold layer in the data warehouse.
    The Gold layer represents the final dimension and fact tables (Star Schema).

    Each view performs transformations and combines data from the Silver layer
    to produce a clean, enriched, and business-ready dataset.

Objects:
    gold.dim_products              -- What?  One row per product
    gold.dim_households            -- Who?   One row per household
    gold.dim_campaigns             -- Which campaign? One row per campaign
    gold.fact_sales                -- One row per basket line (basket x product)
    gold.fact_campaign_performance -- One row per household x campaign received

Usage:
    - These views can be queried directly for analytics and reporting.
    - Run the whole script; views are dropped and re-created in dependency order.

Notes:
    - Sales analysis: filter fact_sales with is_sale = 1 (quantity > 0).
      Rows with quantity = 0 are coupon carrier records and are kept on purpose,
      because they carry about 24% of the total coupon discount.
    - Do NOT sum fact_campaign_performance.sales_during across campaigns:
      a household can receive overlapping campaigns, so the same sale is counted
      once per campaign. Use fact_sales for total sales.
===============================================================================
*/

USE DunnhumbyDataWarehouse;
GO

-- =============================================================================
-- Schema
-- =============================================================================
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'gold')
    EXEC('CREATE SCHEMA gold');
GO

-- =============================================================================
-- Preparation: indexes on Silver tables (skipped if they already exist)
-- =============================================================================

-- Unique index on causal_data so the fact_sales join is fast and never duplicates rows
-- Note: this fails if duplicate keys exist, which also validates uniqueness. May take a few minutes.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'ix_silver_causal_data'
      AND object_id = OBJECT_ID('silver.causal_data')
)
    CREATE UNIQUE CLUSTERED INDEX ix_silver_causal_data
        ON silver.causal_data (product_id, store_id, week_no);
GO

-- Index to speed up per-household, per-day sales aggregation
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'ix_silver_transaction_hh_day'
      AND object_id = OBJECT_ID('silver.transaction_data')
)
    CREATE NONCLUSTERED INDEX ix_silver_transaction_hh_day
        ON silver.transaction_data (household_key, day_no)
        INCLUDE (basket_id, sales_value);
GO

-- =============================================================================
-- Create Dimension: gold.dim_products
-- =============================================================================
IF OBJECT_ID('gold.dim_products', 'V') IS NOT NULL
    DROP VIEW gold.dim_products;
GO

CREATE VIEW gold.dim_products AS
SELECT
    ROW_NUMBER() OVER (ORDER BY p.product_id) AS product_key,  -- Surrogate key
    p.product_id                              AS product_id,
    p.manufacturer                            AS manufacturer,
    p.department                              AS department,
    p.brand                                   AS brand,
    p.commodity_desc                          AS commodity,
    p.sub_commodity_desc                      AS sub_commodity,
    p.curr_size_of_product                    AS package_size,
    CASE
        WHEN p.department = 'n/a' THEN 1      -- Coupon carrier products (no real sale)
        ELSE 0
    END                                       AS is_coupon_adjustment,
    CASE
        WHEN p.department IN ('KIOSK-GAS', 'MISC SALES TRAN') THEN 1  -- Fuel and misc transactions
        ELSE 0
    END                                       AS is_non_merchandise
FROM silver.product p;
GO

-- =============================================================================
-- Create Dimension: gold.dim_households
-- =============================================================================
IF OBJECT_ID('gold.dim_households', 'V') IS NOT NULL
    DROP VIEW gold.dim_households;
GO

CREATE VIEW gold.dim_households AS
SELECT
    ROW_NUMBER() OVER (ORDER BY h.household_key)     AS household_key,   -- Surrogate key
    h.household_key                                  AS household_id,
    COALESCE(d.age_desc, 'n/a')                      AS age_group,
    COALESCE(d.marital_status, 'n/a')                AS marital_status,
    COALESCE(d.income_desc, 'n/a')                   AS income_range,
    COALESCE(d.homeowner_desc, 'n/a')                AS homeowner_status,
    COALESCE(d.hh_comp_desc, 'n/a')                  AS household_composition,
    COALESCE(d.household_size_desc, 'n/a')           AS household_size,
    COALESCE(d.kid_category_desc, 'n/a')             AS kid_category,
    CASE
        WHEN d.kid_category_desc IN ('1', '2', '3+') THEN 'Has Kids'
        WHEN d.hh_comp_desc LIKE '%No Kids%'          THEN 'No Kids'
        ELSE 'n/a'
    END                                              AS has_kids,
    CASE WHEN d.household_key IS NOT NULL THEN 'Yes' ELSE 'No' END AS has_demographics
FROM (SELECT DISTINCT household_key FROM silver.transaction_data) h  -- All 2,500 households
LEFT JOIN silver.hh_demographic d                                    -- Demographics exist for 801 only
    ON h.household_key = d.household_key;
GO

-- =============================================================================
-- Create Dimension: gold.dim_campaigns
-- =============================================================================
IF OBJECT_ID('gold.dim_campaigns', 'V') IS NOT NULL
    DROP VIEW gold.dim_campaigns;
GO

CREATE VIEW gold.dim_campaigns AS
SELECT
    ROW_NUMBER() OVER (ORDER BY cd.campaign_id)  AS campaign_key,   -- Surrogate key
    cd.campaign_id                               AS campaign_id,
    cd.campaign_type                             AS campaign_type,
    cd.start_day                                 AS start_day,
    cd.end_day                                   AS end_day,
    cd.end_day - cd.start_day + 1                AS duration_days,
    COALESCE(c.coupons_available, 0)             AS coupons_available,  -- TypeA: size of the coupon pool
    COALESCE(c.products_covered, 0)              AS products_covered
FROM silver.campaign_desc cd
LEFT JOIN (
    SELECT
        campaign_id,
        COUNT(DISTINCT coupon_upc) AS coupons_available,
        COUNT(DISTINCT product_id) AS products_covered
    FROM silver.coupon
    GROUP BY campaign_id
) c
    ON cd.campaign_id = c.campaign_id;
GO

-- =============================================================================
-- Create Fact Table: gold.fact_sales
-- Grain: one row per basket line (basket_id x product_id)
-- =============================================================================
IF OBJECT_ID('gold.fact_sales', 'V') IS NOT NULL
    DROP VIEW gold.fact_sales;
GO

CREATE VIEW gold.fact_sales AS
SELECT
    t.basket_id                                              AS basket_id,        -- Degenerate dimension
    pr.product_key                                           AS product_key,
    hh.household_key                                         AS household_key,
    t.store_id                                               AS store_id,         -- Degenerate dimension
    t.day_no                                                 AS day_no,
    t.week_no                                                AS week_no,
    t.trans_time                                             AS trans_time,
    t.quantity                                               AS quantity,
    t.sales_value                                            AS sales_value,
    t.retail_disc                                            AS retail_disc,
    t.coupon_disc                                            AS coupon_disc,
    t.coupon_match_disc                                      AS coupon_match_disc,
    CASE WHEN t.quantity > 0      THEN 1 ELSE 0 END          AS is_sale,
    CASE WHEN t.coupon_disc <> 0  THEN 1 ELSE 0 END          AS is_coupon_used,
    (t.sales_value - (t.retail_disc + t.coupon_match_disc))
        / NULLIF(t.quantity, 0)                              AS regular_unit_price, -- Before loyalty discount
    (t.sales_value - t.coupon_match_disc)
        / NULLIF(t.quantity, 0)                              AS loyalty_unit_price, -- After loyalty discount
    COALESCE(c.display_desc, 'No Promotion Record')          AS display_desc,
    COALESCE(c.mailer_desc,  'No Promotion Record')          AS mailer_desc
FROM silver.transaction_data t
LEFT JOIN gold.dim_products pr
    ON t.product_id = pr.product_id
LEFT JOIN gold.dim_households hh
    ON t.household_key = hh.household_id
LEFT JOIN silver.causal_data c
    ON  t.product_id = c.product_id
    AND t.store_id   = c.store_id
    AND t.week_no    = c.week_no;
GO

-- =============================================================================
-- Create Fact Table: gold.fact_campaign_performance
-- Grain: one row per household x campaign received
-- "Before" period = same number of days as the campaign, ending the day before it starts
-- =============================================================================
IF OBJECT_ID('gold.fact_campaign_performance', 'V') IS NOT NULL
    DROP VIEW gold.fact_campaign_performance;
GO

CREATE VIEW gold.fact_campaign_performance AS
SELECT
    hh.household_key                                            AS household_key,
    cm.campaign_key                                             AS campaign_key,
    COALESCE(r.coupons_redeemed, 0)                             AS coupons_redeemed,
    COALESCE(r.distinct_coupons_redeemed, 0)                    AS distinct_coupons_redeemed,
    CASE WHEN r.coupons_redeemed > 0 THEN 1 ELSE 0 END          AS is_redeemer,
    COALESCE(SUM(CASE WHEN t.day_no BETWEEN cm.start_day AND cm.end_day
                      THEN t.sales_value END), 0)               AS sales_during,
    COUNT(DISTINCT CASE WHEN t.day_no BETWEEN cm.start_day AND cm.end_day
                        THEN t.basket_id END)                   AS baskets_during,
    COALESCE(SUM(CASE WHEN t.day_no < cm.start_day
                      THEN t.sales_value END), 0)               AS sales_before,
    COUNT(DISTINCT CASE WHEN t.day_no < cm.start_day
                        THEN t.basket_id END)                   AS baskets_before,
    CASE WHEN cm.end_day <= (SELECT MAX(day_no) FROM silver.transaction_data)
         THEN 1 ELSE 0 END                                      AS has_full_campaign_window  -- 0 = campaign ends after the data ends
FROM silver.campaign_table ct
JOIN gold.dim_campaigns cm
    ON ct.campaign_id = cm.campaign_id
JOIN gold.dim_households hh
    ON ct.household_key = hh.household_id
LEFT JOIN (
    SELECT
        household_key,
        campaign_id,
        COUNT(*)                   AS coupons_redeemed,
        COUNT(DISTINCT coupon_upc) AS distinct_coupons_redeemed
    FROM silver.coupon_redempt
    GROUP BY household_key, campaign_id
) r
    ON  ct.household_key = r.household_key
    AND ct.campaign_id   = r.campaign_id
LEFT JOIN silver.transaction_data t
    ON  t.household_key = ct.household_key
    AND t.day_no BETWEEN cm.start_day - cm.duration_days AND cm.end_day
GROUP BY
    hh.household_key, cm.campaign_key,
    cm.start_day, cm.end_day, cm.duration_days,
    r.coupons_redeemed, r.distinct_coupons_redeemed;
GO


-- =============================================================================
-- Create Dimension: gold.dim_date
-- Grain: one row per study day (no calendar date exists in the source)
-- =============================================================================
IF OBJECT_ID('gold.dim_date', 'V') IS NOT NULL
    DROP VIEW gold.dim_date;
GO

CREATE VIEW gold.dim_date AS
SELECT
    d.day_no                          AS day_no,       -- Natural key (doğal anahtar)
    d.week_no                         AS week_no,      -- Week as given in the source (kaynaktaki hafta numarası)
    (m.study_month - 1) / 12 + 1      AS study_year,   -- Approximate: year 1 = first 365 days (yaklaşık: 1. yıl = ilk 365 gün)
    m.study_month                     AS study_month   -- Approximate: 365/12-day blocks (yaklaşık: 365/12 günlük bloklar)
FROM (
    SELECT day_no, MIN(week_no) AS week_no
    FROM silver.transaction_data
    GROUP BY day_no
) d
CROSS APPLY (
    SELECT (d.day_no - 1) * 12 / 365 + 1 AS study_month
) m;
GO

-- =============================================================================
-- Create Fact Table: gold.fact_coupon_redemptions
-- Grain: one row per coupon redemption (household x day x coupon x campaign
-- =============================================================================
IF OBJECT_ID('gold.fact_coupon_redemptions', 'V') IS NOT NULL
    DROP VIEW gold.fact_coupon_redemptions;
GO

CREATE VIEW gold.fact_coupon_redemptions AS
SELECT
    hh.household_key                 AS household_key,
    cm.campaign_key                  AS campaign_key,
    r.day_no                         AS day_no,
    r.coupon_upc                     AS coupon_upc,         -- Degenerate dimension (dejenere boyut)
    COALESCE(cp.products_covered, 0) AS products_covered    -- Number of products the coupon is valid for (kuponun geçerli olduğu ürün sayısı)
FROM silver.coupon_redempt r
LEFT JOIN gold.dim_households hh
    ON r.household_key = hh.household_id
LEFT JOIN gold.dim_campaigns cm
    ON r.campaign_id = cm.campaign_id
LEFT JOIN (
    SELECT
        coupon_upc,
        campaign_id,
        COUNT(DISTINCT product_id) AS products_covered
    FROM silver.coupon
    GROUP BY coupon_upc, campaign_id
) cp
    ON  r.coupon_upc  = cp.coupon_upc
    AND r.campaign_id = cp.campaign_id;
GO