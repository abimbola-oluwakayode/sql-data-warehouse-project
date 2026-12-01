# SQL Data Warehouse — Data Catalog

This catalog documents the structure, purpose and business meaning of the data in my SQL Server warehouse. The project integrates CRM and ERP CSV files using a Bronze, Silver and Gold medallion architecture.

**Database:** `DataWarehouse`  
**Platform:** Microsoft SQL Server in Docker  
**Catalog scope:** 6 Bronze tables, 6 Silver tables and 3 Gold views (based on the supplied Gold SQL definitions).

## Layer overview

| Layer | Purpose | Objects | Loading method |
|---|---|---|---|
| Bronze | Preserve source records for staging and inspection. | 6 tables | CSV ingestion using `bronze.load_bronze` and `BULK INSERT`. |
| Silver | Clean, standardize and prepare data for integration. | 6 tables | Full refresh using `silver.load_silver` and `INSERT INTO ... SELECT`. |
| Gold | Present integrated dimensions and sales measures for analysis. | 3 logical views | SQL views over Silver and related dimensions. |

**Data flow:** CRM/ERP CSV files → Bronze → Silver → Gold → analytics and reporting.

## Schema verification notes

- Bronze column names reflect the published `bronze_ddl.sql`, including `cst_fristname` and `cst_materila_status`. Your later SQL uses corrected names; check the live schema and update these entries if renamed.
- The published `silver_ddl.sql` has an incomplete product table definition. The Silver product types are therefore taken from the tutorial reference and your transformation code; verify them against SQL Server.
- All three Gold view definitions follow the SQL supplied for this project, including `product_cost`, `sales_quantity` and `sales_price`. The definitions have been reviewed, but actual deployment and live column types have not been verified.
- `ROW_NUMBER()` returns `BIGINT` in SQL Server. These view-generated keys are not persisted and may change when underlying rows change. Keys described here are logical relationships, not enforced constraints on views.
- Monetary amounts are whole units as stored in the source schema; the currency is not established by the supplied SQL.
- Descriptions explain intended transformation rules, not proof that all quality checks have passed.

## Bronze layer — raw data

The Bronze layer loads the six source files with minimal transformation. Records may contain missing values, duplicates, inconsistent codes and CSV control characters.

### `bronze.crm_cust_info`

Raw customer master records from CRM; duplicate and missing IDs may occur.

**Source:** `source_crm/cust_info.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `cst_id` | `INT` | Customer identifier from CRM. |
| `cst_key` | `NVARCHAR(50)` | Business customer code used to match ERP customer records. |
| `cst_fristname` | `NVARCHAR(50)` | Customer given name; may contain extra spaces. Published DDL uses this spelling. |
| `cst_lastname` | `NVARCHAR(50)` | Customer family name as received. |
| `cst_materila_status` | `NVARCHAR(50)` | Raw marital status code. Published DDL uses this spelling. |
| `cst_gndr` | `NVARCHAR(50)` | Raw gender code. |
| `cst_create_date` | `DATE` | Date the customer record was created. |

### `bronze.crm_prd_info`

Raw product records, including historical versions.

**Source:** `source_crm/prd_info.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `prd_id` | `INT` | Source identifier for a product record. |
| `prd_key` | `NVARCHAR(50)` | Composite code containing category and product identifiers. |
| `prd_nm` | `NVARCHAR(50)` | Product name as received. |
| `prd_cost` | `INT` | Product cost in whole monetary units; may be missing. |
| `prd_line` | `NVARCHAR(50)` | Abbreviated product line. |
| `prd_start_dt` | `DATETIME` | Beginning of the product version’s validity. |
| `prd_end_dt` | `DATETIME` | End of the product version’s validity as supplied. |

### `bronze.crm_sales_details`

Raw CRM sales line records.

**Source:** `source_crm/sales_details.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `sls_ord_num` | `NVARCHAR(50)` | Order reference; may repeat across line items. |
| `sls_prd_key` | `NVARCHAR(50)` | Product business code on the sale. |
| `sls_cust_id` | `INT` | CRM customer identifier on the sale. |
| `sls_order_dt` | `INT` | Order date encoded as YYYYMMDD; may be invalid. |
| `sls_ship_dt` | `INT` | Shipping date encoded as YYYYMMDD. |
| `sls_due_dt` | `INT` | Due date encoded as YYYYMMDD. |
| `sls_sales` | `INT` | Reported line sales amount; may be invalid or inconsistent. |
| `sls_quantity` | `INT` | Reported number of units ordered. |
| `sls_price` | `INT` | Reported selling price per unit. |

### `bronze.erp_cust_az12`

Additional customer attributes from ERP.

**Source:** `source_erp/cust_az12.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `cid` | `NVARCHAR(50)` | ERP customer code; may contain a NAS prefix. |
| `bdate` | `DATE` | Reported date of birth. |
| `gen` | `NVARCHAR(50)` | Raw gender text or abbreviation; may contain control characters. |

### `bronze.erp_loc_a101`

Customer country information from ERP.

**Source:** `source_erp/loc_a101.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `cid` | `NVARCHAR(50)` | ERP customer code; may contain hyphens. |
| `cntry` | `NVARCHAR(50)` | Country name or abbreviation; may be blank or contain carriage returns. |

### `bronze.erp_px_cat_g1v2`

Product classification and maintenance attributes from ERP.

**Source:** `source_erp/px_cat_g1v2.csv`

| Column name | SQL Server data type | Description |
|---|---|---|
| `id` | `NVARCHAR(50)` | Category identifier used to enrich CRM products. |
| `cat` | `NVARCHAR(50)` | Broad product classification. |
| `subcat` | `NVARCHAR(50)` | More specific classification within the category. |
| `maintenance` | `NVARCHAR(50)` | Maintenance requirement indicator as supplied. |

## Silver layer — cleaned data

The Silver layer applies the transformation rules before exposing data to the Gold model. The load procedure truncates and reloads the tables from Bronze. Each table includes an insertion timestamp.

### `silver.crm_cust_info`

Cleaned CRM customer master. Intended grain: one row per non-null customer ID, keeping the latest creation date.

**Source:** `bronze.crm_cust_info`  
**Transformations:** Remove duplicate and missing IDs using ROW_NUMBER; trim names; map gender and marital status codes.

| Column name | SQL Server data type | Description |
|---|---|---|
| `cst_id` | `INT` | CRM customer ID; expected unique and non-null. |
| `cst_key` | `NVARCHAR(50)` | Customer business code for integration with ERP. |
| `cst_firstname` | `NVARCHAR(50)` | Cleaned given name. |
| `cst_lastname` | `NVARCHAR(50)` | Cleaned family name. |
| `cst_marital_status` | `NVARCHAR(50)` | Standard marital status: Single, Married or N/A. |
| `cst_gndr` | `NVARCHAR(50)` | Standard CRM gender: Female, Male or N/A. |
| `cst_create_date` | `DATE` | Original customer creation date. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

### `silver.crm_prd_info`

Cleaned product records retaining versions for date-based filtering.

**Source:** `bronze.crm_prd_info`  
**Transformations:** Split composite product key; replace missing cost with 0; map product lines; derive end date from the next start date using LEAD. Types below follow the tutorial reference and need live verification.

| Column name | SQL Server data type | Description |
|---|---|---|
| `prd_id` | `INT` | Original CRM product record ID. |
| `cat_id` | `NVARCHAR(50)` | Category code extracted from the first five characters; hyphen replaced by underscore. |
| `prd_key` | `NVARCHAR(50)` | Product business code extracted after the category prefix. |
| `prd_nm` | `NVARCHAR(50)` | Product display name. |
| `prd_cost` | `INT` | Product cost; missing source costs mapped to 0 in the project. |
| `prd_line` | `NVARCHAR(50)` | Expanded product line: Mountain, Road, Other Sales, Touring or N/A. |
| `prd_start_dt` | `DATE` | Start date of the product version. |
| `prd_end_dt` | `DATE` | Day before the next version starts; NULL identifies the latest version. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

### `silver.crm_sales_details`

Transformed sales line records for reporting.

**Source:** `bronze.crm_sales_details`  
**Transformations:** Convert encoded dates to DATE; correct sales and unit price using quantity and existing values. Validate unresolved invalid dates, quantities and amounts.

| Column name | SQL Server data type | Description |
|---|---|---|
| `sls_ord_num` | `NVARCHAR(50)` | Sales order number; not a unique line identifier. |
| `sls_prd_key` | `NVARCHAR(50)` | Product business code for joining to the product dimension. |
| `sls_cust_id` | `INT` | CRM customer ID for joining to the customer dimension. |
| `sls_order_dt` | `DATE` | Converted order date. |
| `sls_ship_dt` | `DATE` | Converted shipping date. |
| `sls_due_dt` | `DATE` | Converted due date. |
| `sls_sales` | `INT` | Line sales amount after business-rule corrections. |
| `sls_quantity` | `INT` | Number of units; source quantity is retained and checked. |
| `sls_price` | `INT` | Unit selling price; derived from sales divided by quantity when needed. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

### `silver.erp_cust_az12`

Standardized supplementary ERP customer attributes.

**Source:** `bronze.erp_cust_az12`  
**Transformations:** Remove NAS prefix, replace future birthdates with NULL, remove carriage returns and standardize gender.

| Column name | SQL Server data type | Description |
|---|---|---|
| `cid` | `NVARCHAR(50)` | Normalized ERP customer business code. |
| `bdate` | `DATE` | Date of birth; future dates replaced with NULL. |
| `gen` | `NVARCHAR(50)` | Standard ERP gender: Female, Male or N/A. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

### `silver.erp_loc_a101`

Standardized ERP customer geography.

**Source:** `bronze.erp_loc_a101`  
**Transformations:** Remove hyphens from customer codes; remove carriage returns; map DE, US and USA to full names; map missing countries to N/A.

| Column name | SQL Server data type | Description |
|---|---|---|
| `cid` | `NVARCHAR(50)` | Normalized customer business code. |
| `cntry` | `NVARCHAR(50)` | Standardized country name or N/A. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

### `silver.erp_px_cat_g1v2`

Cleaned category lookup for product enrichment.

**Source:** `bronze.erp_px_cat_g1v2`  
**Transformations:** Trim maintenance values and remove hidden carriage returns.

| Column name | SQL Server data type | Description |
|---|---|---|
| `id` | `NVARCHAR(50)` | Category code used to join with crm_prd_info.cat_id. |
| `cat` | `NVARCHAR(50)` | Product category name. |
| `subcat` | `NVARCHAR(50)` | Product subcategory name. |
| `maintenance` | `NVARCHAR(50)` | Cleaned maintenance indicator, such as Yes or No. |
| `dwh_create_date` | `DATETIME2(7)` | Timestamp when the row is inserted into Silver; defaults to GETDATE(). |

## Gold layer — business-ready data

The Gold layer integrates cleaned CRM and ERP data into a star schema, with customer and product dimensions providing context for sales transactions.

### `gold.dim_customers`

Customer dimension integrating CRM identity and ERP demographics and geography.

**Grain:** One row per customer ID (intended; validate join uniqueness).  
**Lineage:** silver.crm_cust_info + silver.erp_cust_az12 + silver.erp_loc_a101

| Column name | SQL Server data type | Description |
|---|---|---|
| `customer_key` | `BIGINT` | Warehouse-generated customer identifier using ROW_NUMBER ordered by cst_id. |
| `customer_id` | `INT` | Original CRM customer identifier. |
| `customer_number` | `NVARCHAR(50)` | Business customer code used across source systems. |
| `first_name` | `NVARCHAR(50)` | Cleaned customer given name. |
| `last_name` | `NVARCHAR(50)` | Cleaned customer family name. |
| `country` | `NVARCHAR(50)` | Country from the ERP location lookup; may be NULL if unmatched. |
| `birthdate` | `DATE` | Birth date from ERP; may be NULL. |
| `marital_status` | `NVARCHAR(50)` | Standard CRM marital status. |
| `gender` | `NVARCHAR(50)` | CRM gender when known; otherwise ERP gender or N/A. |
| `create_date` | `DATE` | Date the original CRM customer record was created. |

### `gold.dim_products`

Current product dimension enriched with ERP category attributes.

**Grain:** One row per current product business code (intended; validate uniqueness).  
**Lineage:** silver.crm_prd_info + silver.erp_px_cat_g1v2; prd_end_dt IS NULL

| Column name | SQL Server data type | Description |
|---|---|---|
| `product_key` | `BIGINT` | Generated identifier using ROW_NUMBER ordered by product start date and key. |
| `product_id` | `INT` | Source product record identifier. |
| `product_number` | `NVARCHAR(50)` | Product business code used to join sales. |
| `product_name` | `NVARCHAR(50)` | Descriptive product name. |
| `category_id` | `NVARCHAR(50)` | Category code used for ERP enrichment. |
| `category` | `NVARCHAR(50)` | High-level product classification. |
| `subcategory` | `NVARCHAR(50)` | Detailed product classification. |
| `maintenance` | `NVARCHAR(50)` | Maintenance requirement indicator. |
| `product_cost` | `INT` | Product cost in whole monetary units; distinct from selling price. Uses the alias in your query. |
| `product_line` | `NVARCHAR(50)` | Expanded product line name. |
| `start_date` | `DATE` | Start of the current product version; type based on reference Silver DDL. |

### `gold.fact_sales`

Sales fact view linking line-level sales measures to the two dimensions, based on the supplied `CREATE OR ALTER VIEW` definition.

**Grain:** One row per source sales line, assuming both dimension joins match at most one row.  
**Lineage:** silver.crm_sales_details + gold.dim_products + gold.dim_customers

| Column name | SQL Server data type | Description |
|---|---|---|
| `order_number` | `NVARCHAR(50)` | Sales order reference; may occur on multiple lines. |
| `product_key` | `BIGINT` | Logical foreign key to dim_products; NULL if no matching product. |
| `customer_key` | `BIGINT` | Logical foreign key to dim_customers; NULL if no matching customer. |
| `order_date` | `DATE` | Date the order was placed. |
| `shipping_date` | `DATE` | Date the order was shipped. |
| `due_date` | `DATE` | Due date recorded for the order. |
| `sales_amount` | `INT` | Sales amount for the line in whole monetary units, sourced from sls_sales. |
| `sales_quantity` | `INT` | Units ordered on the line, sourced from sls_quantity. |
| `sales_price` | `INT` | Selling price per unit in whole monetary units, sourced from sls_price. |

## Gold star schema relationships

| Dimension | Fact reference | Business-key lookup | Relationship |
|---|---|---|---|
| `dim_customers.customer_key` | `fact_sales.customer_key` | `sls_cust_id = customer_id` | One-to-many (intended) |
| `dim_products.product_key` | `fact_sales.product_key` | `sls_prd_key = product_number` | One-to-many (intended) |

The fact view uses left joins so sales lines without dimension matches remain visible. Validate uniqueness on both dimensions and check for unmatched keys. Since the product dimension includes only current product versions, the fact view links historical sales to current product attributes rather than to the product version valid on the sale date.

## Data quality checks

| Area | Validation |
|---|---|
| Customer master | No duplicate or NULL customer IDs after deduplication. |
| Product records | Valid category and product codes, non-negative cost, consistent version dates. |
| Sales | Valid dates; positive quantities, prices and sales; sales = quantity × price where applicable. |
| ERP attributes | Standard country and gender values; no unintended carriage returns; no future birthdates. |
| Gold dimensions | Unique business keys at the intended grain; no unexpected join multiplication. |
| Gold fact | Reconcile sales row counts and investigate missing dimension matches. |

## Verify column names and data types in SQL Server

Run this in DBeaver against `DataWarehouse` before finalizing the catalog. It returns the actual column metadata for all three schemas.

```sql
SELECT
    TABLE_SCHEMA AS layer,
    TABLE_NAME AS object_name,
    ORDINAL_POSITION AS column_position,
    COLUMN_NAME AS column_name,
    DATA_TYPE AS data_type,
    CHARACTER_MAXIMUM_LENGTH AS character_length,
    NUMERIC_PRECISION AS numeric_precision,
    NUMERIC_SCALE AS numeric_scale,
    DATETIME_PRECISION AS datetime_precision,
    IS_NULLABLE AS is_nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA IN ('bronze', 'silver', 'gold')
ORDER BY CASE TABLE_SCHEMA
    WHEN 'bronze' THEN 1
    WHEN 'silver' THEN 2
    WHEN 'gold' THEN 3
END, TABLE_NAME, ORDINAL_POSITION;
```

## References and attribution

- [My project repository](https://github.com/abimbola-oluwakayode/sql-data-warehouse-project)
- [Published Bronze DDL](https://github.com/abimbola-oluwakayode/sql-data-warehouse-project/blob/main/Scripts/bronze_ddl.sql)
- [Published Silver DDL](https://github.com/abimbola-oluwakayode/sql-data-warehouse-project/blob/main/Scripts/silver_ddl.sql)
- [Data With Baraa — original tutorial project](https://github.com/DataWithBaraa/sql-data-warehouse-project)
- [Reference Silver DDL](https://github.com/DataWithBaraa/sql-data-warehouse-project/blob/main/03_scripts/silver/ddl_silver.sql)
- [Reference Gold views](https://github.com/DataWithBaraa/sql-data-warehouse-project/blob/main/03_scripts/gold/ddl_gold.sql)

The catalog also uses the SQL transformation and all three Gold view definitions developed during my own implementation. The reference links provide attribution and context; the supplied Gold SQL takes precedence for column names and lineage.
