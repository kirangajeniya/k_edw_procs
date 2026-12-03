CREATE VIEW [SSIS].[vw_TIRS_Cash_LedgerEntry]

AS



SELECT
LEDGER_CD,
LEDGER_NAME,
BILL_COMP_CD,
BUS_TYP_CD,
ASSM_CEDED_CD,
BRNCH_CD,
AMT,
PYMNT_NBR,
ENTR_TYP_CD,
PYMNT_TYP_CD,
EXT_REF_NBR,
BOOK_DEPT,
PYMNT_JRNL_DT,
CASH_PRD,
CRTD_DT,
CRTD_ID,
TIRS_CASH_TCH_DT,
TIRS_CASH_TCH_ID,
REM
FROM

(


		SELECT 
		cash_rd_key AS LEDGER_CD,
		ROW_NUMBER() OVER(PARTITION BY cash_rd_key ORDER BY cash_master_id DESC) AS ROW_NUM,
		CONVERT(VARCHAR(200),cash_rd_key) AS LEDGER_NAME,
		bill_co_br_key AS BILL_COMP_CD, 
		CASE WHEN LEN(ISNULL(trty_or_fac_flg,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(trty_or_fac_flg)) END  AS BUS_TYP_CD,
		CASE WHEN LEN(ISNULL(assumed_ceded_flg,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(assumed_ceded_flg)) END  AS ASSM_CEDED_CD,
		CASE WHEN LEN(ISNULL(rpt_ofc_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(rpt_ofc_cd)) END  AS BRNCH_CD,   
		settl_amt AS AMT, 
		pymt_no AS PYMNT_NBR, 
		CASE WHEN LEN(ISNULL(rd_flg,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(rd_flg)) END  AS ENTR_TYP_CD, 
		CASE WHEN LEN(ISNULL(pymt_type_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(pymt_type_cd)) END  AS PYMNT_TYP_CD, 
		CONVERT(VARCHAR(15),REPLACE(REPLACE(receipt_ref, ',','_'),'.','_')) AS EXT_REF_NBR,
		pymt_dept_flg AS BOOK_DEPT, 
		CASE WHEN journal_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), journal_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), journal_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), journal_dt, 20),9,2) END AS PYMNT_JRNL_DT,
		CASE WHEN reg_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), reg_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), reg_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), reg_dt, 20),9,2) END AS CASH_PRD,---doubtful
		CASE WHEN create_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), create_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), create_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), create_dt, 20),9,2) END AS CRTD_DT,
		create_id AS CRTD_ID,
		CASE WHEN touch_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), touch_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), touch_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), touch_dt, 20),9,2) END AS TIRS_CASH_TCH_DT,
		touch_id AS TIRS_CASH_TCH_ID, 
		remark_text AS  REM
		FROM SRC_TIRS_DB.dbo.EDW_CASH_MASTER  
		WHERE cash_rd_key is not null
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS LEDGER_CD, 
'Uncoded' AS LEDGER_NAME, 
'-9999' AS BILL_COMP_CD, 
'-9999' AS BUS_TYP_CD, 
'-9999' AS ASSM_CEDED_CD,
'-9999' AS BRNCH_CD,
'0' AS AMT, 
'Uncoded' AS PYMNT_NBR,
'-9999' AS ENTR_TYP_CD,
'-9999' AS PYMNT_TYP_CD,
'Uncoded' AS EXT_REF_NBR,
'Uncoded' AS BOOK_DEPT,
'1900M01D01' AS PYMNT_JRNL_DT,
'1900M01D01' AS CASH_PRD,
'1900M01D01' AS CRTD_DT,  
'-9999' AS CRTD_ID,
'1900M01D01' AS TIRS_CASH_TCH_DT, 
'-9999' AS TIRS_CASH_TCH_ID,
'Uncoded' AS REM

