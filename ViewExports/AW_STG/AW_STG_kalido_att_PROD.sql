
CREATE VIEW kalido.att_PROD 
AS

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PRODUCT

	/*UNION 

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.Product*/

	UNION 

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.Product	

	UNION 

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.Product	

	UNION 

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_hk.Product

	UNION 
--Vault
	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.Product	

	UNION 
	--premium SG, LB and HK product codes
	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_sg.product

	UNION
	-- Vladimir Savchuk - 2022-22-09 - added for Openbox 
	SELECT  DISTINCT
		ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
		ProductName COLLATE DATABASE_DEFAULT AS be_name
	FROM EDW_Staging.openbox.Product
	WHERE ProductCode NOT IN (SELECT ProductCode FROM edw_staging.genius.PRODUCT) -- This avoids unecessary Uppercasing in common dimensions

	UNION 

	SELECT  DISTINCT
			ProductCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_au.product

