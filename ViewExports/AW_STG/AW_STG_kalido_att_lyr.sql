
--SELECT * FROM [kalido].[att_lyr]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_lyr] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD


--att_lyr is essentially a duplicate of att_expos but with different be_ids... Retaining it to avoid breaking anything.
CREATE VIEW [kalido].[att_lyr]
AS

--TIRS
SELECT
       LYR_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,LYR_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.layerTypes


