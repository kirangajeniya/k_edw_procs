
CREATE VIEW kalido.att_PUC
AS


SELECT  rtrim(ltrim(PUCCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            PUCName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.genius.PUC
	
	UNION
	
	-- 31/05/2018 Dragon Data - Chris M

    SELECT  rtrim(ltrim(PUCCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            PUCName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.PUC	
	
	UNION

    SELECT DISTINCT 'WEB-' + rtrim(ltrim(TradeCategoryCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            TradeCategory COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Websure.PolicyLocation

-- Vladimir Savchuk 2002-09-23 Added for openbox
	UNION

	SELECT
		PUCCode COLLATE DATABASE_DEFAULT AS be_cd,
		PUCName COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.PUC
	WHERE PUCCode NOT IN (SELECT PUCCode FROM EDW_Staging.genius.PUC)

