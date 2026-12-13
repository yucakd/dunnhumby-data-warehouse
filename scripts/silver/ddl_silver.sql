/*
===============================================================================
DDL Script: Create Silver Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'silver' schema, dropping existing tables
    if they already exist.
      Run this script to re-define the DDL structure of 'silver' Tables

Naming Convention:
    All column names are lowercase snake_case.
    campaign   -> campaign_id
    description (campaign type) -> campaign_type
    day        -> day_no
===============================================================================
*/

USE DunnhumbyDataWarehouse;
GO


-- silver.transaction_data | Recreate table with snake_case names, TIME and DECIMAL types (snake_case adlar, TIME ve DECIMAL tipleriyle tabloyu yeniden oluştur)
IF OBJECT_ID('silver.transaction_data', 'U') IS NOT NULL
    DROP TABLE silver.transaction_data;
GO
CREATE TABLE silver.transaction_data (
    household_key       INT,
    basket_id           BIGINT,
    day_no              INT,
    product_id          INT,
    quantity            INT,
    sales_value         DECIMAL(10,2),
    store_id            INT,
    retail_disc         DECIMAL(10,2),
    trans_time          TIME(0),
    week_no             INT,
    coupon_disc         DECIMAL(10,2),
    coupon_match_disc   DECIMAL(10,2)
);
GO

-- silver.product | Recreate table with snake_case column names
IF OBJECT_ID('silver.product', 'U') IS NOT NULL
    DROP TABLE silver.product;
GO
CREATE TABLE silver.product (
    product_id              INT,
    manufacturer            INT,
    department              NVARCHAR(50),
    brand                   NVARCHAR(50),
    commodity_desc          NVARCHAR(50),
    sub_commodity_desc      NVARCHAR(50),
    curr_size_of_product    NVARCHAR(50)
);
GO

-- silver.hh_demographic | Recreate table with snake_case column names
IF OBJECT_ID('silver.hh_demographic', 'U') IS NOT NULL
    DROP TABLE silver.hh_demographic;
GO
CREATE TABLE silver.hh_demographic (
    household_key       INT,
    age_desc            NVARCHAR(50),
    marital_status      NVARCHAR(50),
    income_desc         NVARCHAR(50),
    homeowner_desc      NVARCHAR(50),
    hh_comp_desc        NVARCHAR(50),
    household_size_desc NVARCHAR(50),
    kid_category_desc   NVARCHAR(50)
);
GO

-- silver.campaign_desc | Recreate table with snake_case column names (campaign_id, campaign_type)
IF OBJECT_ID('silver.campaign_desc', 'U') IS NOT NULL
    DROP TABLE silver.campaign_desc;
GO
CREATE TABLE silver.campaign_desc (
    campaign_id     INT,
    campaign_type   NVARCHAR(50),
    start_day       INT,
    end_day         INT
);
GO

-- silver.campaign_table | Recreate table with snake_case column names (campaign_id, campaign_type)
IF OBJECT_ID('silver.campaign_table', 'U') IS NOT NULL
    DROP TABLE silver.campaign_table;
GO
CREATE TABLE silver.campaign_table (
    household_key   INT,
    campaign_id     INT,
    campaign_type   NVARCHAR(50)
);
GO

-- silver.coupon | Recreate table with snake_case column names (campaign_id)
IF OBJECT_ID('silver.coupon', 'U') IS NOT NULL
    DROP TABLE silver.coupon;
GO
CREATE TABLE silver.coupon (
    coupon_upc      NVARCHAR(50),
    product_id      INT,
    campaign_id     INT
);
GO

-- silver.coupon_redempt | Recreate table with snake_case column names (day_no, campaign_id)
IF OBJECT_ID('silver.coupon_redempt', 'U') IS NOT NULL
    DROP TABLE silver.coupon_redempt;
GO
CREATE TABLE silver.coupon_redempt (
    household_key   INT,
    day_no          INT,
    coupon_upc      NVARCHAR(50),
    campaign_id     INT
);
GO

-- silver.causal_data | Recreate table with snake_case column names
IF OBJECT_ID('silver.causal_data', 'U') IS NOT NULL
    DROP TABLE silver.causal_data;
GO
CREATE TABLE silver.causal_data (
    product_id   INT,
    store_id     INT,
    week_no      INT,
    display_desc NVARCHAR(50),
    mailer_desc  NVARCHAR(50)
);
GO