
CREATE VIEW kalido.att_plcy_puc
AS

    SELECT  rtrim(ltrim(PUCCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            PUCName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PUC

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


