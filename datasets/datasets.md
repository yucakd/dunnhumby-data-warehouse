# 📦 Source Datasets

The warehouse is built on the **Dunnhumby "The Complete Journey"** dataset: two years of grocery shopping from **2,500 frequent-shopper households** at a retailer, including every purchase (not just selected categories), plus demographics for some households and direct-marketing (campaign and coupon) history.

> ℹ️ The raw CSV files are **not** included in this repository (size and license). Download them from the links below and place them in one folder, then update the file paths in `proc_load_bronze.sql`.

## Files at a glance

| # | File | What it contains | Rows | Download |
|---|------|------------------|-----:|----------|
| 1 | `transaction_data.csv` | Every product purchased, one row per receipt line | 2,595,732 | [Link](<LINK_1>) |
| 2 | `product.csv` | Product catalog (department, brand, commodity, size) | 92,353 | [Link](<LINK_2>) |
| 3 | `hh_demographic.csv` | Household demographics (only for a subset of households) | 801 | [Link](<LINK_3>) |
| 4 | `campaign_desc.csv` | Campaign type and start/end day | 30 | [Link](<LINK_4>) |
| 5 | `campaign_table.csv` | Which households received which campaign | 7,208 | [Link](<LINK_5>) |
| 6 | `coupon.csv` | Coupons per campaign and the products they are valid for | 124,548 | [Link](<LINK_6>) |
| 7 | `coupon_redempt.csv` | Coupons redeemed by each household | 2,318 | [Link](<LINK_7>) |
| 8 | `causal_data.csv` | Products featured in the weekly mailer or an in-store display, by store and week | 36,786,524 | [Link](<LINK_8>) |

## How the tables relate

```mermaid
erDiagram
    hh_demographic ||--o{ transaction_data : "household_key"
    hh_demographic ||--o{ campaign_table   : "household_key"
    hh_demographic ||--o{ coupon_redempt   : "household_key"
    product        ||--o{ transaction_data : "PRODUCT_ID"
    product        ||--o{ coupon           : "PRODUCT_ID"
    product        ||--o{ causal_data      : "PRODUCT_ID"
    campaign_desc  ||--o{ campaign_table   : "CAMPAIGN"
    campaign_desc  ||--o{ coupon           : "CAMPAIGN"
    campaign_desc  ||--o{ coupon_redempt   : "CAMPAIGN"
    coupon         ||--o{ coupon_redempt   : "COUPON_UPC + CAMPAIGN"
```

**Key columns:** `household_key` (household), `PRODUCT_ID` (product), `CAMPAIGN` (campaign), `COUPON_UPC` (coupon, only unique together with `CAMPAIGN`). `causal_data` links to sales through `PRODUCT_ID` + `STORE_ID` + `WEEK_NO`.

## Column reference

<details>
<summary><b>transaction_data</b> – sales at receipt-line level</summary>

| Column | Description |
|---|---|
| `household_key` | Uniquely identifies each household |
| `BASKET_ID` | Uniquely identifies a purchase occasion |
| `DAY` | Day of the transaction (study day counter, 1 to 711) |
| `PRODUCT_ID` | Uniquely identifies each product |
| `QUANTITY` | Number of products purchased in the trip |
| `SALES_VALUE` | Amount the retailer receives from the sale (after coupon match and loyalty discounts) |
| `STORE_ID` | Identifies the store |
| `RETAIL_DISC` | Discount from the retailer's loyalty card program |
| `TRANS_TIME` | Time of day, stored as HHMM |
| `WEEK_NO` | Week of the transaction (1 to 102) |
| `COUPON_DISC` | Discount from a manufacturer coupon |
| `COUPON_MATCH_DISC` | Discount from the retailer's match of a manufacturer coupon |

</details>

<details>
<summary><b>product</b> – product catalog</summary>

| Column | Description |
|---|---|
| `PRODUCT_ID` | Uniquely identifies each product |
| `MANUFACTURER` | Code that links products of the same manufacturer |
| `DEPARTMENT` | Groups similar products together |
| `BRAND` | Private or National label brand |
| `COMMODITY_DESC` | Groups similar products at a lower level |
| `SUB_COMMODITY_DESC` | Groups similar products at the lowest level |
| `CURR_SIZE_OF_PRODUCT` | Package size (not available for all products) |

</details>

<details>
<summary><b>hh_demographic</b> – household demographics</summary>

| Column | Description |
|---|---|
| `household_key` | Uniquely identifies each household |
| `AGE_DESC` | Estimated age range |
| `MARITAL_STATUS_CODE` | A = Married, B = Single, U = Unknown |
| `INCOME_DESC` | Household income range |
| `HOMEOWNER_DESC` | Homeowner, renter, etc. |
| `HH_COMP_DESC` | Household composition |
| `HOUSEHOLD_SIZE_DESC` | Household size, up to 5+ |
| `KID_CATEGORY_DESC` | Number of children, up to 3+ |

</details>

<details>
<summary><b>campaign_desc</b> – campaign definitions</summary>

| Column | Description |
|---|---|
| `CAMPAIGN` | Uniquely identifies each campaign (1 to 30) |
| `DESCRIPTION` | Campaign type: TypeA, TypeB or TypeC |
| `START_DAY` | First day of the campaign |
| `END_DAY` | Last day of the campaign |

</details>

<details>
<summary><b>campaign_table</b> – campaigns received by each household</summary>

| Column | Description |
|---|---|
| `household_key` | Uniquely identifies each household |
| `CAMPAIGN` | Campaign received |
| `DESCRIPTION` | Campaign type |

</details>

<details>
<summary><b>coupon</b> – coupons and the products they cover</summary>

| Column | Description |
|---|---|
| `CAMPAIGN` | Campaign that sent the coupon |
| `COUPON_UPC` | Uniquely identifies each coupon (within a campaign) |
| `PRODUCT_ID` | Product the coupon can be redeemed for |

For TypeA campaigns this table is the pool of possible coupons (each household received 16 of them). For TypeB and TypeC every participating household received all coupons of the campaign.

</details>

<details>
<summary><b>coupon_redempt</b> – redeemed coupons</summary>

| Column | Description |
|---|---|
| `household_key` | Household that redeemed the coupon |
| `DAY` | Day of the redemption |
| `COUPON_UPC` | Coupon redeemed |
| `CAMPAIGN` | Campaign of the coupon |

</details>

<details>
<summary><b>causal_data</b> – in-store display and mailer promotions</summary>

| Column | Description |
|---|---|
| `PRODUCT_ID` | Product |
| `STORE_ID` | Store |
| `WEEK_NO` | Week |
| `display` | Display location (0 not on display, 1 store front, 2 store rear, 3 front end cap, 4 mid-aisle end cap, 5 rear end cap, 6 side-aisle end cap, 7 in-aisle, 9 secondary location, A in-shelf) |
| `mailer` | Mailer location (0 not on ad, A interior page feature, C interior page line item, D front page feature, F back page feature, H wrap front feature, J wrap interior coupon, L wrap back feature, P interior page coupon, X free on interior page, Z free on front page, back page or wrap) |

</details>

## Source and license

Dataset provided by **dunnhumby** ([Source Files](<SOURCE_LINK>)). Please review the dataset terms of use before reusing or redistributing the data.
