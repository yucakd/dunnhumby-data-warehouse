/*
===============================================================================
DDL Script: Create Bronze Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'bronze' schema, dropping existing tables
    if they already exist.
      Run this script to re-define the DDL structure of 'bronze' Tables
===============================================================================
*/


USE DunnhumbyDataWarehouse;
GO

IF OBJECT_ID('bronze.transaction_data', 'U') IS NOT NULL
    DROP TABLE bronze.transaction_data;
GO
CREATE TABLE bronze.transaction_data (
    household_key       INT,
    BASKET_ID           BIGINT,
    DAY                 INT,
    PRODUCT_ID          INT,
    QUANTITY            INT,
    SALES_VALUE         FLOAT,
    STORE_ID            INT,
    RETAIL_DISC         FLOAT,
    TRANS_TIME          INT,
    WEEK_NO             INT,
    COUPON_DISC         FLOAT,
    COUPON_MATCH_DISC   FLOAT
);
GO

IF OBJECT_ID('bronze.product', 'U') IS NOT NULL
    DROP TABLE bronze.product;
GO
CREATE TABLE bronze.product (
    PRODUCT_ID              INT,
    MANUFACTURER            INT,
    DEPARTMENT              NVARCHAR(50),
    BRAND                   NVARCHAR(50),
    COMMODITY_DESC          NVARCHAR(50),
    SUB_COMMODITY_DESC      NVARCHAR(50),
    CURR_SIZE_OF_PRODUCT    NVARCHAR(50)
);
GO

IF OBJECT_ID('bronze.hh_demographic', 'U') IS NOT NULL
    DROP TABLE bronze.hh_demographic;
GO
CREATE TABLE bronze.hh_demographic (
    AGE_DESC                NVARCHAR(50),
    MARITAL_STATUS_CODE     NVARCHAR(50),
    INCOME_DESC             NVARCHAR(50),
    HOMEOWNER_DESC          NVARCHAR(50),
    HH_COMP_DESC            NVARCHAR(50),
    HOUSEHOLD_SIZE_DESC     NVARCHAR(50),
    KID_CATEGORY_DESC       NVARCHAR(50),
    household_key           INT
);
GO

IF OBJECT_ID('bronze.campaign_desc', 'U') IS NOT NULL
    DROP TABLE bronze.campaign_desc;
GO
CREATE TABLE bronze.campaign_desc (
    DESCRIPTION     NVARCHAR(50),
    CAMPAIGN        INT,
    START_DAY       INT,
    END_DAY         INT
);
GO

IF OBJECT_ID('bronze.campaign_table', 'U') IS NOT NULL
    DROP TABLE bronze.campaign_table;
GO
CREATE TABLE bronze.campaign_table (
    DESCRIPTION     NVARCHAR(50),
    household_key   INT,
    CAMPAIGN        INT
);
GO

IF OBJECT_ID('bronze.coupon', 'U') IS NOT NULL
    DROP TABLE bronze.coupon;
GO
CREATE TABLE bronze.coupon (
    COUPON_UPC      NVARCHAR(50),
    PRODUCT_ID      INT,
    CAMPAIGN        INT
);
GO

IF OBJECT_ID('bronze.coupon_redempt', 'U') IS NOT NULL
    DROP TABLE bronze.coupon_redempt;
GO
CREATE TABLE bronze.coupon_redempt (
    household_key   INT,
    DAY             INT,
    COUPON_UPC      NVARCHAR(50),
    CAMPAIGN        INT
);
GO

IF OBJECT_ID('bronze.causal_data', 'U') IS NOT NULL
    DROP TABLE bronze.causal_data;
GO
CREATE TABLE bronze.causal_data (
    PRODUCT_ID      INT,
    STORE_ID        INT,
    WEEK_NO         INT,
    display         NVARCHAR(50),
    mailer          NVARCHAR(50)
);
GO