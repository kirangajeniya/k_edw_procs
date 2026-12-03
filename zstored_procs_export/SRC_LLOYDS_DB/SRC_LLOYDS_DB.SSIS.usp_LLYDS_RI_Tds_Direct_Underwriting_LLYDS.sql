-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Tds_Direct_Underwriting_LLYDS


CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Tds_Direct_Underwriting_LLYDS]
AS 
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RI_Tds_Direct_Underwriting_LLYDS
* Parameters: None
* Purpose: Populate RI TDS table for Lloyds
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/

        SET NOCOUNT ON

        BEGIN TRY

            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'TDS_DIRECT_UNDERWRITING_LLYDS_RI' ) 
                DROP TABLE EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS_RI;
                WITH    CTE_TDS_RI
                          AS ( SELECT   AD_ID = '19781661' ,
                                        BATCH_ID = 'LRI'
                                        + CONVERT(VARCHAR, GETDATE() - 1, 112) ,
                                        TRANSACTION_ID = AuditNumber , --case when len(AuditNumber) > 10 then left(AuditNumber,'10') else Auditnumber end,
                                        TRANSACTION_DATE = Time_TransactionDate ,
                                        TRANSACTION_REF = AuditNumber ,
                                        TRANSACTION_NOTE = NULL ,
                                        SUB_BATCH_ID = 'LRRI99999' ,
                                        ORIGINAL_BROKER = ISNULL(origbkr.BE_ID,
                                                              '7085269') ,-- uncoded 
                                        PAYEE = ISNULL(py.BE_ID, '7065194') ,
                                        DIRECT_MASTER_POLICY = PolicySectionDetailCode ,
                                        ACCOUNTING_DAY = mt_acct.BE_ID ,
                                        PARTICIPANT = Participant_MinorParticipantCode ,
                                        GROSS_RI = '486618' , -- RI
                                        ACCUMULATION_SEQUENCE = accseq.BE_ID ,
                                        PREMIUM_FLAG = CASE WHEN premiumflag = 'Y'
                                                            THEN '486793'
                                                            ELSE '7061474'
                                                       END ,
                                        ORIG_ORIGINAL_CURRENCY = currency.BE_ID ,
                                        REVENUE_CODE = rev.BE_ID ,
                                        REVENUE_CODE_CD = RevenueCode ,
                                        REVENUE_CODE_NAME = RevenueCodeName ,
                                        TRANSACTION_TYPE = tt.BE_ID ,
                                        JOURNAL_TYPE = jnl.BE_ID ,
                                        TRANSACTION_BRANCH = b.BE_ID ,
                                        TRANSACTION_AMOUNT = CAST(TransactionAmount AS MONEY) ,
                                        TRANSACTION_AMOUNT_UOM = '$M_100903' ,
                                        TRANSACTION_AMOUNT__USD_ = CAST(TransactionAmountUSD AS MONEY) ,
                                        TRANSACTION_AMOUNT__USD__UOM = '508706' ,
                                        FINANCIALS_EXCHANGE_RATE = ExchangeRate ,
                                        FINANCIALS_EXCHANGE_RATE_UOM = '$M_100903' ,
                                        CEDED_PREMIUM_PERCENTAGE = CAST(CededPremiumPercentage AS DECIMAL(38,
                                                              15)) ,
                                        CEDED_PREMIUM_PERCENTAGE_UOM = '$M_100903' ,
                                        SHARE_OF_WHOLE_PERCENT = CAST(Participant_ShareOfWhole AS DECIMAL(38,
                                                              15)) ,
                                        SHARE_OF_WHOLE_PERCENT_UOM = '$M_100903' ,
                                        CLAIM_SECTION = '10783162' , -- uncoded
                                        ACCOUNTING_PERIOD_MONTH = mt_acctperiod.month_ , -- get month_ column so it returns the day = NOOID
                                        REPORTING_DAY = mt_rpt.BE_ID ,
                                        TRANSACTION_DATE_DAY = mt_txn.BE_ID ,
                                        ACCOUNTED_FROM_DAY = mt_afrom.BE_ID ,
                                        ACCOUNTED_TO_DAY = mt_ato.BE_ID ,
                                        ENTRY_DATE_DAY = mt_entry.BE_ID ,
                                        AUDIT_NBR = auditnumber ,
                                        TOTAL_EARNINGS_DAYS = totalearningdays ,
                                        EARNINGS_START_DATE = earningsstart ,
                                        EARNINGS_END_DATE = earningsend ,
                                        STATSHEADERSEQ = statsheaderseq ,
                                        StatsSecSeq = statssecseq ,
                                        StatsAmtSeq = statsamtseq ,
                                        StatsLedgerSeq = statsledgerseq ,
                                        StatsPostingSeq = statspostingseq ,
                                        CEDED_MASTER_POLICY = RIPolicySectionDetailCode , -- uncoded
                                        TRANSACTION_INSURER = tins.BE_ID ,
                                        TRANSACTION_BROKER = tb.BE_ID ,
                                        TRANSACTION_ASSURED = ISNULL(tass.BE_ID,
                                                              '22963056') ,
                                        NARRATIVE = '24010831' ,
                                        ALLOCATION_STATUS = alloc.BE_ID ,
                                        CLOSED_AMT_ORIG = ClosedAmtOrig ,
                                        CLOSEDAMTORIG_UOM = '$M_100903' ,
                                        CLOSED_AMT_USD = ClosedAmtAcct ,
                                        CLOSEDAMTUSD_UOM = '508706' ,
                                        SETTLE_EXC_DIFF_USD = SettXDiffUSD ,
                                        SETTLEEXCDIFFUSD_UOM = '508706' ,
                                        TOT_ALLOC_AMT_ORIG = TotAllocAmtOrig ,
                                        TOTALLOCAMTORIG_UOM = '$M_100903' ,
                                        TOT_ALLOC_AMT_USD = TotAllocAmtUSD ,
                                        TOTALLOCAMTUSD_UOM = '508706' ,
                                        WRITEOFF_AMT_ORIG = WriteOffOrig ,
                                        WRITEOFFAMTORIG_UOM = '$M_100903' ,
                                        WRITEOFF_AMT_SETT = WriteOffSett ,
                                        WRITEOFFAMTSETT_UOM = '$M_100903' ,
                                        WRITEOFF_AMT_USD = WriteOffUSD ,
                                        WRITEOFFAMTUSD_UOM = '508706' ,
                                        TRANS_DESC = TransDesc ,
                                        TRANS_REF1 = TransactionRef1 ,
                                        TRANS_REF2 = TransactionRef2 ,
                                        SETTL_DUE_DT = SettlementDueDate ,
                                        WOFF_SETTL_CURR = '7064814' , -- Uncoded
                                        TOT_UNALLOCATED_ORIG = TotUnallocAmtOrig ,
                                        TOT_UNALLOCATED_ORIG_UOM = '$M_100903' ,
                                        TOT_UNALLOCATED_USD = TotUnallocAmtUSD ,
                                        TOT_UNALLOCATED_USD_UOM = '508706' ,
                                        TRANSACTION_LOB = lob.BE_ID ,
                                        TRANSACTION_ASLOB = aslob.BE_ID ,
                                        PREALLOCATION_GROUP = '27907336' , -- -9999
                                        ADJ_ACCT_PERIOD_MONTH = mt_acctperiod.month_ ,
                                        TRANSACTIONICPFLAG = ICP_Flag ,
                                        TRANSACTIONICP = ICP ,
                                        FINPRODGROUP = trx.finprodgroup ,
                                        ReserveGroup = trx.reservegroup ,
                                        TXN_PROD_DEPT_CD = TransactionProdDeptCode ,
                                        TXN_PROD_DEPT_NM = TransactionProdDeptName ,
                                        DARWIN_TRX_ID = NULL ,
                                        COVERAGE = NULL ,
                                        SIGN_LN_PCT = SignedLinePCT ,
                                        ACTL_SGN_LN_PCT = ActualSignLinePCT ,
                                        ACTL_SGN_ORDER_PCT = ActualSignOrderPCT ,
                                        SECTION_STATUS = SectionStatus ,
                                        PREMIUM_TYPE = CASE isActual
                                                         WHEN 1 THEN 'S'
                                                         ELSE 'E'
                                                       END ,
                                        IS_FAC = isFAC
                               FROM     SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS_RI trx
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_acct ON time_accountingdate COLLATE database_default = mt_acct.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_acctperiod ON time_accountingperiod
                                                              + 'D01' COLLATE database_default = mt_acctperiod.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_rpt ON time_reportingdate COLLATE database_default = mt_rpt.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_txn ON Time_EntryDate COLLATE database_default = mt_txn.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_afrom ON time_AccountedFromDate COLLATE database_default = mt_afrom.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_ato ON time_AccountedToDate COLLATE database_default = mt_ato.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.map_time mt_entry ON time_EntryDate COLLATE database_default = mt_entry.DAY_CODE
                                        INNER JOIN EDW_PREPROD.dbo.ATT_ACC_SEQ accseq ON trx.accumulationsequence COLLATE database_default = accseq.acc_seq_cd
                                                              AND accseq.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_REV_CD rev ON trx.revenuecode COLLATE database_default = rev.rev_cd_cd
                                                              AND rev.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TXN_TYPE tt ON trx.transactiontypecode COLLATE database_default = tt.txn_type_cd
                                                              AND tt.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_JRNL jnl ON trx.journaltypecode COLLATE database_default = jnl.jrnl_cd
                                                              AND jnl.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH b ON trx.TransactionBranchCode COLLATE database_default = b.txn_brch_cd
                                                              AND b.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON trx.transactioninsurercode COLLATE database_default = tins.transaction_insurer_code
                                                              AND tins.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb ON trx.transactionbrokercode COLLATE database_default = tb.transaction_broker_code
                                                              AND tb.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_ORIG_CURR currency ON trx.OrigCurrencyCode COLLATE database_default = currency.ORIG_CURR_CD
                                                              AND currency.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON trx.allocationstatus COLLATE database_default = alloc.alloc_cd
                                                              AND alloc.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB lob ON trx.LineOfBusinessCode COLLATE database_default = lob.transaction_line_of_busin
                                                              AND lob.end_date = '12/31/9999'
                                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON trx.transactionASLOB COLLATE database_default = aslob.transaction_aslob_code
                                                              AND aslob.end_date = '12/31/9999'
                                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass ON trx.transactionassuredcode COLLATE database_default = tass.transaction_assured_code
                                                              AND tass.end_date = '12/31/9999'
                                        LEFT OUTER JOIN EDW_PREPROD.dbo.att_payee py ON py.payee_cd COLLATE database_default = trx.payeecode
                                                              AND py.end_date = '12/31/9999'
                                        LEFT JOIN EDW_PREPROD.dbo.ATT_ORIGN_BRKR origbkr ON trx.OrigBrkrCode COLLATE database_default = origbkr.ORIGN_BRKR_CD
                                                              AND origbkr.end_date = '12/31/9999'
                               WHERE    trx.IncludeInPremiumReportingFlag = 1---This is to exclude submissions,quote etc
                             )
                SELECT  *
                INTO    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS_RI
                FROM    CTE_TDS_RI

        END TRY

        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message ''
        END CATCH

        SET NOCOUNT OFF

    END

