
CREATE VIEW kalido.att_PROD_GRP
AS

    SELECT DISTINCT ProductGroupCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductGroupName COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.Genius.PRODUCTGROUP

	UNION

    SELECT DISTINCT ProductGroupCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductGroupName COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.websure.PRODUCTGROUP


	UNION

			-- Dragon ProductGroup - Chris McLean 2018-05-30

    SELECT DISTINCT ProductGroupCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductGroupName COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.Dragon.ProductGroup
	
	UNION 

--Vault
    SELECT DISTINCT ProductGroupCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ProductGroupName COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.Vault.PRODUCTGROUP 

-- Vladimir Savchuk - 2022-22-09 - added for Openbox
  UNION
  SELECT DISTINCT
    ProductGroupCode COLLATE DATABASE_DEFAULT AS be_cd,
    ProductGroupName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.ProductGroup
  WHERE ProductGroupCode NOT IN (SELECT ProductGroupCode FROM EDW_Staging.Genius.PRODUCTGROUP) -- This avoids unecessary Uppercasing in common dimensions
  AND ProductGroupCode NOT IN ('ALL')


