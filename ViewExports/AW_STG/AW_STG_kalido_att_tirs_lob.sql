
--SELECT * FROM [AW_STG].[kalido].[att_tirs_lob]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_lob] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_lob]
AS

--Openbox
SELECT
       LineOfBusinessCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,LineOfBusinessName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.lineofbusiness

UNION ALL 

--TIRS
SELECT
       TIRS_LOB_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,TIRS_LOB_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.lob



