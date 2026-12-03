-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Tds_Direct_Underwriting_LLYDS





CREATE PROCEDURE [SSIS].[usp_LLYDS_Tds_Direct_Underwriting_LLYDS]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_Tds_Direct_Underwriting_Drw
* Parameters: None
* Purpose:	Conversion SP for d:\Darwin\16_TDS_DIRECT_UNDERWRITING_DRW.sql
* Modifictations By:
* Created By: rmotiani
* Created On: 08/24/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

SET @vsPrintMessage = 'delete existing rows ...'
TRUNCATE TABLE EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS




SET @vsPrintMessage = 'Inserting new records into TDS_DIRECT_UNDERWRITING_DRW...'
INSERT INTO EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS
           (AD_ID
           ,BATCH_ID
           ,TRANSACTION_ID
           ,TRANSACTION_DATE
           ,TRANSACTION_REF
           ,TRANSACTION_NOTE
           ,SUB_BATCH_ID
           ,ORIGINAL_BROKER
           ,PAYEE
           ,DIRECT_MASTER_POLICY
           ,ACCOUNTING_DAY
           ,PARTICIPANT
           ,GROSS_RI
           ,ACCUMULATION_SEQUENCE
           ,PREMIUM_FLAG
           ,ORIG_ORIGINAL_CURRENCY
           ,REVENUE_CODE
           ,REVENUE_CODE_CD
           ,REVENUE_CODE_NAME
           ,TRANSACTION_TYPE
           ,JOURNAL_TYPE
           ,TRANSACTION_BRANCH
           ,TRANSACTION_AMOUNT
           ,TRANSACTION_AMOUNT_UOM
           ,TRANSACTION_AMOUNT__USD_
           ,TRANSACTION_AMOUNT__USD__UOM
           ,FINANCIALS_EXCHANGE_RATE
           ,FINANCIALS_EXCHANGE_RATE_UOM
           ,CEDED_PREMIUM_PERCENTAGE
           ,CEDED_PREMIUM_PERCENTAGE_UOM
           ,SHARE_OF_WHOLE_PERCENT
           ,SHARE_OF_WHOLE_PERCENT_UOM
           ,CLAIM_SECTION
           ,ACCOUNTING_PERIOD_MONTH
           ,REPORTING_DAY
           ,TRANSACTION_DATE_DAY
           ,ACCOUNTED_FROM_DAY
           ,ACCOUNTED_TO_DAY
           ,ENTRY_DATE_DAY
           ,AUDIT_NBR
           ,TOTAL_EARNINGS_DAYS
           ,EARNINGS_START_DATE
           ,EARNINGS_END_DATE
           ,STATSHEADERSEQ
           ,StatsSecSeq
           ,StatsAmtSeq
           ,StatsLedgerSeq
           ,StatsPostingSeq
           ,CEDED_MASTER_POLICY
           ,TRANSACTION_INSURER
           ,TRANSACTION_BROKER
           ,TRANSACTION_ASSURED
           ,NARRATIVE
           ,ALLOCATION_STATUS
           ,CLOSED_AMT_ORIG
           ,CLOSEDAMTORIG_UOM
           ,CLOSED_AMT_USD
           ,CLOSEDAMTUSD_UOM
           ,SETTLE_EXC_DIFF_USD
           ,SETTLEEXCDIFFUSD_UOM
           ,TOT_ALLOC_AMT_ORIG
           ,TOTALLOCAMTORIG_UOM
           ,TOT_ALLOC_AMT_USD
           ,TOTALLOCAMTUSD_UOM
           ,WRITEOFF_AMT_ORIG
           ,WRITEOFFAMTORIG_UOM
           ,WRITEOFF_AMT_SETT
           ,WRITEOFFAMTSETT_UOM
           ,WRITEOFF_AMT_USD
           ,WRITEOFFAMTUSD_UOM
           ,TRANS_DESC
           ,TRANS_REF1
           ,TRANS_REF2
           ,SETTL_DUE_DT
           ,WOFF_SETTL_CURR
           ,TOT_UNALLOCATED_ORIG
           ,TOT_UNALLOCATED_ORIG_UOM
           ,TOT_UNALLOCATED_USD
           ,TOT_UNALLOCATED_USD_UOM
           ,TRANSACTION_LOB
           ,TRANSACTION_ASLOB
           ,PREALLOCATION_GROUP
           ,ADJ_ACCT_PERIOD_MONTH
           ,TRANSACTIONICPFLAG
           ,TRANSACTIONICP
		   ,FINPRODGROUP
		   ,RESERVEGROUP
		   ,TXN_PROD_DEPT_CD
		   ,TXN_PROD_DEPT_NM
		   ,DARWIN_TRX_ID
		   ,COVERAGE
		   ,SIGN_LN_PCT
		   ,ACTL_SGN_LN_PCT
		   ,ACTL_SGN_ORDER_PCT	
		   ,SECTION_STATUS
		   ,PREMIUM_TYPE

			)

SELECT
AD_ID							= '19781661',---for Now
BATCH_ID						= 'LR' + convert(varchar,getdate()-1,112),
TRANSACTION_ID					= case when len(AuditNumber) > 10 then left(AuditNumber,10) else Auditnumber end,
TRANSACTION_DATE				= Time_TransactionDate,
TRANSACTION_REF					= AuditNumber,
TRANSACTION_NOTE				= NULL,
SUB_BATCH_ID					= 'LR99999',
ORIGINAL_BROKER					= isnull(origbkr.BE_ID, '7085269'),-- uncoded 
PAYEE							= isnull(payee.BE_ID,'7065194'),
DIRECT_MASTER_POLICY			= PolicySectionDetailCode,
ACCOUNTING_DAY					= mt_acct.BE_ID,
PARTICIPANT						= '7061534', -- uncoded
GROSS_RI						= case when GrossRICode = '1' then '486622' else '486618' end, -- GROS
ACCUMULATION_SEQUENCE 			= accseq.BE_ID,
PREMIUM_FLAG					= case when premiumflag = 'Y' then '486793' else '7061474' end,
ORIG_ORIGINAL_CURRENCY			= currency.BE_ID, -- USD
REVENUE_CODE					= rev.BE_ID,
REVENUE_CODE_CD					= RevenueCode,
REVENUE_CODE_NAME				= RevenueCodeName,
TRANSACTION_TYPE				= tt.BE_ID,
JOURNAL_TYPE					= jnl.BE_ID,
TRANSACTION_BRANCH				= b.BE_ID,
TRANSACTION_AMOUNT				= TransactionAmount,
TRANSACTION_AMOUNT_UOM			= '$M_100903',
TRANSACTION_AMOUNT__USD_		= TransactionAmountUSD,
TRANSACTION_AMOUNT__USD__UOM	= '508706',
FINANCIALS_EXCHANGE_RATE		= ExchangeRate,
FINANCIALS_EXCHANGE_RATE_UOM	= '$M_100903',
CEDED_PREMIUM_PERCENTAGE		= 0.000000000000000,
CEDED_PREMIUM_PERCENTAGE_UOM	= '$M_100903',
SHARE_OF_WHOLE_PERCENT			= 0,
SHARE_OF_WHOLE_PERCENT_UOM		= '$M_100903',
CLAIM_SECTION					= '10783162', -- uncoded
ACCOUNTING_PERIOD_MONTH			= mt_acctperiod.month_, -- get month_ column so it returns the day = NOOID
REPORTING_DAY					= mt_rpt.BE_ID,
TRANSACTION_DATE_DAY			= mt_txn.BE_ID,
ACCOUNTED_FROM_DAY				= mt_afrom.BE_ID,
ACCOUNTED_TO_DAY				= mt_ato.BE_ID,
ENTRY_DATE_DAY					= mt_entry.BE_ID,
AUDIT_NBR						= auditnumber,
TOTAL_EARNINGS_DAYS				= totalearningdays,
EARNINGS_START_DATE				= earningsstart,
EARNINGS_END_DATE				= earningsend,
STATSHEADERSEQ					= statsheaderseq,
StatsSecSeq						= statssecseq,
StatsAmtSeq						= statsamtseq,
StatsLedgerSeq					= statsledgerseq,
StatsPostingSeq					= statspostingseq,
CEDED_MASTER_POLICY				= '9033237', -- uncoded
TRANSACTION_INSURER				= ISNULL(tins.BE_ID,'22918111'),
TRANSACTION_BROKER				= tb.BE_ID,
TRANSACTION_ASSURED				= isnull(tass.BE_ID,'22963056'),
NARRATIVE						= '24010831',
ALLOCATION_STATUS				= alloc.BE_ID,
CLOSED_AMT_ORIG					= ClosedAmtOrig,
CLOSEDAMTORIG_UOM				= '$M_100903',
CLOSED_AMT_USD					= ClosedAmtAcct,
CLOSEDAMTUSD_UOM				= '508706',
SETTLE_EXC_DIFF_USD				= SettXDiffUSD,
SETTLEEXCDIFFUSD_UOM			= '508706',
TOT_ALLOC_AMT_ORIG				= TotAllocAmtOrig,
TOTALLOCAMTORIG_UOM				= '$M_100903',
TOT_ALLOC_AMT_USD				= TotAllocAmtUSD,
TOTALLOCAMTUSD_UOM				= '508706',
WRITEOFF_AMT_ORIG				= WriteOffOrig,
WRITEOFFAMTORIG_UOM				= '$M_100903',
WRITEOFF_AMT_SETT				= WriteOffSett,
WRITEOFFAMTSETT_UOM				= '$M_100903',
WRITEOFF_AMT_USD				= WriteOffUSD,
WRITEOFFAMTUSD_UOM				= '508706',
TRANS_DESC						= TransDesc,
TRANS_REF1						= TransactionRef1,
TRANS_REF2						= TransactionRef2,
SETTL_DUE_DT					= SettlementDueDate ,
WOFF_SETTL_CURR					= '7064814', -- Uncoded
TOT_UNALLOCATED_ORIG			= TotUnallocAmtOrig,
TOT_UNALLOCATED_ORIG_UOM		= '$M_100903',
TOT_UNALLOCATED_USD				= TotUnallocAmtUSD,
TOT_UNALLOCATED_USD_UOM			= '508706',
TRANSACTION_LOB					= lob.BE_ID,
TRANSACTION_ASLOB				= aslob.BE_ID,
PREALLOCATION_GROUP				= '27907336', -- -9999
ADJ_ACCT_PERIOD_MONTH			= mt_acctperiod.month_,
TRANSACTIONICPFLAG				= ICP_Flag,
TRANSACTIONICP					= ICP,
FINPRODGROUP					= finprodgroup,
RESERVEGROUP					= reservegroup,
TXN_PROD_DEPT_CD				= TransactionProdDeptCode,
TXN_PROD_DEPT_NM				= TransactionProdDeptName,
DARWIN_TRX_ID					= NULL,
COVERAGE						= NULL,
SIGN_LN_PCT						= CASE isActual WHEN 0 THEN EstimatedSignLinePCT ELSE SignedLinePCT END,
ACTL_SGN_LN_PCT					= ActualSignLinePCT,
ACTL_SGN_ORDER_PCT				= ActualSignOrderPCT,
SECTION_STATUS					= SectionStatus,
PREMIUM_TYPE					= CASE isActual WHEN 1 THEN 'S' ELSE 'E' END 
from SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS trx
left outer join
EDW_PREPROD.dbo.att_payee py on py.payee_cd collate database_default = trx.payeecode and py.end_date = '12/31/9999'
inner join
EDW_PREPROD.dbo.map_time mt_acct on time_accountingdate collate database_default = mt_acct.DAY_CODE 
inner join
EDW_PREPROD.dbo.map_time mt_acctperiod on time_accountingperiod+'D01' collate database_default = mt_acctperiod.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_rpt on time_reportingdate collate database_default = mt_rpt.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_txn on Time_EntryDate collate database_default = mt_txn.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_afrom on time_AccountedFromDate collate database_default = mt_afrom.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_ato on time_AccountedToDate collate database_default = mt_ato.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
inner join
EDW_PREPROD.dbo.ATT_ACC_SEQ accseq on trx.accumulationsequence collate database_default = accseq.acc_seq_cd  and accseq.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_REV_CD rev on trx.revenuecode collate database_default = rev.rev_cd_cd and rev.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_TXN_TYPE tt on trx.transactiontypecode collate database_default = tt.txn_type_cd and tt.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_JRNL jnl on trx.journaltypecode collate database_default = jnl.jrnl_cd and jnl.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_TXN_BRCH b on trx.TransactionBranchCode collate database_default = b.txn_brch_cd and b.end_date = '12/31/9999'
left join ---change this to inner join
EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins on trx.transactioninsurercode collate database_default = tins.transaction_insurer_code and tins.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb on trx.transactionbrokercode collate database_default = tb.transaction_broker_code and tb.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd and alloc.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_LOB lob on trx.LineOfBusinessCode collate database_default = lob.transaction_line_of_busin and lob.end_date = '12/31/9999'
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob on trx.transactionASLOB collate database_default = aslob.transaction_aslob_code and aslob.end_date = '12/31/9999'
inner join
EDW_PREPROD.dbo.ATT_BRKR payee on trx.PayeeCode collate database_default = payee.BRKR_CD and payee.end_date = '12/31/9999'
inner join
EDW_PREPROD.dbo.ATT_ORIG_CURR currency on trx.OrigCurrencyCode collate database_default = currency.ORIG_CURR_CD and currency.end_date = '12/31/9999'
left join
EDW_PREPROD.dbo.ATT_ORIGN_BRKR origbkr on trx.OrigBrkrCode collate database_default = origbkr.ORIGN_BRKR_CD and origbkr.end_date = '12/31/9999'
left outer join 
EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass on trx.transactionassuredcode collate database_default = tass.transaction_assured_code and tass.end_date = '12/31/9999'

WHERE trx.IncludeInPremiumReportingFlag=1---This is to exclude submissions,quote etc
---select transactionASLOB from edw_staging.dbo.STG_TDS_Financials_LLYDS

/******************************************************************************
rmotiani Temp fix 09/02/2011
SI updated the originalpolicysectionkey for policy P00238J10AA
from 1713 to 292. This needs to be corrected in the Financials Lloyds table
*******************************************************************************/
UPDATE EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS
SET DIRECT_MASTER_POLICY='LSD292'
WHERE DIRECT_MASTER_POLICY='LSD1713'

SET @vsPrintMessage = 'Inserting new records into TDS_DIRECT_UNDERWRITING_LLYDS...Done.'


if (select count(0) from EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS) < 1 
exec sp_SQLNotify 'edw@awac.com', 'rohit.motiani@awac.com','No records in Lloyds Underwriting TDS', 'Please investigate'






END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END





























