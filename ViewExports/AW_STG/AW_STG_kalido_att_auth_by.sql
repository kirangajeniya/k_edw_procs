
CREATE VIEW kalido.att_auth_by
AS

    SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimAuthorizedBy

	UNION 

	--websure
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.AuthorizedBy

	UNION 


	--Dragon
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.AuthorizedBy
	
	UNION 
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_hk.authorizedby
	
	UNION 
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    AW_STG.steadfast.authorizedby

	UNION 
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.ebao.AuthorizedBy

	UNION 
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.ebao_na.AuthorizedBy
	
	UNION 
	SELECT  AUTH_BY_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            AUTH_BY_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.ebao_emeac.AuthorizedBy;
    

