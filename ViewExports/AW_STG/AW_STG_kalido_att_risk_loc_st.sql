
CREATE VIEW kalido.att_risk_loc_st
AS
SELECT 
	Area_3_Cd COLLATE DATABASE_DEFAULT AS be_cd,
	Area_3_Name COLLATE DATABASE_DEFAULT AS be_name
FROM 
	EDW_Staging.Genius.Area_3 

UNION 

SELECT DISTINCT
	StateCode COLLATE DATABASE_DEFAULT AS be_cd,
	StateName COLLATE DATABASE_DEFAULT AS be_name
FROM
	EDW_Staging.openbox.DomicileState
WHERE
	StateCode NOT IN (SELECT Area_3_Cd FROM EDW_Staging.Genius.Area_3)


