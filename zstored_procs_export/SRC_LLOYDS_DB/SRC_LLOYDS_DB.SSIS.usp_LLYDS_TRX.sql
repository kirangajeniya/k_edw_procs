-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TRX




CREATE PROCEDURE [SSIS].[usp_LLYDS_TRX]






AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_TRX
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\09_TRX.sql









*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/



SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY


SET @vsPrintMessage =  'Insert Into STG_TDS_Financials_LLYDS...'

return 0


TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_LLYDS



INSERT INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS (
PolicyCoverageCode,				
RIPolicyCoverageCode,				
PolicySectionDetailCode,			
RIPolicySectionDetailCode,			
Time_TransactionDate,				
Time_AccountingDate,				
Time_ReportingDate,				
Time_EntryDate,					
Time_AccountedFromDate,			
Time_AccountedToDate,				
Time_AccountingPeriod,				
Time_GeniusTransactionDate,		
Participant_MajorParticipantCode,	
Participant_MinorParticipantCode,	
JournalTypeCode,					
TransactionTypeCode,				
RevenueCode,
RevenueCodeName,						
OrigCurrencyCode,					
GrossRICode,						
PremiumFlag,						
AccumulationSequence,				
TransactionAmount,					
TransactionAmountUSD,				
ExchangeRate,						
AuditNumber,						
CededPremiumPercentage,			
StatsLedgerSeq,					
EarningsStart,						
EarningsEnd,						
TotalEarningDays,					
Participant_ShareOfWhole,			
StatsHeaderSeq,					
PayeeCode,							
ClaimsSectionCode,					
StatsSecSeq,						
StatsAmtSeq,						
StatsPostingSeq,					
OrigBrkrCode,						
TransactionBranchCode,				
TransactionBrokerCode,				
TransactionInsurerCode,			
TransactionAssuredCode,			
NarrativeGroupCode,				
TransDesc,							
TransactionRef1,					
TransactionRef2,					
ClosedAmtOrig,						
ClosedAmtAcct,						
TotAllocAmtOrig,					
TotAllocAmtUSD,					
SettXDiffUSD,						
WriteOffOrig,						
WriteOffUSD,						
WriteOffSett,						
WriteOffSettCurr,					
SettlementDueDate,					
AllocationStatus,					
TotUnallocAmtOrig,					
TotUnallocAmtUSD,					
PreAllocationGroup,				
LineOfBusinessCode,				
LineOfBusiness,					
TransactionASLOB,					
Time_AdjustedAccountingPeriod,
PolicyCode,
ICP,
ICP_Flag,
PolicyState,
FinProdGroup,
ReserveGroup,
TXN_PROD_DEPT_CD,
TXN_PROD_DEPT_NM,
DARWIN_TRX_ID,
COVERAGE,
PayDate,
SignedLinePCT,
ACTL_SGN_LN_PCT,
ACTL_SGN_ORDER_PCT	
)
SELECT 
PolicyCoverageCode						= '-9999',---Its at the PolicySectionDetail level
RIPolicyCoverageCode					= '-9999',
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= '-9999',
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtSigningDate,101) + ' 00:00:00',
Time_AccountingDate						= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Participant_MajorParticipantCode		= '-9999',
Participant_MinorParticipantCode		= '-9999',
JournalTypeCode							= '3', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
RevenueCode								= PSL.RevenueCode,
RevenueCodeName							= PSL.RevenueCodeName,
OrigCurrencyCode						= OrigCurr.OriginalCurrencyCode,
GrossRICode								= '1', -- gross 0=RI
PremiumFlag								= CASE PSL.RevenueCode WHEN 'PRM' THEN 'Y' ELSE '-9999' END,--'Y',
AccumulationSequence					= CASE PSL.RevenueCode WHEN 'PRM' THEN '1' ELSE '2' END,
TransactionAmount						= PSL.dAmountGrossOrig,---How can these be equal?. Will have to refer the exchange rate at that time
TransactionAmountUSD					= CAST((PSL.dAmountGrossOrig/PSL.dSectionPremiumROE) AS DECIMAL(22,2)),
ExchangeRate							= PSL.dSectionPremiumROE,
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
CededPremiumPercentage					= 0,
StatsLedgerSeq							= 'LT' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
EarningsStart							= CONVERT(VARCHAR,CAST(P.PolicyInceptionDate AS DATE),101) + ' 00:00:00',--PolicyIncepionDate
EarningsEnd								= CONVERT(VARCHAR,CAST(P.PolicyExpiryDate AS DATE),101) + ' 00:00:00',--PolicyExpiryDate
TotalEarningDays						= 0,					
Participant_ShareOfWhole				= 0,
StatsHeaderSeq							= 'LT' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
PayeeCode								= COALESCE(brkr.CompanyCode,'-9999'), ---for now. This has to be the brokercode
ClaimsSectionCode						= '-9999',
StatsSecSeq								= CONVERT(VARCHAR,PSL.lTypeOfDeductionKey),
StatsAmtSeq								= CONVERT(VARCHAR,PSL.lTypeOfTransactionKey),
StatsPostingSeq							= '0',
OrigBrkrCode							= COALESCE(brkr.CompanyCode,'-9999'),---same as broker code
TransactionBranchCode					= COALESCE(P.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= '-9999', --for now
TransactionInsurerCode					= COALESCE(P.Company_InsuredCode,'-9999'), -- get carrier
TransactionAssuredCode					= COALESCE(P.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.nSigningNo),
ClosedAmtOrig							= 0,
ClosedAmtAcct							= 0,
TotAllocAmtOrig							= 0,
TotAllocAmtUSD							= 0,
SettXDiffUSD							= 0,
WriteOffOrig							= 0,
WriteOffUSD								= 0,
WriteOffSett							= 0,
WriteOffSettCurr						= 0,
SettlementDueDate						= CONVERT(VARCHAR,dtSettlementDueDate,101),
AllocationStatus						= '2', -- fully allocated
TotUnallocAmtOrig						= 0,
TotUnallocAmtUSD						= 0,
PreAllocationGroup						= '-9999', 
LineOfBusinessCode						= SD.lobcode, 
LineOfBusiness							= SD.lobname,
TransactionASLOB						= '-9999',--CAST(ISNULL(trx.aslob,'-9999') as VARCHAR(10)),--Ask Tom what this is?
Time_AdjustedAccountingPeriod			= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
PolicyCode								= SD.PolicyCode,
ICP										= NULL,--for now. Tom to get back
ICP_Flag								= NULL,---for now. Tom to get back
--ICP								= case 
--										when CONVERT(DATETIME,POLICY_EFF_DATE) < '10/20/2008' THEN '0'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) < '01/01/2010' and  CONVERT(DATETIME,POLICY_EFF_DATE)>= '10/20/2008' AND CARRIER_ABBREV = 'DSI' AND POLICY_ACCOUNT_STATE <> 'FL' THEN '0.63'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) < '01/01/2010' and  CONVERT(DATETIME,POLICY_EFF_DATE)>= '10/20/2008' AND CARRIER_ABBREV = 'DSI' AND POLICY_ACCOUNT_STATE = 'FL' THEN '0.45'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) >= '01/01/2010' and CARRIER_ABBREV = 'DSI' AND POLICY_ACCOUNT_STATE = 'FL'  THEN '0.50'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) >= '01/01/2010' and CARRIER_ABBREV = 'DSI' AND POLICY_ACCOUNT_STATE <> 'FL'  THEN '0.70'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) >= '10/20/2008' AND POLICY_ACCOUNT_STATE = 'FL' AND CARRIER_ABBREV <> 'DSI' then '0.50'
--										when CONVERT(DATETIME,POLICY_EFF_DATE) >= '10/20/2008' AND POLICY_ACCOUNT_STATE <> 'FL' AND CARRIER_ABBREV <> 'DSI' then '0.70' 
--										else '0' end,
--ICP_FLAG							= case when CONVERT(DATETIME,POLICY_EFF_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
PolicyState							= NULL,
FinProdGroup						= NULL,
RESERVEGROUP						= NULL,
TXN_PROD_DEPT_CD					= P.DEPT_CD,
TXN_PROD_DEPT_NM					= DEPT.DEPT_NAME,
DARWIN_TRX_ID						= NULL,
COVERAGE							= NULL,
PayDate								= ISNULL(CONVERT(VARCHAR,dtActualPaymentDate,101),'01/01/1900'),---This would be null for the initial messages
SignedLinePCT						= ISNULL((PSL.dSignedLine*PSL.dSignedOrder)/100,0),
ACTL_SGN_LN_PCT						= ISNULL(PSL.dSignedLine,0),
ACTL_SGN_ORDER_PCT					= ISNULL(PSL.dSignedOrder,0)	
--INTO trxtest



FROM

SRC_LLOYDS_DB.dbo.PolicySigningLinked PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON SD.lOriginalPolicySectionKey=PSL.lOriginalPolicySectionKey
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
ON PSL.lPolicyKey=P.lPolicyKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_Broker_LLYDS brkr
ON PSL.lBrokerContactKey=brkr.lContactKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS OrigCurr
ON PSL.lOriginalCurrencyKey=OrigCurr.lcurrencykey
LEFT JOIN EDW_Staging.dbo.STG_CBE_Department_LLYDS DEPT
ON DEPT.DEPT_CD=P.DEPT_CD
WHERE TransactionTypeName NOT LIKE '%RI %'---Do not include ceded Transactions










END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

































