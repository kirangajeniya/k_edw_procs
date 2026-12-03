-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_TRX






CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_TRX]






AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_TRX
* Parameters: None
*			
*  
* Purpose:	Populate RI Data for Lloyds	
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


return 0
SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY


SET @vsPrintMessage =  'Insert Into STG_TDS_Financials_LLYDS_RI...'

IF EXISTS (SELECT * FROM EDW_Staging.dbo.sysobjects where name = 'STG_TDS_Financials_LLYDS_RI')
DROP TABLE EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI

--TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI


--INSERT INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI (
--PolicyCoverageCode,				
--RIPolicyCoverageCode,				
--PolicySectionDetailCode,			
--RIPolicySectionDetailCode,			
--Time_TransactionDate,				
--Time_AccountingDate,				
--Time_ReportingDate,				
--Time_EntryDate,					
--Time_AccountedFromDate,			
--Time_AccountedToDate,				
--Time_AccountingPeriod,				
--Time_GeniusTransactionDate,		
--Participant_MajorParticipantCode,	
--Participant_MinorParticipantCode,	
--JournalTypeCode,					
--TransactionTypeCode,				
--RevenueCode,
--RevenueCodeName,						
--OrigCurrencyCode,					
--GrossRICode,						
--PremiumFlag,						
--AccumulationSequence,				
--TransactionAmount,					
--TransactionAmountUSD,				
--ExchangeRate,						
--AuditNumber,						
--CededPremiumPercentage,			
--StatsLedgerSeq,					
--EarningsStart,						
--EarningsEnd,						
--TotalEarningDays,					
--Participant_ShareOfWhole,			
--StatsHeaderSeq,					
--PayeeCode,							
--ClaimsSectionCode,					
--StatsSecSeq,						
--StatsAmtSeq,						
--StatsPostingSeq,					
--OrigBrkrCode,						
--TransactionBranchCode,				
--TransactionBrokerCode,				
--TransactionInsurerCode,			
--TransactionAssuredCode,			
--NarrativeGroupCode,				
--TransDesc,							
--TransactionRef1,					
--TransactionRef2,					
--ClosedAmtOrig,						
--ClosedAmtAcct,						
--TotAllocAmtOrig,					
--TotAllocAmtUSD,					
--SettXDiffUSD,						
--WriteOffOrig,						
--WriteOffUSD,						
--WriteOffSett,						
--WriteOffSettCurr,					
--SettlementDueDate,					
--AllocationStatus,					
--TotUnallocAmtOrig,					
--TotUnallocAmtUSD,					
--PreAllocationGroup,				
--LineOfBusinessCode,				
--LineOfBusiness,					
--TransactionASLOB,					
--Time_AdjustedAccountingPeriod,
--PolicyCode,
--ICP,
--ICP_Flag,
--CededPolicyCode,
--PolicyState,
--FinProdGroup,
--ReserveGroup,
--TXN_PROD_DEPT_CD,
--TXN_PROD_DEPT_NM,
--DARWIN_TRX_ID,
--COVERAGE,
--PayDate,
--SignedLinePCT
--)




;WITH CTE_RI_TRX

AS

(


SELECT 
PolicyCoverageCode						= '-9999',---Its at the PolicySectionDetail level
RIPolicyCoverageCode					= '-9999',
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= SDRI.SectionDetailCode,
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtSigningDate,101) + ' 00:00:00',
Time_AccountingDate						= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Participant_MajorParticipantCode		= '-9999',
Participant_MinorParticipantCode		= 'LR' + CAST(PSL.ParticipantNumber AS VARCHAR(20)),
JournalTypeCode							= '3', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
RevenueCode								= 'PRM',
RevenueCodeName							= 'Premium',
OrigCurrencyCode						= PSL.OriginalCurrencyCode,
GrossRICode								= '0', -- gross 0=RI
PremiumFlag								= 'Y',
AccumulationSequence					= '1',
TransactionAmount						= PSL.PremiumAmountOrig,---How can these be equal?. Will have to refer the exchange rate at that time
TransactionAmountUSD					= PremiumAmountUSD,
ExchangeRate							= CONVERT(DECIMAL(15,8),PSL.ROE),
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
CededPremiumPercentage					= CONVERT(DECIMAL(18,7),CededPCT/100),
StatsLedgerSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
EarningsStart							= CONVERT(VARCHAR,CAST(PSL.AccountedFromDate AS DATE),101) + ' 00:00:00',--PolicyIncepionDate
EarningsEnd								= CONVERT(VARCHAR,CAST(PSL.AccountedToDate AS DATE),101) + ' 00:00:00',--PolicyExpiryDate
TotalEarningDays						= 0,--this will be computed in the earnings proc					
Participant_ShareOfWhole				= CONVERT(DECIMAL(18,7),RIPartPropnPCT/100),
StatsHeaderSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
PayeeCode								= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode
ClaimsSectionCode						= '-9999',
StatsSecSeq								= CONVERT(VARCHAR,PSL.r3_n_omr),
StatsAmtSeq								= CONVERT(VARCHAR,PSL.ParticipantNumber),
StatsPostingSeq							= '0',--for Premium
OrigBrkrCode							= '-9999', ---for now. This has to be the brokercode
TransactionBranchCode					= COALESCE(PRI.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= COALESCE(PRI.Company_BrokerCode,'-9999'), 
TransactionInsurerCode					= COALESCE(PRI.Company_InsuredCode,'-9999'), 
TransactionAssuredCode					= COALESCE(PRI.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.CededPolicyReference),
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
LineOfBusinessCode						= PRI.lobcode, 
LineOfBusiness							= PRI.lobname,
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
CededPolicyCode						= PRI.PolicyCode,
PolicyState							= NULL,
FinProdGroup						= NULL,
RESERVEGROUP						= NULL,
TXN_PROD_DEPT_CD					= PRI.DEPT_CD,
TXN_PROD_DEPT_NM					= PRI.DEPT_NAME,
DARWIN_TRX_ID						= NULL,
COVERAGE							= NULL,
PayDate								= ISNULL(CONVERT(VARCHAR,PSL.dtSigningDate,101),'01/01/1900'),---This would be null for the initial messages
SignedLinePCT						= PSL.dSignedLine

--INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI

FROM

SRC_LLOYDS_DB.dbo.PolicyRISigning PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS_RI PRI
ON PRI.lPolicyKey=PSL.r3_n_omr
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI SDRI
ON PRI.lPolicyKey=SDRI.lPolicyKey
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON PSL.lOriginalPolicySectionKey=SD.lOriginalPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey

/*********************************
Taxes commissions and fees
**********************************/

UNION ALL

/**************************
COMM
***************************/

SELECT 
PolicyCoverageCode						= '-9999',---Its at the PolicySectionDetail level
RIPolicyCoverageCode					= '-9999',
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= SDRI.SectionDetailCode,
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtSigningDate,101) + ' 00:00:00',
Time_AccountingDate						= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Participant_MajorParticipantCode		= '-9999',
Participant_MinorParticipantCode		= 'LR' + CAST(PSL.ParticipantNumber AS VARCHAR(20)),
JournalTypeCode							= '3', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
RevenueCode								= 'LR15',---change this
RevenueCodeName							= 'Commission',---change this
OrigCurrencyCode						= PSL.OriginalCurrencyCode,
GrossRICode								= '0', -- gross 0=RI
PremiumFlag								= 'N',
AccumulationSequence					= '2',
TransactionAmount						= PSL.CommOrig,--change this
TransactionAmountUSD					= PSL.CommUSD,---change this
ExchangeRate							= CONVERT(DECIMAL(15,8),PSL.ROE),
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
CededPremiumPercentage					= CONVERT(DECIMAL(18,7),CededPCT/100),
StatsLedgerSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
EarningsStart							= CONVERT(VARCHAR,CAST(PSL.AccountedFromDate AS DATE),101) + ' 00:00:00',--PolicyIncepionDate
EarningsEnd								= CONVERT(VARCHAR,CAST(PSL.AccountedToDate AS DATE),101) + ' 00:00:00',--PolicyExpiryDate
TotalEarningDays						= 0,--this will be computed in the earnings proc					
Participant_ShareOfWhole				= CONVERT(DECIMAL(18,7),RIPartPropnPCT/100),
StatsHeaderSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
PayeeCode								= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode
ClaimsSectionCode						= '-9999',
StatsSecSeq								= CONVERT(VARCHAR,PSL.r3_n_omr),
StatsAmtSeq								= CONVERT(VARCHAR,PSL.ParticipantNumber),
StatsPostingSeq							= '1',--for comission--chnage this
OrigBrkrCode							= '-9999', ---for now. This has to be the brokercode
TransactionBranchCode					= COALESCE(PRI.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode, --for now
TransactionInsurerCode					= COALESCE(PRI.Company_InsuredCode,'-9999'), -- get carrier
TransactionAssuredCode					= COALESCE(PRI.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.CededPolicyReference),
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
LineOfBusinessCode						= PRI.lobcode, 
LineOfBusiness							= PRI.lobname,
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
CededPolicyCode						= PRI.PolicyCode,
PolicyState							= NULL,
FinProdGroup						= NULL,
RESERVEGROUP						= NULL,
TXN_PROD_DEPT_CD					= PRI.DEPT_CD,
TXN_PROD_DEPT_NM					= PRI.DEPT_NAME,
DARWIN_TRX_ID						= NULL,
COVERAGE							= NULL,
PayDate								= ISNULL(CONVERT(VARCHAR,PSL.dtSigningDate,101),'01/01/1900'),---This would be null for the initial messages
SignedLinePCT						= PSL.dSignedLine

--INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI

FROM

SRC_LLOYDS_DB.dbo.PolicyRISigning PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS_RI PRI
ON PRI.lPolicyKey=PSL.r3_n_omr
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI SDRI
ON PRI.lPolicyKey=SDRI.lPolicyKey
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON PSL.lOriginalPolicySectionKey=SD.lOriginalPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey
WHERE PSL.CommOrig <> 0


UNION ALL

/**************************
BROKERAGE
***************************/

SELECT 
PolicyCoverageCode						= '-9999',---Its at the PolicySectionDetail level
RIPolicyCoverageCode					= '-9999',
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= SDRI.SectionDetailCode,
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtSigningDate,101) + ' 00:00:00',
Time_AccountingDate						= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Participant_MajorParticipantCode		= '-9999',
Participant_MinorParticipantCode		= 'LR' + CAST(PSL.ParticipantNumber AS VARCHAR(20)),
JournalTypeCode							= '3', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
RevenueCode								= 'LR14',---change this
RevenueCodeName							= 'Brokerage',---change this
OrigCurrencyCode						= PSL.OriginalCurrencyCode,
GrossRICode								= '0', -- gross 0=RI
PremiumFlag								= 'N',
AccumulationSequence					= '2',
TransactionAmount						= PSL.BrokerageOrig,--change this
TransactionAmountUSD					= PSL.BrokerageUSD,---change this
ExchangeRate							= CONVERT(DECIMAL(15,8),PSL.ROE),
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
CededPremiumPercentage					= CONVERT(DECIMAL(18,7),CededPCT/100),
StatsLedgerSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
EarningsStart							= CONVERT(VARCHAR,CAST(PSL.AccountedFromDate AS DATE),101) + ' 00:00:00',--PolicyIncepionDate
EarningsEnd								= CONVERT(VARCHAR,CAST(PSL.AccountedToDate AS DATE),101) + ' 00:00:00',--PolicyExpiryDate
TotalEarningDays						= 0,--this will be computed in the earnings proc					
Participant_ShareOfWhole				= CONVERT(DECIMAL(18,7),RIPartPropnPCT/100),
StatsHeaderSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
PayeeCode								= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode
ClaimsSectionCode						= '-9999',
StatsSecSeq								= CONVERT(VARCHAR,PSL.r3_n_omr),
StatsAmtSeq								= CONVERT(VARCHAR,PSL.ParticipantNumber),
StatsPostingSeq							= '2',--for Brokerage--chnage this
OrigBrkrCode							= '-9999', ---for now. This has to be the brokercode
TransactionBranchCode					= COALESCE(PRI.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode
TransactionInsurerCode					= COALESCE(PRI.Company_InsuredCode,'-9999'), -- get carrier
TransactionAssuredCode					= COALESCE(PRI.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.CededPolicyReference),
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
LineOfBusinessCode						= PRI.lobcode, 
LineOfBusiness							= PRI.lobname,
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
CededPolicyCode						= PRI.PolicyCode,
PolicyState							= NULL,
FinProdGroup						= NULL,
RESERVEGROUP						= NULL,
TXN_PROD_DEPT_CD					= PRI.DEPT_CD,
TXN_PROD_DEPT_NM					= PRI.DEPT_NAME,
DARWIN_TRX_ID						= NULL,
COVERAGE							= NULL,
PayDate								= ISNULL(CONVERT(VARCHAR,PSL.dtSigningDate,101),'01/01/1900'),---This would be null for the initial messages
SignedLinePCT						= PSL.dSignedLine

--INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI

FROM

SRC_LLOYDS_DB.dbo.PolicyRISigning PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS_RI PRI
ON PRI.lPolicyKey=PSL.r3_n_omr
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI SDRI
ON PRI.lPolicyKey=SDRI.lPolicyKey
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON PSL.lOriginalPolicySectionKey=SD.lOriginalPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey
WHERE PSL.BrokerageOrig <> 0


UNION ALL


/**************************
TAX
***************************/

SELECT 
PolicyCoverageCode						= '-9999',---Its at the PolicySectionDetail level
RIPolicyCoverageCode					= '-9999',
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= SDRI.SectionDetailCode,
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtSigningDate,101) + ' 00:00:00',
Time_AccountingDate						= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Participant_MajorParticipantCode		= '-9999',
Participant_MinorParticipantCode		= 'LR' + CAST(PSL.ParticipantNumber AS VARCHAR(20)),
JournalTypeCode							= '3', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
RevenueCode								= 'LR35',---change this
RevenueCodeName							= 'Tax',---change this
OrigCurrencyCode						= PSL.OriginalCurrencyCode,
GrossRICode								= '0', -- gross 0=RI
PremiumFlag								= 'N',
AccumulationSequence					= '2',
TransactionAmount						= PSL.TaxOrig,--change this
TransactionAmountUSD					= PSL.TaxUSD,---change this
ExchangeRate							= CONVERT(DECIMAL(15,8),PSL.ROE),
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
CededPremiumPercentage					= CONVERT(DECIMAL(18,7),CededPCT/100),
StatsLedgerSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
EarningsStart							= CONVERT(VARCHAR,CAST(PSL.AccountedFromDate AS DATE),101) + ' 00:00:00',--PolicyIncepionDate
EarningsEnd								= CONVERT(VARCHAR,CAST(PSL.AccountedToDate AS DATE),101) + ' 00:00:00',--PolicyExpiryDate
TotalEarningDays						= 0,--this will be computed in the earnings proc					
Participant_ShareOfWhole				= CONVERT(DECIMAL(18,7),RIPartPropnPCT/100),
StatsHeaderSeq							= 'LTRI' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
PayeeCode								= COALESCE(PRI.Company_BrokerCode,'-9999'), ---for now. This has to be the brokercode
ClaimsSectionCode						= '-9999',
StatsSecSeq								= CONVERT(VARCHAR,PSL.r3_n_omr),
StatsAmtSeq								= CONVERT(VARCHAR,PSL.ParticipantNumber),
StatsPostingSeq							= '3',--for Brokerage--change this
OrigBrkrCode							= '-9999', ---for now. This has to be the brokercode
TransactionBranchCode					= COALESCE(PRI.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= COALESCE(PRI.Company_BrokerCode,'-9999'), 
TransactionInsurerCode					= COALESCE(PRI.Company_InsuredCode,'-9999'),
TransactionAssuredCode					= COALESCE(PRI.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.CededPolicyReference),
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
LineOfBusinessCode						= PRI.lobcode, 
LineOfBusiness							= PRI.lobname,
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
CededPolicyCode						= PRI.PolicyCode,
PolicyState							= NULL,
FinProdGroup						= NULL,
RESERVEGROUP						= NULL,
TXN_PROD_DEPT_CD					= PRI.DEPT_CD,
TXN_PROD_DEPT_NM					= PRI.DEPT_NAME,
DARWIN_TRX_ID						= NULL,
COVERAGE							= NULL,
PayDate								= ISNULL(CONVERT(VARCHAR,PSL.dtSigningDate,101),'01/01/1900'),---This would be null for the initial messages
SignedLinePCT						= PSL.dSignedLine

--INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI

FROM

SRC_LLOYDS_DB.dbo.PolicyRISigning PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS_RI PRI
ON PRI.lPolicyKey=PSL.r3_n_omr
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI SDRI
ON PRI.lPolicyKey=SDRI.lPolicyKey
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON PSL.lOriginalPolicySectionKey=SD.lOriginalPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey
WHERE PSL.TaxOrig <> 0


/********************************************************
May have to add more based on conversation with Dan
*********************************************************/

)


/**************************************
Recreate the table from the above CTE
***************************************/

SELECT * INTO EDW_Staging.dbo.STG_TDS_Financials_LLYDS_RI FROM CTE_RI_TRX








END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END



































