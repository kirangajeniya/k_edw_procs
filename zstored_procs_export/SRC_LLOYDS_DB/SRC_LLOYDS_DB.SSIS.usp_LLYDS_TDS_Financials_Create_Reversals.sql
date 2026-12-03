-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TDS_Financials_Create_Reversals














--select * from SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS



CREATE PROCEDURE [SSIS].[usp_LLYDS_TDS_Financials_Create_Reversals]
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

SET @vsPrintMessage =  'Create Reversals....'
SET @vnETLLoadID=@pnETLLoadID


/***********************
Update the inActive=0 for all the parent and reversal records
************************/


UPDATE TDS
SET isActive=0
FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS TDS
JOIN EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Reversal REV
ON REV.TDSFinancialsLloydsID=TDS.TDSFinancialsLloydsID






INSERT INTO SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS
(
lPolicyLiabilityKey
,lPolicyLiabilityDeductionKey
,lPolicySectionKey
,lPolicyActivityKey
,lOriginalPolicySectionKey
,lTypeOfDeductionKey
,lOriginalCurrencyKey
,lBrokerContactKey
,lAssuredContactKey
,lTypeOfSectionKey
,lSubdivisionKey
,lChkSectionStatus
,PolicyCoverageCode
,RIPolicyCoverageCode
,PolicySectionDetailCode
,RIPolicySectionDetailCode
,Time_TransactionDate
,Time_AccountingDate
,Time_ReportingDate
,Time_EntryDate
,Time_AccountedFromDate
,Time_AccountedToDate
,Time_AccountingPeriod
,Participant_MajorParticipantCode
,Participant_MinorParticipantCode
,JournalTypeCode
,TransactionTypeCode
,RevenueCode
,OrigCurrencyCode
,GrossRICode
,PremiumFlag
,AccumulationSequence
,TransactionAmount
,TransactionAmountUSD
,TransactionAmountNet
,TransactionAmountNetUSD
,ExchangeRate
,AuditNumber
,CededPremiumPercentage
,StatsLedgerSeq
,EarningsStart
,EarningsEnd
,TotalEarningDays
,Participant_ShareOfWhole
,StatsHeaderSeq
,PayeeCode
,ClaimsSectionCode
,StatsSecSeq
,StatsAmtSeq
,StatsPostingSeq
,OrigBrkrCode
,TransactionBranchCode
,TransactionBrokerCode
,TransactionInsurerCode
,TransactionAssuredCode
,NarrativeGroupCode
,TransDesc
,TransactionRef1
,TransactionRef2
,ClosedAmtOrig
,ClosedAmtAcct
,TotAllocAmtOrig
,TotAllocAmtUSD
,SettXDiffUSD
,WriteOffOrig
,WriteOffUSD
,WriteOffSett
,WriteOffSettCurr
,SettlementDueDate
,AllocationStatus
,TotUnallocAmtOrig
,TotUnallocAmtUSD
,PreAllocationGroup
,LineOfBusinessCode
,LineOfBusiness
,TransactionASLOB
,ICP
,ICP_Flag
,Time_AdjustedAccountingPeriod
,PolicyCode
,FinProdGroup
,ReserveGroup
,TransactionProdDeptCode
,RevenueCodeName
,TransactionProdDeptName
,SectionStatus
,SignedLinePCT
,ActualSignLinePCT
,ActualSignOrderPCT
,isActual
,EstimatedSignLinePCT
,ETLLoadID
,TransactionDate
,isActive
,BusinessType
,lPolicyKey
,TDSFinancialsLloydsReverseID
,lRiskLocationCountryKey
,RiskLocationCountryName
,IncludeInPremiumReportingFlag
,ActiveDate
,Time_ActiveDate	

)

SELECT
TDS.lPolicyLiabilityKey
,TDS.lPolicyLiabilityDeductionKey
,TDS.lPolicySectionKey
,TDS.lPolicyActivityKey
,TDS.lOriginalPolicySectionKey
,TDS.lTypeOfDeductionKey
,TDS.lOriginalCurrencyKey
,TDS.lBrokerContactKey
,TDS.lAssuredContactKey
,TDS.lTypeOfSectionKey
,TDS.lSubdivisionKey
,TDS.lChkSectionStatus
,TDS.PolicyCoverageCode
,TDS.RIPolicyCoverageCode
,TDS.PolicySectionDetailCode
,TDS.RIPolicySectionDetailCode
,Time_TransactionDate=CONVERT(VARCHAR,REV.TransactionDate,101) + ' 00:00:00'--change this
,Time_AccountingDate=Time_AccountingDate--RIGHT(CONVERT(VARCHAR,REV.TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,REV.TransactionDate,101),2) + 'D' + '01'--will be taken care of in the update accounting period proc based on entry date
,Time_ReportingDate= RIGHT(CONVERT(VARCHAR,REV.TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,REV.TransactionDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,REV.TransactionDate,101),4,2)
,Time_EntryDate= RIGHT(CONVERT(VARCHAR,REV.TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,REV.TransactionDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,REV.TransactionDate,101),4,2)
,TDS.Time_AccountedFromDate
,TDS.Time_AccountedToDate
,Time_AccountingPeriod=Time_AccountingPeriod--RIGHT(CONVERT(VARCHAR,REV.TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,REV.TransactionDate,101),2)
,TDS.Participant_MajorParticipantCode
,TDS.Participant_MinorParticipantCode
,TDS.JournalTypeCode
,TDS.TransactionTypeCode
,TDS.RevenueCode
,TDS.OrigCurrencyCode
,TDS.GrossRICode
,TDS.PremiumFlag
,TDS.AccumulationSequence
,(-1)*TDS.TransactionAmount
,(-1)*TransactionAmountUSD
,(-1)*TDS.TransactionAmountNet
,(-1)*TransactionAmountNetUSD
,TDS.ExchangeRate
,'0' AS AuditNumber
,CededPremiumPercentage
,StatsLedgerSeq
,EarningsStart
,EarningsEnd
,TotalEarningDays
,Participant_ShareOfWhole
,'0' AS StatsHeaderSeq
,PayeeCode
,ClaimsSectionCode
,StatsSecSeq
,StatsAmtSeq
,StatsPostingSeq
,OrigBrkrCode
,TransactionBranchCode
,TransactionBrokerCode
,TransactionInsurerCode
,TransactionAssuredCode
,NarrativeGroupCode
,'Premium Reversal' AS TransDesc
,TransactionRef1
,TransactionRef2
,ClosedAmtOrig
,ClosedAmtAcct
,TotAllocAmtOrig
,TotAllocAmtUSD
,SettXDiffUSD
,WriteOffOrig
,WriteOffUSD
,WriteOffSett
,WriteOffSettCurr
,SettlementDueDate
,AllocationStatus
,TotUnallocAmtOrig
,TotUnallocAmtUSD
,PreAllocationGroup
,LineOfBusinessCode
,LineOfBusiness
,TransactionASLOB
,ICP
,ICP_Flag
,Time_AdjustedAccountingPeriod=Time_AdjustedAccountingPeriod--RIGHT(CONVERT(VARCHAR,REV.TransactionDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,REV.TransactionDate,101),2)
,PolicyCode
,FinProdGroup
,ReserveGroup
,TransactionProdDeptCode
,RevenueCodeName
,TransactionProdDeptName
,SectionStatus
,SignedLinePCT
,ActualSignLinePCT
,ActualSignOrderPCT
,isActual
,EstimatedSignLinePCT
,ETLLoadID=@vnETLLoadID---this is required as the updated records should have the latest etlloadid
,TransactionDate=REV.TransactionDate
,isActive
,BusinessType
,lPolicyKey
,REV.TDSFinancialsLloydsID
,TDS.lRiskLocationCountryKey
,TDS.RiskLocationCountryName
,TDS.IncludeInPremiumReportingFlag
,ActiveDate
,Time_ActiveDate
FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS TDS
JOIN EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Reversal REV
ON REV.TDSFinancialsLloydsID=TDS.TDSFinancialsLloydsID

--select * from EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Reversal



/**********************************
Update Accounting Dates.
No need to update earnings measures as these would be in the proc:usp_LLYDS_STG_TDS_Financials_Update
**********************************/
UPDATE TDS
SET
--Time_AccountedFromDate	= RIGHT(SD.SectionDetailEndorsementStartDate,2) + 'M' + LEFT(SD.SectionDetailEndorsementStartDate,2) + 'D' + SUBSTRING(SD.SectionDetailEndorsementStartDate,4,2)
--,Time_AccountedToDate	= RIGHT(SD.SectionDetailEndorsementEndDate,2) + 'M' + LEFT(SD.SectionDetailEndorsementEndDate,2) + 'D' + SUBSTRING(SD.SectionDetailEndorsementEndDate,4,2)
--,EarningsStart			= RIGHT(SD.SectionDetailEndorsementStartDate,2) + 'M' + LEFT(SD.SectionDetailEndorsementStartDate,2) + 'D' + SUBSTRING(SD.SectionDetailEndorsementStartDate,4,2)
--,EarningsEnd			= RIGHT(SD.SectionDetailEndorsementEndDate,2) + 'M' + LEFT(SD.SectionDetailEndorsementEndDate,2) + 'D' + SUBSTRING(SD.SectionDetailEndorsementEndDate,4,2)
--,TotalEarningDays		= DATEDIFF("d",CAST(SD.SectionDetailEndorsementStartDate AS DATETIME),CAST(SD.SectionDetailEndorsementEndDate AS DATETIME))
AuditNumber			= CONVERT(VARCHAR,TDSFinancialsLloydsID)
,StatsHeaderSeq			= 'LT' + CONVERT(VARCHAR,TDS.TDSFinancialsLloydsID)
FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS TDS
--JOIN EDW_STAGING.dbo.STG_CBE_SectionDetail_LLYDS SD
--ON SD.lOriginalPolicySectionKey=TDS.lOriginalPolicySectionKey 
WHERE ETLLoadID=@vnETLLoadID
AND AuditNumber='0'






END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END



