
CREATE VIEW kalido.att_plcy_form
AS

    SELECT  PolicyFormCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyFormName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.POLICYFORM 

    UNION
    
    -- Dragon
    SELECT  PolicyFormCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyFormName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.PolicyForm
	
	UNION

	/*WEB-3642: adding Websure policy form information. No lookup table on EDW_Staging so taking from AW_STG */
	SELECT DISTINCT pol.PolicyFormCode COLLATE DATABASE_DEFAULT AS be_cd,
					ISNULL(lkp.Name, 'Uncoded') COLLATE DATABASE_DEFAULT AS be_name
	FROM [EDW_Staging].[Websure].[Policy] pol
	LEFT JOIN [websure].[qryEDW_Lookup] lkp on pol.PolicyFormCode = lkp.Code and ListID = 'wordings'
	WHERE pol.PolicyFormCode IS NOT NULL
	AND pol.PolicyFormCode <> ''

-- Vladimir Savchuk 2022/09/27 Added for Openbox
  UNION
  SELECT
    PolicyFormCode COLLATE DATABASE_DEFAULT AS be_cd,
    PolicyFormName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.PolicyForm


