
--SELECT * FROM [kalido].[att_tirs_uw_alae]
--SELECT * FROM edw_preprod.dbo.[att_alae]
--SELECT * FROM edw_preprod.dbo.[att_tirs_uw_alae]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_uw_alae] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_uw_alae]
AS

--TIRS
SELECT
       ALAE_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,ALAE_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.alae


