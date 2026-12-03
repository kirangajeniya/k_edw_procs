



CREATE VIEW [SSIS].[vw_LLYDS_Cash_CashReconciliation]


AS




	SELECT 
	'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS LEDGER_KEY,
	'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS RECON_CD,
	CONVERT(VARCHAR(200),ssectionreference)AS RECON_NAME,
	'AA' AS ALLOC_TYP_CD,--Applied Accounting    
	CONVERT(VARCHAR(200),nSigningNo) AS BOOK_ITEM, 
	CONVERT(VARCHAR,C.TRTY_NO) AS TRTY_CERT_NBR, 
	C.UW_YR AS UW_YR, 
	'N' AS AUTO_MTCH_INDIC, 
	PS.BankAccountDesc AS LIRMA_REF_NBR   
	FROM SRC_LLOYDS_DB.dbo.PolicySigningRecon PS
	JOIN EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS C
	ON C.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey









