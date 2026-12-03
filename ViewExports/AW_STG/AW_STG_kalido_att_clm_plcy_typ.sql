
--SELECT * FROM [kalido].[att_clm_plcy_typ]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_clm_plcy_typ] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_clm_plcy_typ]
AS

--TIRS
SELECT
       CLM_PLCY_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CLM_PLCY_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimPolicyTypes


