
CREATE VIEW kalido.att_CLM_STAT
AS

    SELECT  CLM_STAT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_STAT_NAME COLLATE DATABASE_DEFAULT AS be_name
	
    FROM  edw_staging.genius.ClaimStatus
	
	UNION 
	
	SELECT	StatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
			StatusName COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.FGEN.ClaimStatus
	
	UNION 
	
	SELECT	StatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
			StatusName COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.websure.ClaimStatus     

	UNION 
	
	SELECT	StatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
			StatusName COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.Dragon.ClaimStatus
	
	UNION 
	
	SELECT	CLM_STAT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
			CLM_STAT_NAME COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.ebao.ClaimStatus 

-- Vladimir Savchuk - 2022-22-09 - added for Openbox
	UNION
	SELECT
		CLM_STAT_CD COLLATE DATABASE_DEFAULT AS be_cd,
		CLM_STAT_NAME COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.ClaimStatus

	UNION 
	
	SELECT	CLM_STAT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
			CLM_STAT_NAME COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.ebao_na.ClaimStatus 
	
	UNION 
	
	SELECT	CLM_STAT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
			CLM_STAT_NAME COLLATE DATABASE_DEFAULT	AS be_name
    FROM	
			EDW_Staging.ebao_emeac.ClaimStatus 


