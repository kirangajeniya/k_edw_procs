
CREATE VIEW kalido.att_CLM_TYP
AS

    SELECT  CLM_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name
	
    FROM    edw_staging.genius.ClaimType


	UNION
    SELECT  CLM_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name	
    FROM    edw_staging.eBao.ClaimType
    
	UNION
    SELECT  CLM_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name	
    FROM    edw_staging.eBao_na.ClaimType
	
	UNION
    SELECT  CLM_TYPE_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_TYPE_NAME COLLATE DATABASE_DEFAULT AS be_name	
    FROM    edw_staging.ebao_emeac.ClaimType; 


