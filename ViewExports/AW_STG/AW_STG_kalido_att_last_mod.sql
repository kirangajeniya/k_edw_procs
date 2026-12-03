
--SELECT * FROM [kalido].[att_last_mod]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_last_mod] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_last_mod]
AS

--TIRS
SELECT
       LAST_MOD_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,LAST_MOD_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.lastMod


