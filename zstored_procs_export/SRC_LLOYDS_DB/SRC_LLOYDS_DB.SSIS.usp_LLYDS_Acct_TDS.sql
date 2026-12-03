-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Acct_TDS






CREATE PROCEDURE [SSIS].[usp_LLYDS_Acct_TDS]






AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Acct_TDS
* Parameters: None
*			
*  
* Purpose: Populate Lloyds Accounting TDS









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


SET @vsPrintMessage =  'Insert Into STG_TDS_Account_LLYDS...'




--select * from  EDW_Staging.dbo.STG_TDS_Account
--ALTER TABLE EDW_Staging.dbo.STG_TDS_Account_LLYDS
--ADD BankAccountDesc varchar(100)

TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Account_LLYDS

INSERT INTO EDW_Staging.dbo.STG_TDS_Account_LLYDS
           (PolicySectionDetailCode
           ,RIPolicySectionDetailCode
           ,Time_TransactionDate
           ,Time_AccountingDate
           ,Time_ReportingDate
           ,Time_EntryDate
           ,Time_AccountedFromDate
           ,Time_AccountedToDate
           ,Time_AccountingPeriod
           ,Time_GeniusTransactionDate
           ,Participant_MinorParticipantCode
           ,JournalTypeCode
           ,TransactionTypeCode
           ,OrigCurrencyCode
           ,GrossRICode
           ,AuditNumber
           ,StatsLedgerSeq
           ,StatsHeaderSeq
           ,StatsPostingSeq
           ,StatsSectionSeq
           ,Participant_ShareOfWhole
           ,AccountMaster
           ,SettlementExchangeDifferenceUSD
           ,WriteOffSettlementCurrency
           ,WriteOffAmountSettlement
           ,WriteOffAmountOrig
           ,WriteOffAmountUSD
           ,ClosedAmountUSD
           ,TotAllocAmtUSD
           ,ClosedAmountOrig
           ,TotAllocAmtOrig
           ,SettlementDueDate
           ,Trans_Origin
           ,PayeeCode
           ,TransDesc
           ,AllocationStatus
           ,TransactionBranchCode
           ,TransactionBrokerCode
           ,TransactionInsurerCode
           ,TransactionAssuredCode
           ,NarrativeGroupCode
           ,TransactionRef1
           ,TransactionRef2
           ,PreAllocationGroup
           ,TransactionLineOfBusinessCode
           ,TransactionASLOB
		   ,SettlementCurrencyCode
		   ,ClosedAmountSettlement
		   ,SettlementExchangeDifferenceSettlement
		   ,BankAccountDesc
           
         )
           
SELECT 
PolicySectionDetailCode					= SD.SectionDetailCode,
RIPolicySectionDetailCode				= '-9999',
Time_TransactionDate					= CONVERT(VARCHAR,PSL.dtActualPaymentDate,101) + ' 00:00:00',
Time_AccountingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),2)  + 'D' + '01',--LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2) + 'D' + '01',
Time_ReportingDate						= RIGHT(CONVERT(VARCHAR,PSL.dtSigningDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtSigningDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtSigningDate,101),4,2),
Time_EntryDate							= RIGHT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4,2),
Time_AccountedFromDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedFromDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedFromDate,101),4,2),
Time_AccountedToDate					= RIGHT(CONVERT(VARCHAR,PSL.AccountedToDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.AccountedToDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.AccountedToDate,101),4,2),
Time_AccountingPeriod					= RIGHT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),2),--LEFT(CONVERT(VARCHAR,PSL.nSigningSystemDate),4) + 'M' + RIGHT(CONVERT(VARCHAR,PSL.nSigningSystemDate),2),
Time_GeniusTransactionDate				= RIGHT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,PSL.dtActualPaymentDate,101),4,2),
Participant_MinorParticipantCode		= '-9999',
JournalTypeCode							= '1', -- premium, 1=csh, 2=jnl, 4=clm
TransactionTypeCode						= COALESCE(transactiontype.TransactionTypeCode,'-9999'),---what are the different category codes. Ask Richard. Is this tied to transactiontype table?
OrigCurrencyCode						= PSL.OriginalCurrencyCode,
GrossRICode								= '1', -- gross 0=RI
AuditNumber								= CONVERT(VARCHAR,nSigningNo),
StatsLedgerSeq							= 'LT' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
StatsHeaderSeq							= 'LT' + CONVERT(VARCHAR,PSL.lPolicySigningKey),
StatsPostingSeq							= '0',
StatsSectionSeq							= CONVERT(VARCHAR,PSL.lTypeOfDeductionKey),
Participant_ShareOfWhole				= 0,
AccountMaster							= 'LR' + CONVERT(VARCHAR,PSL.lBrokerContactKey),
SettlementExchangeDifferenceUSD			= PSL.dExchangeRateDiffAmtUSD,---need to fill this
WriteOffSettlementCurrency				= 0,
WriteOffAmountSettlement				= 0,
WriteOffAmountOrig						= 0,
WriteOffAmountUSD						= 0,
ClosedAmountUSD							= PSL.dAmountNetUSD,
TotAllocAmtUSD							= PSL.dAmountNetUSD,--need to fill this
ClosedAmountOrig						= PSL.dAmountNetOrig,
TotAllocAmtOrig							= PSL.dAmountNetOrig,--need to fill this
SettlementDueDate						= CONVERT(VARCHAR,dtSettlementDueDate,101),
Trans_Origin							= 'Q',--cash journal entry
PayeeCode								= COALESCE(brkr.CompanyCode,'-9999'), ---for now. This has to be the brokercode
TransDesc								= COALESCE(transactiontype.TransactionTypeName,'Uncoded'),
AllocationStatus						= '2', -- fully allocated
TransactionBranchCode					= COALESCE(P.BranchCode,'-9999'),-- get branch code,
TransactionBrokerCode					= '-9999', --for now
TransactionInsurerCode					= COALESCE(P.Company_InsuredCode,'-9999'), -- get carrier
TransactionAssuredCode					= COALESCE(P.Company_AssuredCode,'-9999'),
NarrativeGroupCode						= '-9999',
TransactionRef1							= CONVERT(VARCHAR,PSL.sSectionReference),
TransactionRef2							= CONVERT(VARCHAR,PSL.nSigningNo),
PreAllocationGroup						= '-9999', 
TransactionLineOfBusinessCode			= SD.lobcode, 
TransactionASLOB						= '-9999',--CAST(ISNULL(trx.aslob,'-9999') as VARCHAR(10)),--Ask Tom what this is?
SettlementCurrencyCode					= PSL.SettlementCurrencyCode,
ClosedAmountSettlement					= PSL.dAmountShare,
SettlementExchangeDifferenceSettlement  = PSL.dExchangeRateDiffAmtSettCcy,
BankAccountDesc							= PSL.BankAccountDesc

FROM

SRC_LLOYDS_DB.dbo.PolicySigningCash PSL
INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON SD.lOriginalPolicySectionKey=PSL.lOriginalPolicySectionKey
INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
ON PSL.lPolicyKey=P.lPolicyKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_TransactionType_LLYDS transactiontype
ON PSL.lTypeOfTransactionKey=transactiontype.lTypeOfTransactionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_Broker_LLYDS brkr
ON PSL.lBrokerContactKey=brkr.lContactKey
--LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS OrigCurr
--ON PSL.lOriginalCurrencyKey=OrigCurr.lcurrencykey
LEFT JOIN EDW_Staging.dbo.STG_CBE_Department_LLYDS DEPT
ON DEPT.DEPT_CD=P.DEPT_CD
--LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_BANK_ACCOUNT BA
--ON	BA.lTypeOfTrustFundKey=PSL.lTypeOfTrustFundKey
--AND BA.lSettlementCurrencyKey=PSL.lSettlementCurrencyKey
--WHERE TransactionTypeName NOT LIKE '%RI %'---Do not include ceded Transactions









END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















