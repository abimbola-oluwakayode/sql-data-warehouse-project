
SELECT DB_NAME() AS current_database;

USE DataWarehouse;

SELECT name
FROM sys.schemas
WHERE name = 'silver';

SELECT name
FROM sys.schemas
WHERE name IN ('bronze', 'silver', 'gold');

SELECT DB_NAME() AS Current_Database,
       SCHEMA_ID('silver') AS Silver_Schema_ID;


SELECT TOP 10 *
FROM bronze.crm_cust_info;

EXEC bronze.load_bronze

-- Check For NULLS or Duplicates in the Primary Key
-- Expectation: No Result
 SELECT 
cst_id,
COUNT(*)
FROM bronze.crm_cust_info
GROUP BY cst_id 
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Check For NULLS or Duplicates in the Primary Key
-- Expectation: No Result

SELECT 
cst_id,
COUNT(*)
FROM silver.crm_cust_info
GROUP BY cst_id 
HAVING COUNT(*) > 1 OR cst_id IS NULL;

--------------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>




--- Checking for unwanted spaces
SELECT cst_firstname
FROM bronze.crm_cust_info cci 
WHERE cci.cst_firstname  != TRIM(cci.cst_firstname )


--- Checking for unwanted spaces
SELECT cst_firstname
FROM silver.crm_cust_info cci 
WHERE cci.cst_firstname  != TRIM(cci.cst_firstname )


--------------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>
SELECT
cst_id,
cst_key,
TRIM(cst_first_name) AS cst_firstname,
TRIM(cst_last_name) AS cst_lastname,
cst_gndr,
cst_create_date

-- Data Standardization & ConsistencY
SELECT DISTINCT cst_gndr
FROM bronze.crm_cust_info cci 

SELECT DISTINCT cst_marital_status
FROM bronze.crm_cust_info cci 

SELECT DISTINCT cst_gndr
FROM silver.crm_cust_info cci 

SELECT DISTINCT cst_marital_status
FROM silver.crm_cust_info cci 



--------------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT cst_id) AS unique_customer_ids,
    SUM(
        CASE WHEN cst_id IS NULL THEN 1 ELSE 0 END
    ) AS null_customer_ids
FROM silver.crm_cust_info;


--------------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>

--------------------------------------->>>>>>>>>>>>>>>>>>>>>>>>>>

-------------------------------------------
----Cheching for Nulls or Duplicate in Primary Key

SELECT
prd_id,
COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL