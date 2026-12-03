
--SELECT * FROM [kalido].[att_injr_typ]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_injr_typ] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_injr_typ]
AS

--TIRS
SELECT
       INJR_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,INJR_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimInjuryTypes


