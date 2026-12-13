-- campaign_desc | Check duplicate or NULL PK values 
-- CLEAN
SELECT 
    CAMPAIGN, 
    COUNT(*) AS total_duplıcate
FROM bronze.campaign_desc
GROUP BY CAMPAIGN
HAVING COUNT(*) > 1 OR CAMPAIGN IS NULL;

-- campaign_desc | Check NULL values in all columns
-- CLEAN
SELECT
    SUM(CASE WHEN DESCRIPTION IS NULL THEN 1 ELSE 0 END) AS null_description,
    SUM(CASE WHEN START_DAY   IS NULL THEN 1 ELSE 0 END) AS null_start_day,
    SUM(CASE WHEN END_DAY     IS NULL THEN 1 ELSE 0 END) AS null_end_day
FROM bronze.campaign_desc;

-- campaign_desc | Check leading/trailing spaces in DESCRIPTION 
-- CLEAN
SELECT 
    DESCRIPTION
FROM bronze.campaign_desc
WHERE DESCRIPTION != TRIM(DESCRIPTION);

-- campaign_desc | Check distinct values in DESCRIPTION 
SELECT 
    DESCRIPTION,
    COUNT(*) AS campaign_count
FROM bronze.campaign_desc
GROUP BY DESCRIPTION
ORDER BY DESCRIPTION;

-- campaign_desc | Check campaigns where END_DAY is before START_DAY 
-- CLEAN
SELECT 
    CAMPAIGN, 
    START_DAY, 
    END_DAY
FROM bronze.campaign_desc
WHERE END_DAY < START_DAY;


-- campaign_desc | Compare campaign day range with transaction day range 
SELECT
    (SELECT MIN(START_DAY) FROM bronze.campaign_desc)  AS campaign_min_day,
    (SELECT MAX(END_DAY)   FROM bronze.campaign_desc)  AS campaign_max_day,
    (SELECT MIN(DAY)       FROM bronze.transaction_data) AS transaction_min_day,
    (SELECT MAX(DAY)       FROM bronze.transaction_data) AS transaction_max_day;


-- campaign_table | Check duplicate or NULL composite key (household_key + CAMPAIGN) 
-- CLEAN
SELECT 
    household_key, 
    CAMPAIGN, 
    COUNT(*) AS row_count
FROM bronze.campaign_table
GROUP BY 
    household_key, 
    CAMPAIGN
HAVING COUNT(*) > 1 OR household_key IS NULL OR CAMPAIGN IS NULL;

-- campaign_table | Check NULL values in all columns 
-- CLEAN
SELECT
    SUM(CASE WHEN DESCRIPTION   IS NULL THEN 1 ELSE 0 END) AS null_description,
    SUM(CASE WHEN household_key IS NULL THEN 1 ELSE 0 END) AS null_household_key,
    SUM(CASE WHEN CAMPAIGN      IS NULL THEN 1 ELSE 0 END) AS null_campaign
FROM bronze.campaign_table;

-- campaign_table | Check distinct values in DESCRIPTION 
SELECT 
    DESCRIPTION, 
    COUNT(*) AS row_count
FROM bronze.campaign_table
GROUP BY DESCRIPTION
ORDER BY DESCRIPTION;


-- campaign_table | Check rows where DESCRIPTION differs from campaign_desc 
-- CLEAN
SELECT 
    t.household_key, 
    t.CAMPAIGN, 
    t.DESCRIPTION AS table_type, 
    d.DESCRIPTION AS desc_type
FROM bronze.campaign_table t
LEFT JOIN bronze.campaign_desc d
    ON t.CAMPAIGN = d.CAMPAIGN
WHERE d.CAMPAIGN IS NULL
   OR t.DESCRIPTION != d.DESCRIPTION;

-- campaign_table | Check household_key values missing in transaction_data 
-- CLEAN
SELECT DISTINCT c.household_key
FROM bronze.campaign_table c
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.transaction_data t
    WHERE t.household_key = c.household_key
);


-- coupon | Check duplicate rows on composite key (COUPON_UPC + PRODUCT_ID + CAMPAIGN) 
-- 1824 duplicate count
SELECT 
    COUNT(*) AS duplicate_key_count
FROM (
    SELECT 
        COUPON_UPC,    
        PRODUCT_ID, 
        CAMPAIGN, 
        COUNT(*) AS row_count
    FROM bronze.coupon
    GROUP BY COUPON_UPC, PRODUCT_ID, CAMPAIGN
    HAVING COUNT(*) > 1
) d;


-- coupon | Count extra duplicate rows to be removed 
-- 5164 extra rows
SELECT SUM(row_count-1) AS extra_rows
FROM (
    SELECT COUPON_UPC, PRODUCT_ID, CAMPAIGN, COUNT(*) AS row_count
    FROM bronze.coupon
    GROUP BY COUPON_UPC, PRODUCT_ID, CAMPAIGN
    HAVING COUNT(*) > 1
) d;

-- coupon | Check NULL values in all columns
-- CLEAN
SELECT
    SUM(CASE WHEN COUPON_UPC IS NULL THEN 1 ELSE 0 END) AS null_coupon_upc,
    SUM(CASE WHEN PRODUCT_ID IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN CAMPAIGN   IS NULL THEN 1 ELSE 0 END) AS null_campaign
FROM bronze.coupon;


-- coupon | Check COUPON_UPC with spaces or length other than 11 
-- CLEAN
SELECT COUPON_UPC, LEN(COUPON_UPC) AS upc_length
FROM bronze.coupon
WHERE COUPON_UPC != TRIM(COUPON_UPC)
   OR LEN(COUPON_UPC) != 11;


-- coupon | Check PRODUCT_ID and CAMPAIGN values missing in parent tables 
SELECT
    (SELECT COUNT(DISTINCT c.PRODUCT_ID)
     FROM bronze.coupon c
     WHERE NOT EXISTS (SELECT 1 FROM bronze.product p WHERE p.PRODUCT_ID = c.PRODUCT_ID)) AS missing_products,
    (SELECT COUNT(DISTINCT c.CAMPAIGN)
     FROM bronze.coupon c
     WHERE NOT EXISTS (SELECT 1 FROM bronze.campaign_desc d WHERE d.CAMPAIGN = c.CAMPAIGN)) AS missing_campaigns;


-- coupon_redempt | Check duplicate values (household_key + DAY + COUPON_UPC + CAMPAIGN)
-- CLEAN
SELECT 
    household_key, 
    DAY, 
    COUPON_UPC, 
    CAMPAIGN, 
    COUNT(*) AS row_count
FROM bronze.coupon_redempt
GROUP BY household_key, DAY, COUPON_UPC, CAMPAIGN
HAVING COUNT(*) > 1

-- coupon_redempt | Check null values for all columns
-- CLEAN
SELECT 
    SUM(CASE WHEN household_key IS NULL THEN 1 ELSE 0 END) AS null_household_key,
    SUM(CASE WHEN DAY IS NULL THEN 1 ELSE 0 END) AS null_day,
    SUM(CASE WHEN COUPON_UPC IS NULL THEN 1 ELSE 0 END) AS null_coupon_upc,
    SUM(CASE WHEN CAMPAIGN IS NULL THEN 1 ELSE 0 END) AS null_campaign
FROM bronze.coupon_redempt

-- coupon_redempt | Check COUPON_UPC with spaces or length other than 11
-- CLEAN
SELECT 
    COUPON_UPC, 
    LEN(COUPON_UPC) AS upc_length
FROM bronze.coupon_redempt
WHERE COUPON_UPC != TRIM(COUPON_UPC)
   OR LEN(COUPON_UPC) != 11;

-- coupon_redempt | Check household_key values missing in transaction_data
-- CLEAN
SELECT DISTINCT 
    r.household_key
FROM bronze.coupon_redempt r
WHERE NOT EXISTS (
    SELECT 1 FROM bronze.transaction_data t
    WHERE t.household_key = r.household_key
);

-- coupon_redempt | Check (COUPON_UPC + CAMPAIGN) missing in coupon
-- CLEAN
SELECT DISTINCT 
    r.COUPON_UPC, 
    r.CAMPAIGN
FROM bronze.coupon_redempt r
WHERE NOT EXISTS (
    SELECT 1 FROM bronze.coupon c
    WHERE c.COUPON_UPC = r.COUPON_UPC
      AND c.CAMPAIGN   = r.CAMPAIGN
);

-- coupon_redempt | Check (household_key + CAMPAIGN) missing in campaign_table
-- CLEAN
SELECT DISTINCT 
    r.household_key, 
    r.CAMPAIGN
FROM bronze.coupon_redempt r
WHERE NOT EXISTS (
    SELECT 1 FROM bronze.campaign_table t
    WHERE t.household_key = r.household_key
      AND t.CAMPAIGN      = r.CAMPAIGN
);

-- coupon_redempt | Check redemptions outside the campaign date window
-- CLEAN
SELECT 
    r.household_key, 
    r.DAY, 
    r.CAMPAIGN, 
    d.START_DAY, 
    d.END_DAY
FROM bronze.coupon_redempt r
JOIN bronze.campaign_desc d
    ON r.CAMPAIGN = d.CAMPAIGN
WHERE r.DAY < d.START_DAY OR r.DAY > d.END_DAY;

-- causal_data | Check duplicate or NULL composite key (PRODUCT_ID + STORE_ID + WEEK_NO)
SELECT 
    PRODUCT_ID, 
    STORE_ID, 
    WEEK_NO, 
    COUNT(*) AS row_count
FROM bronze.causal_data
GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
HAVING COUNT(*) > 1 OR PRODUCT_ID IS NULL OR STORE_ID IS NULL OR WEEK_NO IS NULL;


-- causal_data | Show full rows of sample duplicate keys
-- SAME MAILER BUT DIFFERENT DISPLAY
SELECT *
FROM bronze.causal_data
WHERE (PRODUCT_ID = 244960  AND STORE_ID = 382 AND WEEK_NO = 76)
   OR (PRODUCT_ID = 9401550 AND STORE_ID = 361 AND WEEK_NO = 62)
   OR (PRODUCT_ID = 2450410 AND STORE_ID = 369 AND WEEK_NO = 71)
   OR (PRODUCT_ID = 679626  AND STORE_ID = 319 AND WEEK_NO = 61)
   OR (PRODUCT_ID = 834117  AND STORE_ID = 361 AND WEEK_NO = 71)
ORDER BY PRODUCT_ID, STORE_ID, WEEK_NO;

-- causal_data | Classify duplicate keys (row count, mailer and display differences)
-- 15245 duplicate keys, 105 different mailer, 37 multiple nonzero display
SELECT
    COUNT(*) AS duplicate_keys,
    SUM(CASE WHEN row_count > 2 THEN 1 ELSE 0 END)           AS more_than_2_rows,
    SUM(CASE WHEN mailer_cnt > 1 THEN 1 ELSE 0 END)          AS different_mailer,
    SUM(CASE WHEN nonzero_display_cnt > 1 THEN 1 ELSE 0 END) AS multiple_nonzero_display,
    SUM(CASE WHEN nonzero_display_cnt = 0 THEN 1 ELSE 0 END) AS no_nonzero_display
FROM (
    SELECT 
        PRODUCT_ID, 
        STORE_ID, 
        WEEK_NO,
        COUNT(*)                                       AS row_count,
        COUNT(DISTINCT mailer)                         AS mailer_cnt,
        SUM(CASE WHEN display != '0' THEN 1 ELSE 0 END) AS nonzero_display_cnt
    FROM bronze.causal_data
    GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
    HAVING COUNT(*) > 1
) d;


-- causal_data | Show duplicate keys with different mailer values
SELECT c.*
FROM bronze.causal_data c
JOIN (
    SELECT PRODUCT_ID, STORE_ID, WEEK_NO
    FROM bronze.causal_data
    GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
    HAVING COUNT(*) > 1 AND COUNT(DISTINCT mailer) > 1
) d
    ON  c.PRODUCT_ID = d.PRODUCT_ID
    AND c.STORE_ID   = d.STORE_ID
    AND c.WEEK_NO    = d.WEEK_NO
ORDER BY c.PRODUCT_ID, c.STORE_ID, c.WEEK_NO;


-- causal_data | Count duplicate keys with conflicting non-zero display or mailer values
-- 9 conflicting mailer
SELECT
    COUNT(*) AS duplicate_keys,
    SUM(CASE WHEN nz_mailer_cnt  > 1 THEN 1 ELSE 0 END) AS conflicting_mailer,
    SUM(CASE WHEN nz_display_cnt > 1 THEN 1 ELSE 0 END) AS conflicting_display
FROM (
    SELECT
        PRODUCT_ID,
        STORE_ID,
        WEEK_NO,
        COUNT(DISTINCT CASE WHEN mailer  != '0' THEN mailer  END) AS nz_mailer_cnt,
        COUNT(DISTINCT CASE WHEN display != '0' THEN display END) AS nz_display_cnt
    FROM bronze.causal_data
    GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
    HAVING COUNT(*) > 1
) d;


-- causal_data | Show duplicate keys with conflicting non-zero mailer values
SELECT c.*
FROM bronze.causal_data c
JOIN (
    SELECT PRODUCT_ID, STORE_ID, WEEK_NO
    FROM bronze.causal_data
    GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
    HAVING COUNT(DISTINCT CASE WHEN mailer != '0' THEN mailer END) > 1
) d
    ON  c.PRODUCT_ID = d.PRODUCT_ID
    AND c.STORE_ID   = d.STORE_ID
    AND c.WEEK_NO    = d.WEEK_NO
ORDER BY c.PRODUCT_ID, c.STORE_ID, c.WEEK_NO;

-- causal_data | Check NULL values in all columns
-- CLEAN
SELECT
    SUM(CASE WHEN PRODUCT_ID IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN STORE_ID   IS NULL THEN 1 ELSE 0 END) AS null_store_id,
    SUM(CASE WHEN WEEK_NO    IS NULL THEN 1 ELSE 0 END) AS null_week_no,
    SUM(CASE WHEN display    IS NULL THEN 1 ELSE 0 END) AS null_display,
    SUM(CASE WHEN mailer     IS NULL THEN 1 ELSE 0 END) AS null_mailer
FROM bronze.causal_data;

-- causal_data | Check distinct values in display
--CLEAN
SELECT 
    display,
    LEN(display) AS value_length,
    COUNT(*)     AS row_count
FROM bronze.causal_data
GROUP BY display
ORDER BY display;

-- causal_data | Check distinct values in mailer
-- CLEAN
SELECT 
    mailer,
    LEN(mailer) AS value_length,
    COUNT(*)    AS row_count
FROM bronze.causal_data
GROUP BY mailer
ORDER BY mailer;

-- causal_data | Check PRODUCT_ID values missing in product
-- CLEAN
SELECT COUNT(DISTINCT c.PRODUCT_ID) AS missing_products
FROM bronze.causal_data c
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.product p
    WHERE p.PRODUCT_ID = c.PRODUCT_ID
);

-- causal_data | Compare WEEK_NO range with transaction_data
SELECT
    (SELECT MIN(WEEK_NO) FROM bronze.causal_data)      AS causal_min_week,
    (SELECT MAX(WEEK_NO) FROM bronze.causal_data)      AS causal_max_week,
    (SELECT MIN(WEEK_NO) FROM bronze.transaction_data) AS transaction_min_week,
    (SELECT MAX(WEEK_NO) FROM bronze.transaction_data) AS transaction_max_week;

-- causal_data | Check STORE_ID values missing in transaction_data
-- CLEAN
SELECT COUNT(DISTINCT c.STORE_ID) AS missing_stores
FROM bronze.causal_data c
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.transaction_data t
    WHERE t.STORE_ID = c.STORE_ID
);


-- hh_demographic | Check duplicate or NULL PK values
-- CLEAN
SELECT 
    household_key, 
    COUNT(*) AS row_count
FROM bronze.hh_demographic
GROUP BY household_key
HAVING COUNT(*) > 1 OR household_key IS NULL;

-- hh_demographic | Check NULL values in all columns
-- CLEAN
SELECT
    SUM(CASE WHEN household_key        IS NULL THEN 1 ELSE 0 END) AS null_household_key,
    SUM(CASE WHEN AGE_DESC             IS NULL THEN 1 ELSE 0 END) AS null_age_desc,
    SUM(CASE WHEN MARITAL_STATUS_CODE  IS NULL THEN 1 ELSE 0 END) AS null_marital_status_code,
    SUM(CASE WHEN INCOME_DESC          IS NULL THEN 1 ELSE 0 END) AS null_income_desc,
    SUM(CASE WHEN HOMEOWNER_DESC       IS NULL THEN 1 ELSE 0 END) AS null_homeowner_desc,
    SUM(CASE WHEN HH_COMP_DESC         IS NULL THEN 1 ELSE 0 END) AS null_hh_comp_desc,
    SUM(CASE WHEN HOUSEHOLD_SIZE_DESC  IS NULL THEN 1 ELSE 0 END) AS null_household_size_desc,
    SUM(CASE WHEN KID_CATEGORY_DESC    IS NULL THEN 1 ELSE 0 END) AS null_kid_category_desc
FROM bronze.hh_demographic;

-- hh_demographic | Check distinct values in AGE_DESC
-- CLEAN
SELECT 
    AGE_DESC,
    LEN(AGE_DESC) AS value_length,
    COUNT(*)      AS row_count
FROM bronze.hh_demographic
GROUP BY AGE_DESC
ORDER BY AGE_DESC;

-- hh_demographic | Check distinct values in MARITAL_STATUS_CODE
-- CLEAN
SELECT 
    MARITAL_STATUS_CODE,
    LEN(MARITAL_STATUS_CODE) AS value_length,
    COUNT(*)                 AS row_count
FROM bronze.hh_demographic
GROUP BY MARITAL_STATUS_CODE
ORDER BY MARITAL_STATUS_CODE;

-- hh_demographic | Check distinct values in INCOME_DESC
-- CLEAN
SELECT 
    INCOME_DESC,
    LEN(INCOME_DESC) AS value_length,
    COUNT(*)         AS row_count
FROM bronze.hh_demographic
GROUP BY INCOME_DESC
ORDER BY INCOME_DESC;

-- hh_demographic | Check distinct values in HOMEOWNER_DESC
-- CLEAN
SELECT 
    HOMEOWNER_DESC,
    LEN(HOMEOWNER_DESC) AS value_length,
    COUNT(*)            AS row_count
FROM bronze.hh_demographic
GROUP BY HOMEOWNER_DESC
ORDER BY HOMEOWNER_DESC;

-- hh_demographic | Check distinct values in HH_COMP_DESC
-- CLEAN
SELECT 
    HH_COMP_DESC,
    LEN(HH_COMP_DESC) AS value_length,
    COUNT(*)          AS row_count
FROM bronze.hh_demographic
GROUP BY HH_COMP_DESC
ORDER BY HH_COMP_DESC;

-- hh_demographic | Check distinct values in HOUSEHOLD_SIZE_DESC
-- CLEAN
SELECT 
    HOUSEHOLD_SIZE_DESC,
    LEN(HOUSEHOLD_SIZE_DESC) AS value_length,
    COUNT(*)                 AS row_count
FROM bronze.hh_demographic
GROUP BY HOUSEHOLD_SIZE_DESC
ORDER BY HOUSEHOLD_SIZE_DESC;

-- hh_demographic | Check distinct values in KID_CATEGORY_DESC
SELECT 
    KID_CATEGORY_DESC,
    LEN(KID_CATEGORY_DESC) AS value_length,
    COUNT(*)               AS row_count
FROM bronze.hh_demographic
GROUP BY KID_CATEGORY_DESC
ORDER BY KID_CATEGORY_DESC;

-- hh_demographic | Cross-check HH_COMP_DESC against KID_CATEGORY_DESC
SELECT 
    HH_COMP_DESC,
    KID_CATEGORY_DESC,
    COUNT(*) AS row_count
FROM bronze.hh_demographic
GROUP BY HH_COMP_DESC, KID_CATEGORY_DESC
ORDER BY HH_COMP_DESC, KID_CATEGORY_DESC;

-- hh_demographic | Cross-check HH_COMP_DESC against HOUSEHOLD_SIZE_DESC
SELECT 
    HH_COMP_DESC,
    HOUSEHOLD_SIZE_DESC,
    COUNT(*) AS row_count
FROM bronze.hh_demographic
GROUP BY HH_COMP_DESC, HOUSEHOLD_SIZE_DESC
ORDER BY HH_COMP_DESC, HOUSEHOLD_SIZE_DESC;

-- hh_demographic | Cross-check HOUSEHOLD_SIZE_DESC against KID_CATEGORY_DESC for '1 Adult Kids'
SELECT 
    HOUSEHOLD_SIZE_DESC,
    KID_CATEGORY_DESC,
    COUNT(*) AS row_count
FROM bronze.hh_demographic
WHERE HH_COMP_DESC = '1 Adult Kids'
GROUP BY HOUSEHOLD_SIZE_DESC, KID_CATEGORY_DESC
ORDER BY HOUSEHOLD_SIZE_DESC, KID_CATEGORY_DESC;

-- hh_demographic | Check household_key values missing in transaction_data
-- CLEAN
SELECT DISTINCT h.household_key
FROM bronze.hh_demographic h
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.transaction_data t
    WHERE t.household_key = h.household_key
);

-- product | Check duplicate or NULL PK values 
-- CLEAN
SELECT 
    PRODUCT_ID, 
    COUNT(*) AS row_count
FROM bronze.product
GROUP BY PRODUCT_ID
HAVING COUNT(*) > 1 OR PRODUCT_ID IS NULL;

-- product | Check NULL values in all columns 
-- CLEAN
SELECT
    SUM(CASE WHEN PRODUCT_ID           IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN MANUFACTURER         IS NULL THEN 1 ELSE 0 END) AS null_manufacturer,
    SUM(CASE WHEN DEPARTMENT           IS NULL THEN 1 ELSE 0 END) AS null_department,
    SUM(CASE WHEN BRAND                IS NULL THEN 1 ELSE 0 END) AS null_brand,
    SUM(CASE WHEN COMMODITY_DESC       IS NULL THEN 1 ELSE 0 END) AS null_commodity_desc,
    SUM(CASE WHEN SUB_COMMODITY_DESC   IS NULL THEN 1 ELSE 0 END) AS null_sub_commodity_desc,
    SUM(CASE WHEN CURR_SIZE_OF_PRODUCT IS NULL THEN 1 ELSE 0 END) AS null_curr_size_of_product
FROM bronze.product;

-- product | Check empty or whitespace-only values in text columns 
-- DEPARTMENT 15 EMPTY, COMMODITY 15 EMPTY, SUB COMMODITY 15 EMPY
SELECT
    SUM(CASE WHEN TRIM(DEPARTMENT)           = '' THEN 1 ELSE 0 END) AS empty_department,
    SUM(CASE WHEN TRIM(BRAND)                = '' THEN 1 ELSE 0 END) AS empty_brand,
    SUM(CASE WHEN TRIM(COMMODITY_DESC)       = '' THEN 1 ELSE 0 END) AS empty_commodity_desc,
    SUM(CASE WHEN TRIM(SUB_COMMODITY_DESC)   = '' THEN 1 ELSE 0 END) AS empty_sub_commodity_desc,
    SUM(CASE WHEN TRIM(CURR_SIZE_OF_PRODUCT) = '' THEN 1 ELSE 0 END) AS empty_curr_size_of_product
FROM bronze.product;


-- product | Show rows with empty department, commodity or sub-commodity 
-- 15 rows has empty ('') values.
SELECT *
FROM bronze.product
WHERE TRIM(DEPARTMENT)         = ''
   OR TRIM(COMMODITY_DESC)     = ''
   OR TRIM(SUB_COMMODITY_DESC) = ''
ORDER BY PRODUCT_ID;

-- product | Check if products with empty department appear in transaction_data 
SELECT   
    COUNT(DISTINCT t.PRODUCT_ID) AS products_in_transactions,
    COUNT(*)                     AS transaction_rows,
    SUM(t.SALES_VALUE)           AS total_sales_value
FROM bronze.transaction_data t
WHERE t.PRODUCT_ID IN (
    SELECT PRODUCT_ID
    FROM bronze.product
    WHERE TRIM(DEPARTMENT) = ''
);

-- product | Profile transaction rows of products with empty department 
SELECT
    COUNT(*)                AS transaction_rows,
    MIN(t.SALES_VALUE)      AS min_sales_value,
    MAX(t.SALES_VALUE)      AS max_sales_value,
    MIN(t.QUANTITY)         AS min_quantity,
    MAX(t.QUANTITY)         AS max_quantity,
    MIN(t.RETAIL_DISC)      AS min_retail_disc,
    MAX(t.RETAIL_DISC)      AS max_retail_disc,
    MIN(t.COUPON_DISC)      AS min_coupon_disc,
    MAX(t.COUPON_DISC)      AS max_coupon_disc
FROM bronze.transaction_data t
WHERE t.PRODUCT_ID IN (
    SELECT PRODUCT_ID
    FROM bronze.product
    WHERE TRIM(DEPARTMENT) = ''
);

-- product | Check distinct values in DEPARTMENT 
-- CLEAN
SELECT 
    DEPARTMENT,
    LEN(DEPARTMENT) AS value_length,
    COUNT(*)        AS row_count
FROM bronze.product
GROUP BY DEPARTMENT
ORDER BY DEPARTMENT;

-- product | Check distinct values in BRAND
-- CLEAN
SELECT 
    BRAND,
    LEN(BRAND) AS value_length,
    COUNT(*)   AS row_count
FROM bronze.product
GROUP BY BRAND
ORDER BY BRAND;

-- product | Check leading/trailing/double spaces in text columns 
SELECT
    SUM(CASE WHEN TRIM(COMMODITY_DESC)       <> ''
              AND (COMMODITY_DESC LIKE ' %' OR COMMODITY_DESC LIKE '% ' OR COMMODITY_DESC LIKE '%  %')
             THEN 1 ELSE 0 END) AS spaces_commodity_desc,
    SUM(CASE WHEN TRIM(SUB_COMMODITY_DESC)   <> ''
              AND (SUB_COMMODITY_DESC LIKE ' %' OR SUB_COMMODITY_DESC LIKE '% ' OR SUB_COMMODITY_DESC LIKE '%  %')
             THEN 1 ELSE 0 END) AS spaces_sub_commodity_desc,
    SUM(CASE WHEN TRIM(CURR_SIZE_OF_PRODUCT) <> ''
              AND (CURR_SIZE_OF_PRODUCT LIKE ' %' OR CURR_SIZE_OF_PRODUCT LIKE '% ' OR CURR_SIZE_OF_PRODUCT LIKE '%  %')
             THEN 1 ELSE 0 END) AS spaces_curr_size_of_product
FROM bronze.product;

-- product | Break down space issues by type 
SELECT 'COMMODITY_DESC' AS column_name,
    SUM(CASE WHEN COMMODITY_DESC LIKE ' %'  THEN 1 ELSE 0 END) AS leading_space,
    SUM(CASE WHEN COMMODITY_DESC LIKE '% '  THEN 1 ELSE 0 END) AS trailing_space,
    SUM(CASE WHEN COMMODITY_DESC LIKE '%  %' THEN 1 ELSE 0 END) AS double_space
FROM bronze.product
WHERE TRIM(COMMODITY_DESC) <> ''
UNION ALL
SELECT 'SUB_COMMODITY_DESC',
    SUM(CASE WHEN SUB_COMMODITY_DESC LIKE ' %'  THEN 1 ELSE 0 END),
    SUM(CASE WHEN SUB_COMMODITY_DESC LIKE '% '  THEN 1 ELSE 0 END),
    SUM(CASE WHEN SUB_COMMODITY_DESC LIKE '%  %' THEN 1 ELSE 0 END)
FROM bronze.product
WHERE TRIM(SUB_COMMODITY_DESC) <> ''
UNION ALL
SELECT 'CURR_SIZE_OF_PRODUCT',
    SUM(CASE WHEN CURR_SIZE_OF_PRODUCT LIKE ' %'  THEN 1 ELSE 0 END),
    SUM(CASE WHEN CURR_SIZE_OF_PRODUCT LIKE '% '  THEN 1 ELSE 0 END),
    SUM(CASE WHEN CURR_SIZE_OF_PRODUCT LIKE '%  %' THEN 1 ELSE 0 END)
FROM bronze.product
WHERE TRIM(CURR_SIZE_OF_PRODUCT) <> '';


-- product | Show sample values with double spaces in COMMODITY_DESC 
SELECT DISTINCT TOP 20
    COMMODITY_DESC
FROM bronze.product
WHERE COMMODITY_DESC LIKE '%  %'
ORDER BY COMMODITY_DESC;

-- product | Show sample values with double spaces in SUB_COMMODITY_DESC 
SELECT DISTINCT TOP 20
    SUB_COMMODITY_DESC
FROM bronze.product
WHERE SUB_COMMODITY_DESC LIKE '%  %'
ORDER BY SUB_COMMODITY_DESC;

-- product | Show sample values with double spaces in CURR_SIZE_OF_PRODUCT 
SELECT DISTINCT TOP 20
    CURR_SIZE_OF_PRODUCT
FROM bronze.product
WHERE CURR_SIZE_OF_PRODUCT LIKE '%  %'
ORDER BY CURR_SIZE_OF_PRODUCT;

-- product | Classify CURR_SIZE_OF_PRODUCT values by first character 
SELECT
    start_type,
    COUNT(*)                          AS row_count,
    COUNT(DISTINCT CURR_SIZE_OF_PRODUCT) AS distinct_values
FROM (
    SELECT
        CURR_SIZE_OF_PRODUCT,
        CASE
            WHEN TRIM(CURR_SIZE_OF_PRODUCT) = ''                 THEN 'empty'
            WHEN CURR_SIZE_OF_PRODUCT LIKE '[0-9]%'              THEN 'starts_with_digit'
            WHEN CURR_SIZE_OF_PRODUCT LIKE '[A-Za-z]%'           THEN 'starts_with_letter'
            ELSE 'starts_with_symbol'
        END AS start_type
    FROM bronze.product
) t
GROUP BY start_type
ORDER BY row_count DESC;

-- product | Show most frequent CURR_SIZE_OF_PRODUCT values starting with a symbol 
SELECT TOP 30
    CURR_SIZE_OF_PRODUCT,
    COUNT(*) AS row_count
FROM bronze.product
WHERE TRIM(CURR_SIZE_OF_PRODUCT) <> ''
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[0-9]%'
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[A-Za-z]%'
GROUP BY CURR_SIZE_OF_PRODUCT
ORDER BY row_count DESC;

-- product | Split symbol-leading CURR_SIZE_OF_PRODUCT values into decimal vs other symbols (sembolle başlayan değerleri ondalık nokta ve diğer semboller olarak ayır)
SELECT
    CASE 
        WHEN CURR_SIZE_OF_PRODUCT LIKE '.%' THEN 'starts_with_dot'
        ELSE 'other_symbol'
    END AS symbol_type,
    COUNT(*)                              AS row_count,
    COUNT(DISTINCT CURR_SIZE_OF_PRODUCT)  AS distinct_values
FROM bronze.product
WHERE TRIM(CURR_SIZE_OF_PRODUCT) <> ''
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[0-9]%'
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[A-Za-z]%'
GROUP BY CASE 
            WHEN CURR_SIZE_OF_PRODUCT LIKE '.%' THEN 'starts_with_dot'
            ELSE 'other_symbol'
         END;

-- product | List all CURR_SIZE_OF_PRODUCT values with non-decimal leading symbols
SELECT
    '[' + CURR_SIZE_OF_PRODUCT + ']' AS value_with_brackets,
    COUNT(*)                         AS row_count
FROM bronze.product
WHERE TRIM(CURR_SIZE_OF_PRODUCT) <> ''
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[0-9]%'
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '[A-Za-z]%'
  AND CURR_SIZE_OF_PRODUCT NOT LIKE '.%'
GROUP BY CURR_SIZE_OF_PRODUCT
ORDER BY CURR_SIZE_OF_PRODUCT;


-- product | Show most frequent CURR_SIZE_OF_PRODUCT values starting with a letter 
SELECT TOP 30
    '[' + CURR_SIZE_OF_PRODUCT + ']' AS value_with_brackets,
    COUNT(*)                         AS row_count
FROM bronze.product
WHERE CURR_SIZE_OF_PRODUCT LIKE '[A-Za-z]%'
GROUP BY CURR_SIZE_OF_PRODUCT
ORDER BY row_count DESC;

-- product | Check leading/trailing spaces in DEPARTMENT and BRAND 
SELECT
    SUM(CASE WHEN DEPARTMENT LIKE ' %' THEN 1 ELSE 0 END) AS leading_space_department,
    SUM(CASE WHEN DEPARTMENT LIKE '% ' AND TRIM(DEPARTMENT) <> '' THEN 1 ELSE 0 END) AS trailing_space_department,
    SUM(CASE WHEN BRAND      LIKE ' %' THEN 1 ELSE 0 END) AS leading_space_brand,
    SUM(CASE WHEN BRAND      LIKE '% ' THEN 1 ELSE 0 END) AS trailing_space_brand
FROM bronze.product
WHERE TRIM(DEPARTMENT) <> '' OR TRIM(BRAND) <> '';

-- product | Profile MANUFACTURER values 
SELECT
    MIN(MANUFACTURER)             AS min_manufacturer,
    MAX(MANUFACTURER)             AS max_manufacturer,
    COUNT(DISTINCT MANUFACTURER)  AS distinct_manufacturers,
    SUM(CASE WHEN MANUFACTURER <= 0 THEN 1 ELSE 0 END) AS zero_or_negative
FROM bronze.product;

-- product | Profile products with MANUFACTURER 
SELECT
    DEPARTMENT,
    BRAND,
    COUNT(*) AS row_count
FROM bronze.product
WHERE MANUFACTURER = 1
GROUP BY DEPARTMENT, BRAND
ORDER BY row_count DESC;

-- product | Check SUB_COMMODITY_DESC values linked to more than one COMMODITY_DESC 
SELECT
    SUB_COMMODITY_DESC,
    COUNT(DISTINCT COMMODITY_DESC) AS commodity_count
FROM bronze.product
WHERE TRIM(SUB_COMMODITY_DESC) <> ''
GROUP BY SUB_COMMODITY_DESC
HAVING COUNT(DISTINCT COMMODITY_DESC) > 1
ORDER BY commodity_count DESC, SUB_COMMODITY_DESC;

-- product | Check COMMODITY_DESC values linked to more than one DEPARTMENT 
SELECT
    COMMODITY_DESC,
    COUNT(DISTINCT DEPARTMENT) AS department_count
FROM bronze.product
WHERE TRIM(COMMODITY_DESC) <> ''
GROUP BY COMMODITY_DESC
HAVING COUNT(DISTINCT DEPARTMENT) > 1
ORDER BY department_count DESC, COMMODITY_DESC;

-- product | Profile products with COMMODITY_DESC = 'UNKNOWN'
SELECT
    DEPARTMENT,
    SUB_COMMODITY_DESC,
    COUNT(*) AS row_count
FROM bronze.product
WHERE COMMODITY_DESC = 'UNKNOWN'
GROUP BY DEPARTMENT, SUB_COMMODITY_DESC
ORDER BY row_count DESC;

-- product | Check placeholder values such as UNKNOWN or N/A in text columns 
SELECT 'DEPARTMENT' AS column_name, COUNT(*) AS placeholder_rows
FROM bronze.product
WHERE UPPER(TRIM(DEPARTMENT)) IN ('UNKNOWN', 'N/A', 'NA', 'NONE', 'NULL')
UNION ALL
SELECT 'COMMODITY_DESC', COUNT(*)
FROM bronze.product
WHERE UPPER(TRIM(COMMODITY_DESC)) IN ('UNKNOWN', 'N/A', 'NA', 'NONE', 'NULL')
UNION ALL
SELECT 'SUB_COMMODITY_DESC', COUNT(*)
FROM bronze.product
WHERE UPPER(TRIM(SUB_COMMODITY_DESC)) IN ('UNKNOWN', 'N/A', 'NA', 'NONE', 'NULL')
UNION ALL
SELECT 'CURR_SIZE_OF_PRODUCT', COUNT(*)
FROM bronze.product
WHERE UPPER(TRIM(CURR_SIZE_OF_PRODUCT)) IN ('UNKNOWN', 'N/A', 'NA', 'NONE', 'NULL');


-- product | Check for '<' or '>' characters in text columns 
SELECT COUNT(*) AS rows_with_angle_brackets
FROM bronze.product
WHERE COMMODITY_DESC       LIKE '%[<>]%'
   OR SUB_COMMODITY_DESC   LIKE '%[<>]%'
   OR CURR_SIZE_OF_PRODUCT LIKE '%[<>]%';

-- product | Show rows containing '<' or '>' 
SELECT 
    PRODUCT_ID,
    '[' + COMMODITY_DESC       + ']' AS commodity_desc,
    '[' + SUB_COMMODITY_DESC   + ']' AS sub_commodity_desc,
    '[' + CURR_SIZE_OF_PRODUCT + ']' AS curr_size_of_product
FROM bronze.product
WHERE COMMODITY_DESC       LIKE '%[<>]%'
   OR SUB_COMMODITY_DESC   LIKE '%[<>]%'
   OR CURR_SIZE_OF_PRODUCT LIKE '%[<>]%'
ORDER BY PRODUCT_ID;

-- transaction_data | Check NULL values in all columns 
-- CLEAN
SELECT
    SUM(CASE WHEN household_key      IS NULL THEN 1 ELSE 0 END) AS null_household_key,
    SUM(CASE WHEN BASKET_ID          IS NULL THEN 1 ELSE 0 END) AS null_basket_id,
    SUM(CASE WHEN DAY                IS NULL THEN 1 ELSE 0 END) AS null_day,
    SUM(CASE WHEN PRODUCT_ID         IS NULL THEN 1 ELSE 0 END) AS null_product_id,
    SUM(CASE WHEN QUANTITY           IS NULL THEN 1 ELSE 0 END) AS null_quantity,
    SUM(CASE WHEN SALES_VALUE        IS NULL THEN 1 ELSE 0 END) AS null_sales_value,
    SUM(CASE WHEN STORE_ID           IS NULL THEN 1 ELSE 0 END) AS null_store_id,
    SUM(CASE WHEN RETAIL_DISC        IS NULL THEN 1 ELSE 0 END) AS null_retail_disc,
    SUM(CASE WHEN TRANS_TIME         IS NULL THEN 1 ELSE 0 END) AS null_trans_time,
    SUM(CASE WHEN WEEK_NO            IS NULL THEN 1 ELSE 0 END) AS null_week_no,
    SUM(CASE WHEN COUPON_DISC        IS NULL THEN 1 ELSE 0 END) AS null_coupon_disc,
    SUM(CASE WHEN COUPON_MATCH_DISC  IS NULL THEN 1 ELSE 0 END) AS null_coupon_match_disc
FROM bronze.transaction_data;

-- transaction_data | Check fully duplicated rows across all columns 
-- CLEAN
SELECT
    COUNT(*)               AS duplicate_groups,
    SUM(row_count - 1)     AS extra_rows
FROM (
    SELECT 
        household_key, BASKET_ID, DAY, PRODUCT_ID, QUANTITY, SALES_VALUE,
        STORE_ID, RETAIL_DISC, TRANS_TIME, WEEK_NO, COUPON_DISC, COUPON_MATCH_DISC,
        COUNT(*) AS row_count
    FROM bronze.transaction_data
    GROUP BY 
        household_key, BASKET_ID, DAY, PRODUCT_ID, QUANTITY, SALES_VALUE,
        STORE_ID, RETAIL_DISC, TRANS_TIME, WEEK_NO, COUPON_DISC, COUPON_MATCH_DISC
    HAVING COUNT(*) > 1
) d;

-- transaction_data | Profile numeric ranges and zero/negative values 
SELECT
    MIN(QUANTITY)    AS min_quantity,
    MAX(QUANTITY)    AS max_quantity,
    SUM(CASE WHEN QUANTITY = 0 THEN 1 ELSE 0 END)    AS zero_quantity_rows,
    SUM(CASE WHEN QUANTITY < 0 THEN 1 ELSE 0 END)    AS negative_quantity_rows,
    MIN(SALES_VALUE) AS min_sales_value,
    MAX(SALES_VALUE) AS max_sales_value,
    SUM(CASE WHEN SALES_VALUE = 0 THEN 1 ELSE 0 END) AS zero_sales_rows,
    SUM(CASE WHEN SALES_VALUE < 0 THEN 1 ELSE 0 END) AS negative_sales_rows,
    MIN(RETAIL_DISC)       AS min_retail_disc,
    MAX(RETAIL_DISC)       AS max_retail_disc,
    MIN(COUPON_DISC)       AS min_coupon_disc,
    MAX(COUPON_DISC)       AS max_coupon_disc,
    MIN(COUPON_MATCH_DISC) AS min_coupon_match_disc,
    MAX(COUPON_MATCH_DISC) AS max_coupon_match_disc,
    MIN(DAY)        AS min_day,
    MAX(DAY)        AS max_day,
    MIN(WEEK_NO)    AS min_week_no,
    MAX(WEEK_NO)    AS max_week_no,
    MIN(TRANS_TIME) AS min_trans_time,
    MAX(TRANS_TIME) AS max_trans_time
FROM bronze.transaction_data;

-- transaction_data | Show top 10 rows by QUANTITY 
SELECT TOP 10
    household_key,
    BASKET_ID,
    DAY,
    PRODUCT_ID,
    QUANTITY,
    SALES_VALUE,
    RETAIL_DISC,
    COUPON_DISC
FROM bronze.transaction_data
ORDER BY QUANTITY DESC;


-- transaction_data | Show product details for products with extreme quantities
SELECT 
    PRODUCT_ID,
    DEPARTMENT,
    COMMODITY_DESC,
    SUB_COMMODITY_DESC,
    CURR_SIZE_OF_PRODUCT
FROM bronze.product
WHERE PRODUCT_ID IN (6534178, 6544236);

-- transaction_data | Classify rows with QUANTITY = 0 
SELECT
    CASE WHEN SALES_VALUE = 0 THEN 'sales_zero' ELSE 'sales_nonzero' END AS sales_status,
    CASE WHEN COUPON_DISC <> 0 THEN 'has_coupon_disc' ELSE 'no_coupon_disc' END AS coupon_status,
    COUNT(*) AS row_count
FROM bronze.transaction_data
WHERE QUANTITY = 0
GROUP BY 
    CASE WHEN SALES_VALUE = 0 THEN 'sales_zero' ELSE 'sales_nonzero' END,
    CASE WHEN COUPON_DISC <> 0 THEN 'has_coupon_disc' ELSE 'no_coupon_disc' END;

-- transaction_data | Check PRODUCT_ID values missing in product 
SELECT COUNT(DISTINCT t.PRODUCT_ID) AS missing_products
FROM bronze.transaction_data t
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.product p
    WHERE p.PRODUCT_ID = t.PRODUCT_ID
);

-- transaction_data | Check PRODUCT_ID values missing in product
SELECT COUNT(DISTINCT t.PRODUCT_ID) AS missing_products
FROM bronze.transaction_data t
WHERE NOT EXISTS (
    SELECT 1
    FROM bronze.product p
    WHERE p.PRODUCT_ID = t.PRODUCT_ID
);