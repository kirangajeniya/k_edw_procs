
--SELECT * FROM [AW_STG].[kalido].[att_clm_cat]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_clm_cat] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD
--SELECT * FROM edw_preprod.dbo.att_clm_cat
--SELECT * FROM aw_src.phoenix.cat_codes

CREATE VIEW [kalido].[att_clm_cat]
AS

--Openbox - there is no openbox specific assumed cat codes - OB uses TIRS cat codes

--TIRS
SELECT
       CLM_CAT_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CLM_CAT_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimCatCodes


