-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TDS_Financials_Update

















CREATE PROCEDURE [SSIS].[usp_LLYDS_TDS_Financials_Update]

@pnETLLoadID INT

AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_STG_TDS_Financials_Update
* Parameters: None
*			
*  
* Purpose:	Update Lloyds finacial tables for all the new records inserted by
* the data flow task 





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX),
@vnETLLoadID INT

BEGIN TRY

SET @vsPrintMessage =  'Update....'
SET @vnETLLoadID=@pnETLLoadID



UPDATE TDS
SET 
--change based in inception..there are policies with future inception dates in that case AccountingPeriod should be inception date
Time_TransactionDate				= CONVERT(VARCHAR,TransactionDate,101) + ' 00:00:00'
,Time_AccountingDate				= RIGHT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),4) + 'M' + LEFT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),2) + 'D' + '01'
,Time_ReportingDate					= RIGHT(CONVERT(VARCHAR,TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,TransactionDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,TransactionDate,101),4,2)
,Time_EntryDate						= RIGHT(CONVERT(VARCHAR,TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,TransactionDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,TransactionDate,101),4,2)
,Time_AccountingPeriod				= RIGHT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),4) + 'M' + LEFT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),2)
,RevenueCode						= CASE TDS.lTypeOfDeductionKey WHEN 0 THEN 'PRM' ELSE REV.RevenueCode END
,OrigCurrencyCode					= OrigCurr.OriginalCurrencyCode
,PremiumFlag						= CASE TDS.lTypeOfDeductionKey WHEN 0 THEN 'Y' ELSE '-9999' END--'Y'
,AccumulationSequence				= CASE TDS.lTypeOfDeductionKey WHEN 0 THEN '1' ELSE '2' END
,TransactionAmountUSD				= CONVERT(DECIMAL(20,2),TDS.TransactionAmount/ExchangeRate)
,TransactionAmountNetUSD			= CONVERT(DECIMAL(20,2),TDS.TransactionAmountNet/ExchangeRate)
,AuditNumber						= CONVERT(VARCHAR,TDSFinancialsLloydsID)
,StatsLedgerSeq						= '0'
,StatsHeaderSeq						= 'LT' + CONVERT(VARCHAR,TDS.TDSFinancialsLloydsID)
,PayeeCode							= COALESCE(BRKR.CompanyCode,'-9999')
,StatsSecSeq						= '0'
,StatsAmtSeq						= '0'
,StatsPostingSeq					= '0'
,OrigBrkrCode						= COALESCE(BRKR.CompanyCode,'-9999')
,TransactionBranchCode				= 'LLY'
,TransactionBrokerCode				= COALESCE(BRKR.CompanyCode,'-9999')
,TransactionInsurerCode				= 'AWAL'
,TransactionAssuredCode				= COALESCE(ASSRD.CompanyCode,'-9999')
,TransDesc							= 'Premium'
,TransactionRef2					= ''
,LineOfBusinessCode					= COALESCE(LOB.sCode,'-9999')
,LineOfBusiness						= COALESCE(LOB.sTypeOfSection,'Uncoded')
,Time_AdjustedAccountingPeriod		= RIGHT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),4) + 'M' + LEFT(CONVERT(VARCHAR,(CASE WHEN PA.dtPeriodFrom >=ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') THEN PA.dtPeriodFrom ELSE ISNULL(v_ActiveDate.ActiveDate,'1900-01-01') END),101),2)
,TransactionProdDeptCode			= COALESCE(DEPT.scode,'-9999')
,RevenueCodeName					= CASE TDS.lTypeOfDeductionKey WHEN 0 THEN 'Premium' ELSE COALESCE(REV.RevenueCodeName,'Uncoded') END
,TransactionProdDeptName			= COALESCE(DEPT.sSubDivision,'Uncoded')
,ICP								= 0
,ICP_Flag							= 'Gross'
,lPolicyKey							= PA.lPolicyKey
,IncludeInPremiumReportingFlag		= CASE WHEN (TDS.SectionStatus='VOID' OR TDS.SectionStatus LIKE 'Submission%' OR TDS.SectionStatus LIKE 'Quote%' OR TDS.SectionStatus ='Declined') THEN 0 ELSE 1 END
,Time_ActiveDate					= RIGHT(CONVERT(VARCHAR,v_ActiveDate.ActiveDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,v_ActiveDate.ActiveDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,v_ActiveDate.ActiveDate,101),4,2)
,ActiveDate							= v_ActiveDate.ActiveDate
,RiskLocationCountryName			= RLOC.CountryName



FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS TDS
JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON TDS.lPolicyActivityKey=PA.lPolicyActivityKey
LEFT JOIN 
(
SELECT PS.lOriginalPolicySectionKey, MIN(ast.dtTransition) AS ActiveDate
FROM dbo.PolicySection PS
INNER JOIN	dbo.AuditStateTransitions ast	
ON ast.lEntityKey = 614
AND ast.lInstanceKey = ps.lOriginalPolicySectionKey
INNER JOIN	dbo.EntityStateMembers esm		
ON esm.lEntityStateMemberKey = ast.lEntityStatememberKey
WHERE esm.sEntityStateMember='Written'
GROUP BY PS.lOriginalPolicySectionKey
)v_ActiveDate
ON TDS.lOriginalPolicySectionKey=v_ActiveDate.lOriginalPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_Broker_LLYDS BRKR
ON TDS.lBrokerContactKey=brkr.lContactKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS OrigCurr
ON TDS.lOriginalCurrencyKey=OrigCurr.lcurrencykey
LEFT JOIN SRC_LLOYDS_DB.dbo.SubDivision DEPT
ON TDS.lsubdivisionkey=DEPT.lsubdivisionkey 
LEFT JOIN EDW_Staging.dbo.STG_CBE_RevenueCode_LLYDS REV
ON TDS.lTypeOfDeductionKey=REV.lTypeOfDeductionKey 
LEFT JOIN EDW_Staging.dbo.STG_CBE_Company_LLYDS ASSRD
ON TDS.lAssuredContactKey=ASSRD.lContactKey
LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfSection LOB
ON TDS.lTypeOfSectionKey=LOB.lTypeOfSectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_DomicileCountry_LLYDS RLOC
ON RLOC.lCountryKey=TDS.lRiskLocationCountryKey
WHERE ETLLoadID=@vnETLLoadID











/**********************************
Update Accounting Dates based on the versions
**********************************/
UPDATE TDS
SET
Time_AccountedFromDate				= RIGHT(CONVERT(VARCHAR,PA.dtPeriodFrom,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PA.dtPeriodFrom,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PA.dtPeriodFrom,101),4,2)
,Time_AccountedToDate				= RIGHT(CONVERT(VARCHAR,ISNULL(PA.dtCancel,PA.dtPeriodTo),101),4) + 'M' + LEFT(CONVERT(VARCHAR,ISNULL(PA.dtCancel,PA.dtPeriodTo),101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,ISNULL(PA.dtCancel,PA.dtPeriodTo),101),4,2)
,EarningsStart						= CONVERT(VARCHAR,PA.dtPeriodFrom,101) + ' 00:00:00'--RIGHT(CONVERT(VARCHAR,PA.dtPeriodFrom,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PA.dtPeriodFrom,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PA.dtPeriodFrom,101),4,2)
,EarningsEnd						= CONVERT(VARCHAR,ISNULL(PA.dtCancel,PA.dtPeriodTo),101) + ' 00:00:00'
,TotalEarningDays					= DATEDIFF("d",PA.dtPeriodFrom,ISNULL(PA.dtCancel,PA.dtPeriodTo))

FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS TDS
JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON TDS.lPolicyActivityKey=PA.lPolicyActivityKey



END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

































































