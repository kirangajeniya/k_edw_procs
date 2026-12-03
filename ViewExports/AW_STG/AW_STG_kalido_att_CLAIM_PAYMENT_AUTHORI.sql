
CREATE VIEW kalido.att_CLAIM_PAYMENT_AUTHORI
AS

    SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimAuthorizedBy

	/*UNION

	--FGEN
	SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.AuthorizedBy WITH (NOLOCK)*/

	UNION

	--WEBSURE
	SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.AuthorizedBy WITH (NOLOCK)
	
	UNION 


	--Dragon
    SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.AuthorizedBy
	
	UNION

    SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_hk.authorizedby WITH (NOLOCK)
	
	UNION

    SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    AW_STG.steadfast.authorizedby WITH (NOLOCK)

	UNION

    SELECT  REPLACE(auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_sg.authorizedby WITH (NOLOCK)

	UNION

    SELECT  CLM_PMT_AUTH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_PMT_AUTH_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM EDW_Staging.eBao.ClmPmtAuth WITH (NOLOCK)
    
	UNION

    SELECT  REPLACE(AU.auth_by_Cd,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(AU.auth_by_name,'''','') COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_au.authorizedby AU WITH (NOLOCK)
        LEFT JOIN EDW_Staging.premium_sg.authorizedby SG ON SG.AUTH_BY_CD = AU.AUTH_BY_CD
    WHERE SG.AUTH_BY_CD IS NULL

	UNION

    SELECT  CLM_PMT_AUTH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_PMT_AUTH_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM EDW_Staging.eBao_na.ClmPmtAuth WITH (NOLOCK)
	
	UNION

    SELECT  REPLACE(AUTH_BY_CD,'''','') COLLATE DATABASE_DEFAULT AS be_cd ,
            REPLACE(AUTH_BY_NAME,'''','') COLLATE DATABASE_DEFAULT AS be_name
			
    FROM EDW_Staging.ebao_emeac.AuthorizedBy WITH (NOLOCK)

