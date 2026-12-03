
--SELECT * FROM AW_STG.[kalido].[att_recon]
--SELECT BE_CD, COUNT(*) FROM aw_stg.[kalido].[att_recon] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_recon]
AS

--TIRS
SELECT
       CAST(RECON_CD as varchar(10)) COLLATE DATABASE_DEFAULT AS BE_CD
      ,RECON_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
      ,AUTO_MTCH_INDIC
      ,BOOK_ITEM
		  ,LIRMA_REF_NBR
      ,TRTY_CERT_NBR
      ,UW_YR
      ,LEDGER_KEY
      ,ALLOC_TYP_CD
FROM edw_staging.tirs.recon


