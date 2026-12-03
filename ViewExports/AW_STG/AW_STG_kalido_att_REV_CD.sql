

CREATE VIEW kalido.att_REV_CD
AS

    SELECT  RevenueCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.RevenueCode
	
	UNION 
	
	SELECT  RevenueCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.RevenueCode 


	UNION 
	
	SELECT  RevenueCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.RevenueCode

	UNION 
	
	SELECT  RevenueCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
  FROM    EDW_Staging.websure.RevenueCode
  UNION 
	
	SELECT  RevenueCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
  FROM    EDW_Staging.Procede.RevenueCode

-- Vladimir Savchuk 2022/09/28 Added for Openbox
  UNION
  SELECT
    RevenueCode COLLATE DATABASE_DEFAULT AS be_cd,
    RevenueCodeName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.RevenueCode

