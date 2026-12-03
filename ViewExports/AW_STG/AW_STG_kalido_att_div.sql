
--SELECT * FROM [kalido].[att_div]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_div] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_div]
AS

--Openbox
SELECT
       DIV_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,DIV_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.Division

UNION ALL

-- TIRS
SELECT
       DIV_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,DIV_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.divisions
/*
-- TIRS
SELECT
       DIV_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,DIV_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.dbo.TIRS_STG_CBE_Division
WHERE DIV_CD != '-9999'

SELECT id, name FROM aw_src.phoenix.divisions WHERE discarded_at IS NULL
*/
--SELECT * FROM aw_src.phoenix.divisions

--UNION ALL
--default values
--SELECT '-9999' AS DIV_CD,'Uncoded' AS DIV_NAME


