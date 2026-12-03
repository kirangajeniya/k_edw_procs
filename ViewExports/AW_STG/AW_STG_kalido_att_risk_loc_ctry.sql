
CREATE VIEW kalido.att_risk_loc_ctry
AS

SELECT  Area_2_Cd  COLLATE DATABASE_DEFAULT AS be_cd,
        Area_2_Name COLLATE DATABASE_DEFAULT AS be_name
FROM    edw_staging.genius.Area_2

UNION 

SELECT  RSK_LOC_CD  COLLATE DATABASE_DEFAULT AS be_cd,
        RSK_LOC_NAME COLLATE DATABASE_DEFAULT AS be_name
FROM    EDW_Staging.FGEN.RiskLocationCountry
    
UNION

SELECT
	CountryCode	COLLATE DATABASE_DEFAULT	AS be_cd,
	CountryName	COLLATE DATABASE_DEFAULT	AS be_name
FROM
	EDW_Staging.openbox.DomicileCountry
WHERE CountryCode NOT IN (SELECT Area_2_Cd FROM edw_staging.genius.Area_2) -- This avoids unecessary Uppercasing in common dimensions


