
--SELECT * FROM [kalido].[att_tirs_acct_usr]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_acct_usr] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_acct_usr]
AS

--TIRS
SELECT
       TIRS_ACCT_USR_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,TIRS_ACCT_USR_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.accountUsers


