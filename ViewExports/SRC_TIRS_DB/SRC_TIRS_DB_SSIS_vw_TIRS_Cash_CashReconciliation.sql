
CREATE VIEW [SSIS].[vw_TIRS_Cash_CashReconciliation]




AS

SELECT
LEDGER_KEY,
RECON_CD,
RECON_NAME,
ALLOC_TYP_CD,
BOOK_ITEM,
TRTY_CERT_NBR,
UW_YR,
AUTO_MTCH_INDIC,
LIRMA_REF_NBR,
BILL_COMP_CD,
BRNCH_CD,
ENTR_TYP_CD,
PYMNT_TYP_CD,
LEDGER_CD
FROM
(
	SELECT 
	ISNULL(cash_rd_key,-9999) AS LEDGER_KEY,
	recon_key AS RECON_CD,
	ROW_NUMBER() OVER(PARTITION BY recon_key ORDER BY cash_master_id DESC) AS ROW_NUM, 
	ISNULL(NULLIF(LTRIM(RTRIM(recon_key)),''),'Uncoded') AS RECON_NAME,
	ISNULL(NULLIF(LTRIM(RTRIM(recon_type_cd)),''),'-9999') AS ALLOC_TYP_CD,    
	CONVERT(VARCHAR,ISNULL(partner_key,-9999)) AS BOOK_ITEM, 
	CONVERT(VARCHAR,trty_no) AS TRTY_CERT_NBR, 
	und_yr AS UW_YR, 
	ISNULL(auto_match_flg,-9999) AS AUTO_MTCH_INDIC, 
	ISNULL(NULLIF(LTRIM(RTRIM(lirma_ref_no)),''),'-9999') AS LIRMA_REF_NBR,
	LTRIM(RTRIM(bill_co_br_key)) AS BILL_COMP_CD,
	LTRIM(RTRIM(rpt_ofc_cd)) AS BRNCH_CD, 
	LTRIM(RTRIM(rd_flg)) AS ENTR_TYP_CD,
	LTRIM(RTRIM(pymt_type_cd)) AS PYMNT_TYP_CD,
	CONVERT(VARCHAR,cash_rd_key) AS LEDGER_CD
	FROM SRC_TIRS_DB.dbo.EDW_CASH_MASTER 
	WHERE recon_key is not null  
	AND trty_no is not  null 
	AND und_yr is not  null---should be len(isnull(und_yr,'')) <> 0 since this is varchar
)v

WHERE ROW_NUM=1


UNION


SELECT 
-9999 AS LEDGER_KEY,
-9999 AS RECON_CD, 
'Uncoded' AS RECON_NAME,
'-9999'ALLOC_TYP_CD, 
'Uncoded'BOOK_ITEM, 
'Uncoded'TRTY_CERT_NBR,
'Uncoded'UW_YR, 
'Uncoded'AUTO_MTCH_INDIC, 
'Uncoded'LIRMA_REF_NBR,
'Uncoded'BILL_COMP_CD,
'Uncoded'BRNCH_CD,
'Uncoded'ENTR_TYP_CD,
'Uncoded'PYMNT_TYP_CD,
'Uncoded'LEDGER_CD



