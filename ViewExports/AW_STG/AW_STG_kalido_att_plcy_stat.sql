
CREATE VIEW kalido.att_plcy_stat
AS

    SELECT  PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyStatus COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.PolicyStatus
    
    UNION

    SELECT  WebsureStatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
            WebsureStatusName COLLATE DATABASE_DEFAULT AS be_name
    FROM    DM_DataStandard.[websure].[PolicyStatus]
	UNION

	 SELECT  PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_name
    FROM   EDW_STAGING.Vault.Policy

    UNION
	
    --Dragon
    SELECT  PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyStatus COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.PolicyStatus

-- Vladimir Savchuk 2022/09/27 Added for Openbox
  UNION
  SELECT
    PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_cd,
    PolicyStatus COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.PolicyStatus

	UNION 

-- Colin Daley 2025-01-29 adding new Premium statuses (eg. PF - Paydown to FLTV and ST - Settled)
	SELECT DISTINCT PolicyStatusCode COLLATE DATABASE_DEFAULT AS be_cd,
		   CASE PolicyStatusCode WHEN 'PF' THEN 'Paydown to FLTV' COLLATE DATABASE_DEFAULT 
								 WHEN 'ST' THEN 'Settled'
		   END AS be_name 
	FROM DM_DataStandard.premium.PolicyStatusMap
	WHERE PolicyStatusCode NOT IN (SELECT DISTINCT plcy_stat_cd FROM EDW_PREPROD.cognos.att_plcy_stat)
	AND PolicyStatusCode COLLATE DATABASE_DEFAULT IN ('PF', 'ST')

