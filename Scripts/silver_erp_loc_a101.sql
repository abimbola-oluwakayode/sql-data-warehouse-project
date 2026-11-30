INSERT INTO silver.erp_loc_a101 (
cid, 
cntry
)

SELECT 
REPLACE(cid, '-', '') AS cid,
CASE WHEN TRIM(REPLACE(cntry, CHAR(13), '')) = 'DE' THEN 'Germany'
	 WHEN TRIM(REPLACE(cntry, CHAR(13), '')) IN ('US', 'USA') THEN 'United States'
	 WHEN TRIM(REPLACE(cntry, CHAR(13), '')) = '' OR cntry IS NULL THEN 'N/A'
	 ELSE TRIM(REPLACE(cntry, CHAR(13), ''))
END As cntry --- Normalized gender values and aremoved hidden characters
FROM silver.erp_loc_a101


