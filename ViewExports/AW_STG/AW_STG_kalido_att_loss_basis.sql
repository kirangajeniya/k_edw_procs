
--SELECT * FROM [kalido].[att_loss_basis]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_loss_basis] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_loss_basis]
AS

--TIRS
SELECT
       LOSS_BASIS_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,LOSS_BASIS_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.lossBasis


