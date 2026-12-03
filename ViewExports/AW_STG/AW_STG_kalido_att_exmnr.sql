
--SELECT * FROM [kalido].[att_exmnr]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_exmnr] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_exmnr]
AS

--TIRS
SELECT
       EXMNR_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,EXMNR_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.examiners


