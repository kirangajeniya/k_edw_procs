
CREATE VIEW kalido.att_SBRGTN
AS

    SELECT  SBRGTN_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SBRGTN_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.genius.ClaimSubrogation
	UNION ALL

    SELECT  SBRGTN_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SBRGTN_NAME COLLATE DATABASE_DEFAULT AS be_name
	
    FROM    edw_staging.eBao.Sbrgtn
	UNION ALL

    SELECT  SBRGTN_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SBRGTN_NAME COLLATE DATABASE_DEFAULT AS be_name
	
    FROM    edw_staging.eBao_na.Sbrgtn
	UNION ALL

    SELECT  SBRGTN_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SBRGTN_NAME COLLATE DATABASE_DEFAULT AS be_name
	
    FROM    edw_staging.ebao_emeac.Sbrgtn; 
    

