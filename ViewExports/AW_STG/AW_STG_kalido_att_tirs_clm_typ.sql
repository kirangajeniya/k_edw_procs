
--SELECT * FROM [kalido].[att_tirs_clm_typ]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_clm_typ] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_clm_typ]
AS

--TIRS
SELECT
       TIRS_CLM_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,TIRS_CLM_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimTypes


