
--SELECT * FROM [kalido].[att_liab_assmnt]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_liab_assmnt] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_liab_assmnt]
AS

--TIRS
SELECT
       LIAB_ASSMNT_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,LIAB_ASSMNT_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimLiabilityAssessment


