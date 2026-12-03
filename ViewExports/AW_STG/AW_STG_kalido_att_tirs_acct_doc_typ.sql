
--SELECT * FROM [kalido].[att_tirs_acct_doc_typ]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_tirs_acct_doc_typ] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_tirs_acct_doc_typ]
AS

--TIRS
SELECT
       TIRS_ACCT_DOC_TYP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,TIRS_ACCT_DOC_TYP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.accountTransactionTypes


