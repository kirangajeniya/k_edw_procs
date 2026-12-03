
CREATE VIEW kalido.att_LOSS_AREA
AS

    SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    edw_staging.genius.ClaimLossArea
	
	UNION
	
	SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.Dragon.LossArea

	UNION
	
	SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.FGEN.LossArea

	UNION
	
	SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.websure.LossArea
	
	UNION
	
	SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.premium_sg.claimlossarea

-- Vladimir Savchuk 2022/09/28 Added for Openbox
	UNION
	SELECT
		LOSS_AREA_CD COLLATE DATABASE_DEFAULT AS be_cd,
		LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.ClaimLossArea
	
	UNION
	
	SELECT  LOSS_AREA_CD   COLLATE DATABASE_DEFAULT AS be_cd ,
            LOSS_AREA_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    EDW_Staging.premium_au.claimlossarea


