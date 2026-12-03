
--SELECT * FROM [kalido].[att_sunst_clse]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_sunst_clse] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_sunst_clse]
AS

--TIRS
SELECT
       SUNST_CLSE_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,SUNST_CLSE_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.sunsetClause


