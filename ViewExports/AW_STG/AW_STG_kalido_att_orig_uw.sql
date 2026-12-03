
--SELECT * FROM [kalido].[att_orig_uw]
--SELECT * FROM edw_preprod.dbo.[att_orig_uw]
--SELECT * FROM edw_preprod.dbo.att_orig_uw
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_orig_uw] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_orig_uw]
AS
--Openbox
SELECT
       UnderwriterCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,UnderwriterName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.Underwriter

UNION

--TIRS
SELECT
       UW_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,UW_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.underwriters



