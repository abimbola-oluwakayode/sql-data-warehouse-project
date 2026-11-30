INSERT INTO silver.erp_cust_az12 (
cid, 
bdate, 
gen
)
SELECT 
CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING (cid, 4, LEN(cid))
	 ELSE cid
END AS cid,
CASE WHEN bdate > GETDATE() THEN NULL
	 ELSE bdate
END AS bdate, --- Set future birthdates to NULL
CASE
        WHEN UPPER(TRIM(REPLACE(gen, CHAR(13), '')))
            IN ('F', 'FEMALE') THEN 'Female'

        WHEN UPPER(TRIM(REPLACE(gen, CHAR(13), '')))
            IN ('M', 'MALE') THEN 'Male'

        ELSE 'N/A'
    END AS gen --- Normalized gender values and aremoved hidden characters
FROM bronze.erp_cust_az12

