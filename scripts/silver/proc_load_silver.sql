-- silver.campaign_desc | Truncate and load data from bronze
-- Renamed: CAMPAIGN -> campaign_id, DESCRIPTION -> campaign_type
TRUNCATE TABLE silver.campaign_desc;

INSERT INTO silver.campaign_desc (
    campaign_id,
    campaign_type,
    start_day,
    end_day
)
SELECT
    CAMPAIGN,
    DESCRIPTION,
    START_DAY,
    END_DAY
FROM bronze.campaign_desc;

-- silver.campaign_table | Truncate and load data from bronze
-- Renamed: CAMPAIGN -> campaign_id, DESCRIPTION -> campaign_type
TRUNCATE TABLE silver.campaign_table;

INSERT INTO silver.campaign_table (
    household_key,
    campaign_id,
    campaign_type
)
SELECT
    household_key,
    CAMPAIGN,
    DESCRIPTION
FROM bronze.campaign_table;

-- silver.coupon | Truncate and load deduplicated data from bronze
-- Renamed: CAMPAIGN -> campaign_id
TRUNCATE TABLE silver.coupon;

INSERT INTO silver.coupon (
    coupon_upc,
    product_id,
    campaign_id
)
SELECT DISTINCT
    COUPON_UPC,
    PRODUCT_ID,
    CAMPAIGN
FROM bronze.coupon;

-- silver.coupon_redempt | Truncate and load data from bronze
-- Renamed: DAY -> day_no, CAMPAIGN -> campaign_id
TRUNCATE TABLE silver.coupon_redempt;

INSERT INTO silver.coupon_redempt (
    household_key,
    day_no,
    coupon_upc,
    campaign_id
)
SELECT
    household_key,
    DAY,
    COUPON_UPC,
    CAMPAIGN
FROM bronze.coupon_redempt;


-- silver.causal_data | Truncate and load deduplicated and standardized data from bronze
-- Duplicate rule: keep non-zero display/mailer per (product_id, store_id, week_no)
-- Conflict rule: if mailer has both Interior Page Feature (A) and Front Page Feature (D), keep Front Page Feature
TRUNCATE TABLE silver.causal_data;

WITH deduped AS (
    SELECT
        PRODUCT_ID,
        STORE_ID,
        WEEK_NO,
        ISNULL(MAX(NULLIF(display, '0')), '0') AS display_code,
        ISNULL(
            CASE 
                WHEN MAX(CASE WHEN mailer = 'D' THEN 1 ELSE 0 END) = 1 THEN 'D'
                ELSE MAX(NULLIF(mailer, '0'))
            END, '0'
        ) AS mailer_code
    FROM bronze.causal_data
    GROUP BY PRODUCT_ID, STORE_ID, WEEK_NO
)
INSERT INTO silver.causal_data (
    product_id,
    store_id,
    week_no,
    display_desc,
    mailer_desc
)
SELECT
    PRODUCT_ID,
    STORE_ID,
    WEEK_NO,
    CASE display_code
        WHEN '0' THEN 'Not on Display'
        WHEN '1' THEN 'Store Front'
        WHEN '2' THEN 'Store Rear'
        WHEN '3' THEN 'Front End Cap'
        WHEN '4' THEN 'Mid-Aisle End Cap'
        WHEN '5' THEN 'Rear End Cap'
        WHEN '6' THEN 'Side-Aisle End Cap'
        WHEN '7' THEN 'In-Aisle'
        WHEN '9' THEN 'Secondary Location Display'
        WHEN 'A' THEN 'In-Shelf'
        ELSE 'n/a'
    END AS display_desc,
    CASE mailer_code
        WHEN '0' THEN 'Not on Ad'
        WHEN 'A' THEN 'Interior Page Feature'
        WHEN 'C' THEN 'Interior Page Line Item'
        WHEN 'D' THEN 'Front Page Feature'
        WHEN 'F' THEN 'Back Page Feature'
        WHEN 'H' THEN 'Wrap Front Feature'
        WHEN 'J' THEN 'Wrap Interior Coupon'
        WHEN 'L' THEN 'Wrap Back Feature'
        WHEN 'P' THEN 'Interior Page Coupon'
        WHEN 'X' THEN 'Free on Interior Page'
        WHEN 'Z' THEN 'Free on Front Page, Back Page or Wrap'
        ELSE 'n/a'
    END AS mailer_desc
FROM deduped;

-- silver.hh_demographic | Truncate and load standardized data from bronze
-- Standardization: marital status code -> description; 'Unknown' / 'None/Unknown' -> 'n/a'
TRUNCATE TABLE silver.hh_demographic;

INSERT INTO silver.hh_demographic (
    household_key,
    age_desc,
    marital_status,
    income_desc,
    homeowner_desc,
    hh_comp_desc,
    household_size_desc,
    kid_category_desc
)
SELECT
    household_key,
    AGE_DESC,
    CASE MARITAL_STATUS_CODE
        WHEN 'A' THEN 'Married'
        WHEN 'B' THEN 'Single'
        WHEN 'U' THEN 'n/a'
        ELSE 'n/a'
    END AS marital_status,
    INCOME_DESC,
    CASE WHEN HOMEOWNER_DESC = 'Unknown' THEN 'n/a' ELSE HOMEOWNER_DESC END AS homeowner_desc,
    CASE WHEN HH_COMP_DESC = 'Unknown' THEN 'n/a' ELSE HH_COMP_DESC END     AS hh_comp_desc,
    HOUSEHOLD_SIZE_DESC,
    CASE WHEN KID_CATEGORY_DESC = 'None/Unknown' THEN 'n/a' ELSE KID_CATEGORY_DESC END AS kid_category_desc
FROM bronze.hh_demographic;

-- silver.product | Truncate and load cleaned data from bronze 
-- Rules :
--   1) Empty text values and commodity_desc 'UNKNOWN' -> 'n/a' 
--   2) Multiple spaces -> single space, using CHAR(1)/CHAR(2) as temporary markers
--   3) curr_size_of_product: strip single leading symbol (- * : @ + ) ), add '0' before leading '.'
--      (baştaki tek sembolü at, baştaki '.' ile başlayan değerlerin önüne '0' ekle)
--      Parenthesized and letter-prefixed values are kept as-is 
--   4) Values containing '<' or '>' (e.g. '<=42P') are kept as-is 
TRUNCATE TABLE silver.product;

INSERT INTO silver.product (
    product_id,
    manufacturer,
    department,
    brand,
    commodity_desc,
    sub_commodity_desc,
    curr_size_of_product
)
SELECT
    p.PRODUCT_ID,
    p.MANUFACTURER,
    ISNULL(NULLIF(TRIM(p.DEPARTMENT), ''), 'n/a') AS department,
    p.BRAND,
    CASE 
        WHEN c.commodity_clean IN ('', 'UNKNOWN') THEN 'n/a' 
        ELSE c.commodity_clean 
    END AS commodity_desc,
    CASE 
        WHEN sc.sub_commodity_clean = '' THEN 'n/a' 
        ELSE sc.sub_commodity_clean 
    END AS sub_commodity_desc,
    CASE
        WHEN s2.size_clean = ''            THEN 'n/a'
        WHEN LEFT(s2.size_clean, 1) = '.'  THEN '0' + s2.size_clean
        ELSE s2.size_clean
    END AS curr_size_of_product
FROM bronze.product p
CROSS APPLY (
    SELECT REPLACE(REPLACE(REPLACE(TRIM(p.COMMODITY_DESC), ' ', CHAR(1) + CHAR(2)), CHAR(2) + CHAR(1), ''), CHAR(1) + CHAR(2), ' ') AS commodity_clean
) c
CROSS APPLY (
    SELECT REPLACE(REPLACE(REPLACE(TRIM(p.SUB_COMMODITY_DESC), ' ', CHAR(1) + CHAR(2)), CHAR(2) + CHAR(1), ''), CHAR(1) + CHAR(2), ' ') AS sub_commodity_clean
) sc
CROSS APPLY (
    SELECT TRIM(
        CASE 
            WHEN LEFT(p.CURR_SIZE_OF_PRODUCT, 1) IN ('-', '*', ':', '@', '+', ')')
                THEN SUBSTRING(p.CURR_SIZE_OF_PRODUCT, 2, LEN(p.CURR_SIZE_OF_PRODUCT))
            ELSE p.CURR_SIZE_OF_PRODUCT
        END
    ) AS size_stripped
) s1
CROSS APPLY (
    SELECT REPLACE(REPLACE(REPLACE(s1.size_stripped, ' ', CHAR(1) + CHAR(2)), CHAR(2) + CHAR(1), ''), CHAR(1) + CHAR(2), ' ') AS size_clean
) s2;

-- silver.transaction_data | Truncate and load standardized data from bronze 
-- Standardization (standardizasyon):
--   trans_time: HHMM integer -> TIME (HHMM  -> TIME. 2025 -> 20:25:00)
--   money columns: FLOAT -> DECIMAL(10,2) 
--   DAY -> day_no 
TRUNCATE TABLE silver.transaction_data;

INSERT INTO silver.transaction_data (
    household_key,
    basket_id,
    day_no,
    product_id,
    quantity,
    sales_value,
    store_id,
    retail_disc,
    trans_time,
    week_no,
    coupon_disc,
    coupon_match_disc
)
SELECT
    household_key,
    BASKET_ID,
    DAY,
    PRODUCT_ID,
    QUANTITY,
    CAST(SALES_VALUE       AS DECIMAL(10,2)),
    STORE_ID,
    CAST(RETAIL_DISC       AS DECIMAL(10,2)),
    TRY_CONVERT(TIME(0), STUFF(RIGHT('0000' + CAST(TRANS_TIME AS VARCHAR(4)), 4), 3, 0, ':')),
    WEEK_NO,
    CAST(COUPON_DISC       AS DECIMAL(10,2)),
    CAST(COUPON_MATCH_DISC AS DECIMAL(10,2))
FROM bronze.transaction_data;