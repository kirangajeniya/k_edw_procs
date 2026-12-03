
--SELECT * FROM [kalido].[att_alloc_typ]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_alloc_typ] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_alloc_typ]
AS

--TIRS
SELECT
       ALLOC_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,ALLOC_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.TIRS.recon_types


