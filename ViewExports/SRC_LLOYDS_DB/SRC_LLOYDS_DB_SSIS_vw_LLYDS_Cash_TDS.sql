







CREATE VIEW [SSIS].[vw_LLYDS_Cash_TDS]




AS

SELECT
ISNULL(PS.CashNetOrigAmount,0) AS NET_APPL_AMT,
0 AS WRTOFF_AMT, 
ISNULL(PS.CashGrossOrigAmount,0) AS GRSS_APPL_AMT, 
CS.CONTRACT_NBR AS CNTRCT_NBR, 
---M.und_yr AS und_yr, 
'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS RECON_CD, 
RIGHT(CONVERT(VARCHAR,ActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,ActualPaymentDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,ActualPaymentDate,101),4,2) AS RECON_CRTD_DT,
RIGHT(CONVERT(VARCHAR,ActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,ActualPaymentDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,ActualPaymentDate,101),4,2) AS RECON_LAST_REV_DT,
RIGHT(CONVERT(VARCHAR,ActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,ActualPaymentDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,ActualPaymentDate,101),4,2) AS CASH_PRD_CLSD,
RIGHT(CONVERT(VARCHAR,SigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,SigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,SigningDate,101),4,2) AS PRD_BOOK_ITEM,
---CONVERT(char(16), M.partner_period, 20) AS PRD_BOOK_ITEM, 
PS.SettlementCurrencyCode AS SETTL_CURR_CD, 
PS.OriginalCurrencyCode AS ORIG_CURR_CD,
PS.OriginalCurrencyCode AS ORIG_CURR_CD_Kalido,
PS.SettlementExchangeRate AS RT_TO_SETTL_CURR, 
PS.CashSettlementAmount AS NET_APPL_AMT_IN_SETTL_CURR,
'LR' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey) + CONVERT(VARCHAR,nSigningNo) AS CASH_RD_CD


FROM SRC_LLOYDS_DB.dbo.PolicySigningRecon PS
JOIN EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS CS
ON CS.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey














