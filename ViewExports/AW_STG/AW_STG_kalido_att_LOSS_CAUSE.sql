
CREATE VIEW kalido.att_LOSS_CAUSE
AS

    SELECT  LOSS_ANLYS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_ANLYS_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.ClaimLossCause

	/*UNION

	--santosh - 10/07/2017 - added for fgen specific nature of losses
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd ,
            loss_cause_name  COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.LossCause WITH (NOLOCK)*/

	UNION

	SELECT  loss_cause_cd COLLATE DATABASE_DEFAULT AS be_cd ,
            loss_cause_name  COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.dbo.STG_CLM_CBE_LossCause_Premium WITH (NOLOCK)

	UNION
	-- Brent Dej - 20170507 - added for Dragon specific nature of losses
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.Claim_LossCause WITH (NOLOCK)

	UNION
	
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_hk.losscause WITH (NOLOCK)
	UNION

	SELECT CAST(Code AS VARCHAR(10)) COLLATE DATABASE_DEFAULT AS be_cd, Name COLLATE DATABASE_DEFAULT AS be_name
	FROM aw_stg.websure.qryEDW_Lookup WITH (NOLOCK) WHERE ListID = 'CLMLOSS' AND Name != 'Test Loss Code'

	UNION
	
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    AW_STG.steadfast.losscause WITH (NOLOCK)

	UNION
	
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.eBao.LossCause WITH (NOLOCK)
    
	-- Vladimir Savchuk - 2022-22-09 - added for Openbox 
	UNION
  SELECT  LOSS_ANLYS_CD COLLATE DATABASE_DEFAULT AS be_cd ,
          LOSS_ANLYS_NAME COLLATE DATABASE_DEFAULT AS be_name
  FROM    EDW_Staging.openbox.ClaimLossCause
  
	UNION

	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd ,
            loss_cause_name  COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_au.losscause

	UNION
	
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.eBao_na.LossCause WITH (NOLOCK)
	
	UNION
	
	SELECT  loss_cause_code COLLATE DATABASE_DEFAULT AS be_cd, loss_cause_name COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.ebao_emeac.LossCause WITH (NOLOCK)

