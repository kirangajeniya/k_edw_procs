


CREATE VIEW [SSIS].[vw_LLYDS_Cash_LedgerEntry]

AS






		SELECT 
		'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS LEDGER_CD,
		CONVERT(VARCHAR(200),ssectionreference) AS LEDGER_NAME,
		CONVERT(VARCHAR(200),BrokerCode) AS BILL_COMP_CD, 
		'-9999'  AS BUS_TYP_CD,--Check this with Tom
		'A' AS ASSM_CEDED_CD,
		'10' AS BRNCH_CD,   --lloyds branch
		'0' AS AMT, 
		'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS PYMNT_NBR, 
		'-9999' AS ENTR_TYP_CD, 
		'-9999'  AS PYMNT_TYP_CD, 
		CONVERT(VARCHAR(200),PS.lOriginalPolicySectionKey) AS EXT_REF_NBR,
		'-9999' AS BOOK_DEPT, 
		RIGHT(CONVERT(VARCHAR,SigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,SigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,SigningDate,101),4,2) AS PYMNT_JRNL_DT,
		RIGHT(CONVERT(VARCHAR,SigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,SigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,SigningDate,101),4,2) AS CASH_PRD,---doubtful
		RIGHT(CONVERT(VARCHAR,SigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,SigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,SigningDate,101),4,2) AS CRTD_DT,
		'-9999' AS CRTD_ID,
		RIGHT(CONVERT(VARCHAR,SigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,SigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,SigningDate,101),4,2) AS TIRS_CASH_TCH_DT,
		'-9999' AS TIRS_CASH_TCH_ID, 
		'Uncoded' AS  REM
		FROM SRC_LLOYDS_DB.dbo.PolicySigningRecon PS
		JOIN EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS C
		ON C.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey
		
	











