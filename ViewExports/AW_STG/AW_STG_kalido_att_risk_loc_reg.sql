
CREATE VIEW kalido.att_risk_loc_reg
AS

	SELECT RSK_LOC_CD COLLATE DATABASE_DEFAULT AS be_cd,
           RSK_LOC_NAME COLLATE DATABASE_DEFAULT AS be_name FROM edw_staging.genius.RiskLocation
			
	UNION
	
	SELECT RSK_LOC_CD COLLATE DATABASE_DEFAULT AS be_cd,
           RSK_LOC_NAME COLLATE DATABASE_DEFAULT AS be_name FROM EDW_Staging.fgen.RiskLocation

-- Vladimir Savchuk 2022/09/27 Added for Openbox    
	UNION

	SELECT
		RegionCode	COLLATE DATABASE_DEFAULT	AS be_cd,
		RegionName	COLLATE DATABASE_DEFAULT	AS be_name
	FROM
		EDW_Staging.openbox.DomicileRegion
	WHERE RegionCode NOT IN (SELECT RegionCode FROM edw_staging.genius.RiskLocation) -- This avoids unecessary Uppercasing in common dimensions

