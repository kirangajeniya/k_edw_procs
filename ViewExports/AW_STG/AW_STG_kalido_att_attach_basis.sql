
--SELECT * FROM [kalido].[att_attach_basis]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_attach_basis] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_attach_basis]
AS

--TIRS
SELECT
       ATTACH_BASIS_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,ATTACH_BASIS_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.TIRS.attachBasis


