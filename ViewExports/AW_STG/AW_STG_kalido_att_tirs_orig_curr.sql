
--SELECT * FROM [kalido].[att_tirs_orig_curr]
--SELECT * FROM edw_staging.phoenix.currencies
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_orig_curr] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_orig_curr]
AS

--TIRS
SELECT
       CURR_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CURR_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
	  --,CURR_ISO_CD COLLATE DATABASE_DEFAULT AS 
FROM edw_staging.tirs.currencies
UNION 
SELECT
       OrigCurrencyCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,OrigCurrencyName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.OriginalCurrency



