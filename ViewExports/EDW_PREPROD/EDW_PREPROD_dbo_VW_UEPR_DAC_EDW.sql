
--------------------------------------------------------------------------------
-- View: dbo.VW_UEPR_DAC_EDW
--------------------------------------------------------------------------------
-- 2024-06-03 Robert Chamberlain Create view for UEPR & DAC Reporting
--------------------------------------------------------------------------------  

CREATE VIEW dbo.VW_UEPR_DAC_EDW 
AS

WITH AccountingTreatments AS (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[at].AccountingTreatmentCustomizations cust
	INNER JOIN accounting.[at].AccountingTreatment acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[at].AccountingTreatmentControl cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID IN (900022,900043,900502,900503,900527,900528,900583
)
		AND cont.Active = 1
	UNION ALL
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID IN (100002,100006,100022,100030,100043,100301,100303,100304,100305
)
		AND cont.Active = 1
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) 
,EARN AS(
	select AccountingPeriod
	,MBU
	,L01
	,L02
	,L03
	,L04
	,L05
	,L06
	,L07
	,L08
	,L09
	,L10
	,OriginalCurrencyCode
	,RPTCURR1_CD as ReportingCurrencyCode
	,Earn.PolicySource
	--UEPR
	,CONVERT(DECIMAL(15,3),SUM(([Premium (USD)] - [Earned Premium (USD)]))) AS UEPR_USD
	,CONVERT(decimal(15,3),SUM(([Premium (Original)] - [Earned Premium (Original)]))) AS UEPR_OC
	,SUM((([Premium (Original)] * RPTCURR1) - [Earned Premium (RPTCURR1)])) AS UEPR_RPT
	--CEDED UEPR
	,SUM(([Ceded Premium (USD)]) + (-1 * [Earned Ceded Premium (USD)] )) AS Ceded_UEPR_USD
	,SUM(([Ceded Premium (Original)]) + (-1 * [Earned Ceded Premium (Original)] )) AS Ceded_UEPR_OC
	,SUM(([Ceded Premium (Original)] * isNULL(earn.RPTCURR1,0)) + (-1 * [Earned Ceded Premium (RPTCURR1)])) AS Ceded_UEPR_RPT
	--DAC
	,SUM((CONVERT(DECIMAL(15, 3), earn.[Acquisition Cost (USD)] - earn.[Earned Acquisition Cost (USD)]))) AS DAC_USD
	,SUM((CONVERT(DECIMAL(15, 3), earn.[Acquisition Cost (Original)] - earn.[Earned Acquisition Cost (Original)]))) AS DAC_OC
	,SUM((CONVERT(decimal(15,3),(earn.[Acquisition Cost (Original)] * earn.RPTCURR1) - earn.[earned Acquisition Cost (RPTCURR1)]))) AS DAC_RPT
	--Ceded DAC
	,SUM((([Ceded Acquisition Cost (USD)] - [Earned Ceded Acquisition Cost (USD)]))) AS Ceded_DAC_USD
	,SUM((([Ceded Acquisition Cost (Original)] - [Earned Ceded Acquisition Cost (Original)]))) AS Ceded_DAC_OC
	,SUM(((([Ceded Acquisition Cost (Original)] * RPTCURR1) - [Earned Ceded Acquisition Cost (RPTCURR1)]))) AS Ceded_DAC_RPT
	--FSL DAC Expense
	,SUM(CASE WHEN TransactionREVCD = 'FSL' THEN CAST([Premium (USD)] + ([Earned Premium (USD)] * -1)  AS DECIMAL(15,3))
		  ELSE 0 END) AS FSL_DAC_EXPENSE_USD
	,SUM(CASE WHEN TransactionREVCD = 'FSL' THEN (CAST((earn.[Premium (Original)] + (-1 * earn.[Earned Premium (Original)])) AS DECIMAL(15,3)))
		  ELSE 0 END) AS FSL_DAC_EXPENSE_OC
	,SUM(CASE WHEN TransactionREVCD = 'FSL' THEN CAST(((earn.[Premium (Original)] * earn.RPTCURR1) + (earn.[Earned Premium (RPTCURR1)] * -1)) AS DECIMAL(15,3))
		  ELSE 0 END) AS FSL_DAC_EXPENSE_RPT
	--TRR Ceded UEPR
	,SUM(CASE WHEN TransactionREVCD = 'TRR' THEN ((CAST(([Premium (USD)]  + (-1 * [Earned Premium (USD)])) AS DECIMAL(15,2))))
		  ELSE 0 END) AS TRR_Ceded_UEPR_USD
	,SUM(CASE WHEN TransactionREVCD = 'TRR' THEN ((CAST((earn.[Premium (Original)] + (-1 * earn.[Earned Premium (Original)]))  AS DECIMAL(15,2))))
		  ELSE 0 END) AS TRR_Ceded_UEPR_OC
	,SUM(CASE WHEN TransactionREVCD = 'TRR' THEN CAST(((earn.[Premium (Original)] * earn.RPTCURR1) + (-1 * earn.[Earned Premium (RPTCURR1)])) AS DECIMAL(15,2))
		  ELSE 0 END) AS TRR_Ceded_UEPR_RPT
FROM EARNINGS.dbo.TBL_EP_GP Earn

WHERE earn.USBusinessType is NOT NULL AND USBusinessType !='UNCODED' And (earn.AssumedDirectFlag) is NOT NULL

GROUP BY AccountingPeriod
,MBU
,L01
,L02
,L03
,L04
,L05
,L06
,L07
,L08
,L09
,L10
,OriginalCurrencyCode
,RPTCURR1_CD
,Earn.PolicySource

)

SELECT AccountingPeriod
,A.AccountingTreatmentID
,CASE WHEN Accountingtreatmentid = 900527  AND Accountcode =  '15001' THEN '21001' 
	  WHEN Accountingtreatmentid = 900527  AND Accountcode =  '52401' THEN '41001' 
	  ELSE A.AccountCode END AS AccountCode
,MBU
,L01
,L02
,L03
,L04
,L05
,L06
,L07
,L08
,L09
,L10
,OriginalCurrencyCode
,ReportingCurrencyCode
,E.PolicySource AS SourceSystem
,SUM(CASE WHEN AccountingTreatmentID IN (100002,100301) 
	  THEN UEPR_USD * Multiplier
	  WHEN AccountingTreatmentID IN (900502) 
	  THEN UEPR_USD * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100022,100303,900022)
	  THEN Ceded_UEPR_USD * Multiplier
	  WHEN AccountingTreatmentID IN (100304,900503)
	  THEN DAC_USD * Multiplier 
	  WHEN AccountingTreatmentID IN (100006)
	  THEN DAC_USD * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100043,100305,900043)
	  THEN Ceded_DAC_USD * Multiplier
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '15001'
	  THEN FSL_DAC_EXPENSE_USD * -1
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '52401'
	  THEN FSL_DAC_EXPENSE_USD
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '14401'
	  THEN TRR_Ceded_UEPR_USD * -1
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '41201'
	  THEN TRR_Ceded_UEPR_USD
	  ELSE 0 END) AS AmountUSD
,SUM(CASE WHEN AccountingTreatmentID IN (100002,100301) 
	  THEN UEPR_OC * Multiplier
	  WHEN AccountingTreatmentID IN (900502) 
	  THEN UEPR_OC * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100022,100303,900022)
	  THEN Ceded_UEPR_OC * Multiplier
	  WHEN AccountingTreatmentID IN (100304,900503)
	  THEN DAC_OC * Multiplier 
	  WHEN AccountingTreatmentID IN (100006)
	  THEN DAC_OC * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100043,100305,900043)
	  THEN Ceded_DAC_OC * Multiplier
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '15001'
	  THEN FSL_DAC_EXPENSE_OC * -1
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '52401'
	  THEN FSL_DAC_EXPENSE_OC
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '14401'
	  THEN TRR_Ceded_UEPR_OC * -1
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '41201'
	  THEN TRR_Ceded_UEPR_OC
	  ELSE 0 END) AS AmountOrig
,SUM(CASE WHEN AccountingTreatmentID IN (100002,100301) 
	  THEN UEPR_RPT * Multiplier
	  WHEN AccountingTreatmentID IN (900502) 
	  THEN UEPR_RPT * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100022,100303,900022)
	  THEN Ceded_UEPR_RPT * Multiplier
	  WHEN AccountingTreatmentID IN (100304,900503)
	  THEN DAC_RPT * Multiplier
	  WHEN AccountingTreatmentID IN (100006)
	  THEN DAC_RPT * Multiplier * -1
	  WHEN AccountingTreatmentID IN (100043,100305,900043)
	  THEN Ceded_DAC_RPT * Multiplier
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '15001'
	  THEN FSL_DAC_EXPENSE_RPT * -1
	  WHEN AccountingTreatmentID = 900527 and AccountCode = '52401'
	  THEN FSL_DAC_EXPENSE_RPT
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '14401'
	  THEN TRR_Ceded_UEPR_RPT * -1
	  WHEN AccountingTreatmentID = 900528 and AccountCode = '41201'
	  THEN TRR_Ceded_UEPR_RPT
	  ELSE 0 END) AS AmountRpt

FROM EARN E
INNER JOIN AccountingTreatments A
ON E.PolicySource = A.PolicySource
AND E.MBU = A.LegalEntity

GROUP BY AccountingPeriod
,A.AccountingTreatmentID
,A.AccountCode
,MBU
,L01
,L02
,L03
,L04
,L05
,L06
,L07
,L08
,L09
,L10
,OriginalCurrencyCode
,ReportingCurrencyCode
,E.PolicySource

UNION ALL

SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))  COLLATE SQL_Latin1_General_CP1_CI_AS
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CAST(CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(UEPR_USD * AM.Multiplier * -1), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(UEPR_OC * AM.Multiplier * -1), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((UEPR_RPT_CURR1 * AM.Multiplier * -1))), 0) AS DECIMAL(19,2))
	
FROM EDW_PREPROD.dbo.V_AT_TIRS_UEPR RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[Admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[Admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[Admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID in('100321','100424')
		AND cont.Active = 1
		AND cust.SourceSystem in('OPENBOX','TIRS')
		--AND AccountCode IN ('21101', '41101')
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
	AND AM.PolicySource = CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END
WHERE (GD1 = 'OPENBOX' OR GD1 LIKE 'TIRS%')
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD,CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END


UNION ALL

SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))  COLLATE SQL_Latin1_General_CP1_CI_AS
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END
	,AmountUSD = CAST(CAST(ISNULL(SUM(DAC_USD * AM.Multiplier * -1), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(DAC_OC * AM.Multiplier * -1), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((CASE WHEN GD1 = 'OPENBOX' THEN ([DAC_OC] * AM.Multiplier * -1) * [RPTCURR1]
										ELSE DAC_RPT_CURR1 * AM.Multiplier * -1
										END ))), 0) AS DECIMAL(19,2))
	
FROM EDW_PREPROD.dbo.V_AT_TIRS_DAC RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[Admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[Admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[Admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID in('100322','100425')
		AND cont.Active = 1
		AND cust.SourceSystem in('OPENBOX','TIRS')
		--AND AccountCode IN ('21101', '41101')
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
	AND AM.PolicySource = CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END
WHERE (GD1 = 'OPENBOX' OR GD1 LIKE 'TIRS%')
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD,CASE WHEN GD1 = 'OPENBOX' THEN 'OPENBOX' ELSE 'TIRS' END

UNION ALL

SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3)) COLLATE SQL_Latin1_General_CP1_CI_AS
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = 'TIRS'
	,AmountUSD = CAST(CAST(ISNULL(SUM(CEDED_UEPR_USD * AM.Multiplier * -1), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(CEDED_UEPR_OC * AM.Multiplier * -1), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((CEDED_UEPR_OC * AM.Multiplier * -1) * RPTCURR1)), 0) AS DECIMAL(19,2))
	
FROM EDW_PREPROD.dbo.V_AT_TIRS_CEDED_UEPR RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.AT.AccountingTreatmentCustomizations cust
	INNER JOIN accounting.AT.AccountingTreatment acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.AT.AccountingTreatmentControl cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID in('900454')
		AND cont.Active = 1
		AND cust.SourceSystem in('TIRS')
		--AND AccountCode IN ('21101', '41101')
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
	
WHERE (GD1 LIKE 'TIRS%')
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD

UNION ALL

SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))  COLLATE SQL_Latin1_General_CP1_CI_AS
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = 'TIRS'
	,AmountUSD = CAST(CAST(ISNULL(SUM(CEDED_DAC_USD * AM.Multiplier * -1), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(CEDED_DAC_OC * AM.Multiplier * -1), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((CEDED_DAC_OC * AM.Multiplier * -1) * RPTCURR1)), 0) AS DECIMAL(19,2))
	
FROM EDW_PREPROD.dbo.V_AT_TIRS_CEDED_DAC RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.AT.AccountingTreatmentCustomizations cust
	INNER JOIN accounting.AT.AccountingTreatment acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.AT.AccountingTreatmentControl cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID in('900455')
		AND cont.Active = 1
		AND cust.SourceSystem in('TIRS')
		--AND AccountCode IN ('21101', '41101')
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU

WHERE (GD1 LIKE 'TIRS%')
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD




	
