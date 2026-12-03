
--SELECT * FROM AW_STG.[kalido].[att_ledger]
--SELECT BE_CD, COUNT(*) FROM aw_stg.[kalido].[att_ledger] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_ledger]
AS

--TIRS
SELECT
       CAST(LEDGER_CD as varchar(10)) COLLATE DATABASE_DEFAULT AS BE_CD
      ,LEDGER_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
      ,AMT
      ,BOOK_DEPT
		  ,PYMNT_NBR
      ,EXT_REF_NBR
      ,PYMNT_JRNL_DT
      ,REM
      ,CASH_PRD
      ,CRTD_ID
      ,CRTD_DT
      ,TIRS_CASH_TCH_ID
      ,TIRS_CASH_TCH_DT
      ,BILL_COMP_CD
      ,ASSM_CEDED_CD
      ,BUS_TYP_CD
      ,PYMNT_TYP_CD
      ,BRNCH_CD
      ,ENTR_TYP_CD
FROM edw_staging.tirs.ledger


