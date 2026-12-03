-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RS_Direct_Account




CREATE PROCEDURE [SSIS].[usp_LLYDS_RS_Direct_Account]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RS_Direct_Account
* Parameters: None 
* Purpose: Create new columns in RS_Direct_Account for Lloyds and populate the table with Lloyds data
* Created By: rmotiani
* Created On: 09/24/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',
@vsSQL AS NVARCHAR(MAX)

BEGIN TRY


SET @vsPrintMessage =  'Create Columns'

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT') and name='CLSD_AMT_SETT')
ALTER TABLE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT ADD CLSD_AMT_SETT DECIMAL(20,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT') and name='SETTLE_EXC_DIFF_SETT')
ALTER TABLE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT ADD SETTLE_EXC_DIFF_SETT DECIMAL(20,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT') and name='BANK_ACCT_DESC')
ALTER TABLE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT ADD BANK_ACCT_DESC VARCHAR(100)










SET @vsPrintMessage =  'Delete Lloyds records'

IF EXISTS (SELECT 1 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%')
BEGIN

DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'

END


SET @vsPrintMessage = 'Inserting tds data into RS...'


SET @vsSQL=

'


INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
           (CEDED_MSTR_PLCY_OID
           ,DIRECT_MSTR_PLCY_OID
           ,ACCT_MSTR_OID
           ,ACCOUNTED_FROM_DAY__OID
           ,ACCOUNTED_TO_DAY__OID
           ,ACCOUNTING_DAY__OID
           ,ACCOUNTING_PERIOD_MONTH__
           ,ALLOC_STATUS_OID
           ,ENTRY_DATE_DAY__OID
           ,GROSS_RI_OID
           ,JRNL_OID
           ,ORIG_ORIG_CURR_OID
           ,PART_OID
           ,REPORTING_DAY__OID
           ,TRANSACTION_DATE_DAY__OID
           ,SETTLEMENT_ORIG_CURR_OID
           ,PAYEE_OID
           ,TXN_ORIGIN_OID
           ,TXN_TYPE_OID
           ,TRANSACTION_ASSURED_OID
           ,TXN_BRCH_OID
           ,TRANSACTION_BROKER_OID
           ,TRANSACTION_INSURER_OID
           ,NARRATIVE_OID
           ,TRANSACTION_LOB_OID
           ,TRANSACTION_ASLOB_OID
           ,PREALLOCATION_GROUP_OID
           ,TRANSACTION_DATE
           ,TRANSACTION_REFERENCE
           ,TRANS_REF1
           ,TRANS_REF2
           ,AuditNumber
           ,StatsLedgerSeq
           ,StatsHeaderSeq
           ,StatsPostingSeq
           ,SettlementDue_DT
           ,TransDesc
           ,WRITE_OFF_AMT_USD
           ,CLSD_AMT_ORIG
           ,CLSD_AMT_USD
           ,SETTLE_EXC_DIFF_USD
           ,TOT_ALLOC_AMT_ORIG
           ,TOT_ALLOC_AMT_USD
           ,TOT_UNALLOCATED_ORIG
           ,TOT_UNALLOCATED_USD
           ,WRITE_OFF_AMT_ORIG
           ,WRITEOFFAMTSETT
           ,CLSD_AMT_SETT
           ,SETTLE_EXC_DIFF_SETT
           ,BANK_ACCT_DESC)
-- values below
     
SELECT 
CEDED_MSTR_PLCY_OID								= ''9033237'',
DIRECT_MSTR_PLCY_OID							= TRX.PolicySectionDetailCode,
ACCT_MSTR_OID									= acctmstr.BE_ID,--new
ACCOUNTED_FROM_DAY__OID							= mt_afrom.BE_ID,
ACCOUNTED_TO_DAY__OID							= mt_txn.BE_ID,
ACCOUNTING_DAY__OID								= mt_acct.BE_ID,
ACCOUNTING_PERIOD_MONTH__						= mt_acctperiod.month_,
ALLOC_STATUS_OID								= alloc.BE_ID,
ENTRY_DATE_DAY__OID								= mt_entry.BE_ID,
GROSS_RI_OID									= case when GrossRICode = ''1'' then ''486622'' else ''486618'' end, -- GROS
JRNL_OID										= jnl.BE_ID,
ORIG_ORIG_CURR_OID								= currency.BE_ID, -- USD,
PART_OID										= ''7061534'', -- uncoded,
REPORTING_DAY__OID								= mt_rpt.BE_ID,
TRANSACTION_DATE_DAY__OID						= mt_txn.BE_ID,
SETTLEMENT_ORIG_CURR_OID						= settlcurrency.BE_ID,---new
PAYEE_OID										= isnull(payee.BE_ID,''7065194''),
TXN_ORIGIN_OID									= txnorigin.be_id,--new
TXN_TYPE_OID									= tt.BE_ID,
TRANSACTION_ASSURED_OID							= isnull(tass.BE_ID,''22963056''),
TXN_BRCH_OID									= b.BE_ID,
TRANSACTION_BROKER_OID							= tb.BE_ID,
TRANSACTION_INSURER_OID							= ISNULL(tins.BE_ID,''22918111''),
NARRATIVE_OID									= ''24010831'',
TRANSACTION_LOB_OID								= lob.BE_ID,
TRANSACTION_ASLOB_OID							= aslob.BE_ID,
PREALLOCATION_GROUP_OID							= ''27907336'', -- -9999,
TRANSACTION_DATE								= Time_TransactionDate,
TRANSACTION_REFERENCE							= AuditNumber,
TRANS_REF1										= TransactionRef1,
TRANS_REF2										= TransactionRef2,
AuditNumber										= AuditNumber,
StatsLedgerSeq									= StatsLedgerSeq,
STATSHEADERSEQ									= STATSHEADERSEQ,
StatsPostingSeq									= StatsPostingSeq,
SettlementDue_DT								= SettlementDueDate,
TransDesc										= TransDesc,
WRITE_OFF_AMT_USD								= WriteOffAmountUSD,
CLSD_AMT_ORIG									= ClosedAmountOrig,
CLSD_AMT_USD									= ClosedAmountUSD,
SETTLE_EXC_DIFF_USD								= SettlementExchangeDifferenceUSD,
TOT_ALLOC_AMT_ORIG								= TotAllocAmtOrig,
TOT_ALLOC_AMT_USD								= TotAllocAmtUSD,
TOT_UNALLOCATED_ORIG							= 0,
TOT_UNALLOCATED_USD								= 0,
WRITE_OFF_AMT_ORIG								= 0,
WRITEOFFAMTSETT									= WriteOffAmountSettlement,
CLSD_AMT_SETT									= ClosedAmountSettlement,
SETTLE_EXC_DIFF_SETT							= ISNULL(SettlementExchangeDifferenceSettlement,0),
BANK_ACCT_DESC									= BankAccountDesc
--select trx.*
from EDW_Staging.dbo.STG_TDS_Account_LLYDS trx
inner join
EDW_PREPROD.dbo.map_time mt_acct on time_accountingdate collate database_default = mt_acct.DAY_CODE 
inner join 
EDW_PREPROD.dbo.ATT_ACCT_MSTR acctmstr on trx.AccountMaster collate database_default = acctmstr.ACCT_MSTR_CD and acctmstr.END_DATE=''12/31/9999''
inner join
EDW_PREPROD.dbo.map_time mt_acctperiod on time_accountingperiod+''D01'' collate database_default = mt_acctperiod.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_rpt on time_reportingdate collate database_default = mt_rpt.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_txn on time_GeniusTransactionDate collate database_default = mt_txn.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_afrom on time_AccountedFromDate collate database_default = mt_afrom.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_ato on time_AccountedToDate collate database_default = mt_ato.DAY_CODE
inner join
EDW_PREPROD.dbo.map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
inner join 
EDW_PREPROD.dbo.ATT_TXN_TYPE tt on trx.transactiontypecode collate database_default = tt.txn_type_cd and tt.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_JRNL jnl on trx.journaltypecode collate database_default = jnl.jrnl_cd and jnl.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_TXN_BRCH b on trx.TransactionBranchCode collate database_default = b.txn_brch_cd and b.end_date = ''12/31/9999''
inner join ---change this to inner join
EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins on trx.transactioninsurercode collate database_default = tins.transaction_insurer_code and tins.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb on trx.transactionbrokercode collate database_default = tb.transaction_broker_code and tb.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd and alloc.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_LOB lob on trx.TransactionLineOfBusinessCode collate database_default = lob.transaction_line_of_busin and lob.end_date = ''12/31/9999''
inner join 
EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob on trx.transactionASLOB collate database_default = aslob.transaction_aslob_code and aslob.end_date = ''12/31/9999''
inner join
EDW_PREPROD.dbo.ATT_BRKR payee on trx.PayeeCode collate database_default = payee.BRKR_CD and payee.end_date = ''12/31/9999''
inner join
EDW_PREPROD.dbo.ATT_ORIG_CURR currency on trx.OrigCurrencyCode collate database_default = currency.ORIG_CURR_CD and currency.end_date = ''12/31/9999''
inner join
EDW_PREPROD.dbo.ATT_ORIG_CURR settlcurrency on trx.SettlementCurrencyCode collate database_default = settlcurrency.ORIG_CURR_CD and settlcurrency.end_date = ''12/31/9999''
inner join
EDW_PREPROD.dbo.ATT_TXN_ORIGIN txnorigin on trx.Trans_Origin collate database_default = txnorigin.TXN_ORIGIN_CD and txnorigin.end_date = ''12/31/9999''
left outer join 
EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass on trx.transactionassuredcode collate database_default = tass.transaction_assured_code and tass.end_date = ''12/31/9999''
left outer join
EDW_PREPROD.dbo.att_payee py on py.payee_cd collate database_default = trx.payeecode and py.end_date = ''12/31/9999''

'

EXEC (@vsSQL)

END TRY

-- select count(0) from EDW_PREPROD.dbo.ATT_COV_EDWEND TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage---commented for now to avoid error due to string truncation
END CATCH





SET NOCOUNT OFF

END



































