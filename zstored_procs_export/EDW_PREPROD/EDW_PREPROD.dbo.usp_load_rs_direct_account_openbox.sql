-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_openbox


CREATE PROC dbo.usp_load_rs_direct_account_openbox
AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  
    SET @vs_process_name = 'dbo.usp_load_rs_direct_account_openbox';   
  
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  
	
    BEGIN TRY  

        BEGIN TRANSACTION;  
  
        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';


        IF EXISTS ( SELECT  1
                    FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN
                    WHERE   DIRECT_MSTR_PLCY_OID LIKE 'L%' )
            BEGIN

                DELETE  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN
                WHERE   DIRECT_MSTR_PLCY_OID LIKE 'LSD%';

            END;

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN
                ( CEDED_MSTR_PLCY_OID ,
                  DIRECT_MSTR_PLCY_OID ,
                  ACCT_MSTR_OID ,
                  ACCOUNTED_FROM_DAY__OID ,
                  ACCOUNTED_TO_DAY__OID ,
                  ACCOUNTING_DAY__OID ,
                  ACCOUNTING_PERIOD_MONTH__ ,
                  ALLOC_STATUS_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  JRNL_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PART_OID ,
                  REPORTING_DAY__OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  PAYEE_OID ,
                  TXN_ORIGIN_OID ,
                  TXN_TYPE_OID ,
                  TRANSACTION_ASSURED_OID ,
                  TXN_BRCH_OID ,
                  TRANSACTION_BROKER_OID ,
                  TRANSACTION_INSURER_OID ,
                  NARRATIVE_OID ,
                  TRANSACTION_LOB_OID ,
                  TRANSACTION_ASLOB_OID ,
                  PREALLOCATION_GROUP_OID ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  TRANS_REF1 ,
                  TRANS_REF2 ,
                  AuditNumber ,
                  StatsLedgerSeq ,
                  StatsHeaderSeq ,
                  StatsPostingSeq ,
                  SettlementDue_DT ,
                  TransDesc ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_ORIG ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT ,
                  CLSD_AMT_SETT ,
                  SETTLE_EXC_DIFF_SETT ,
                  BANK_ACCT_DESC ,
                  accounting_period_date ,
                  source_key
                )
-- values below
                SELECT  CEDED_MSTR_PLCY_OID = '9033237' ,
                        DIRECT_MSTR_PLCY_OID = trx.PolicySectionDetailCode ,
                        ACCT_MSTR_OID = acctmstr.BE_ID ,--new
                        ACCOUNTED_FROM_DAY__OID = mt_afrom.BE_ID ,
                        ACCOUNTED_TO_DAY__OID = mt_txn.BE_ID ,
                        ACCOUNTING_DAY__OID = mt_acct.BE_ID ,
                        ACCOUNTING_PERIOD_MONTH__ = mt_acctperiod.MONTH_ ,
                        ALLOC_STATUS_OID = alloc.BE_ID ,
                        ENTRY_DATE_DAY__OID = mt_entry.BE_ID ,
                        GROSS_RI_OID = CASE WHEN GrossRICode = '1'
                                            THEN '486622'
                                            ELSE '486618'
                                       END , -- GROS
                        JRNL_OID = jnl.BE_ID ,
                        ORIG_ORIG_CURR_OID = currency.BE_ID , -- USD,
                        PART_OID = '7061534' , -- uncoded,
                        REPORTING_DAY__OID = mt_rpt.BE_ID ,
                        TRANSACTION_DATE_DAY__OID = mt_txn.BE_ID ,
                        SETTLEMENT_ORIG_CURR_OID = settlcurrency.BE_ID ,---new
                        PAYEE_OID = ISNULL(payee.BE_ID, '7065194') ,
                        TXN_ORIGIN_OID = txnorigin.BE_ID ,--new
                        TXN_TYPE_OID = tt.BE_ID ,
                        TRANSACTION_ASSURED_OID = ISNULL(tass.BE_ID,
                                                         '22963056') ,
                        TXN_BRCH_OID = b.BE_ID ,
                        TRANSACTION_BROKER_OID = tb.BE_ID ,
                        TRANSACTION_INSURER_OID = ISNULL(tins.BE_ID,
                                                         '22918111') ,
                        NARRATIVE_OID = '24010831' ,
                        TRANSACTION_LOB_OID = lob.BE_ID ,
                        TRANSACTION_ASLOB_OID = aslob.BE_ID ,
                        PREALLOCATION_GROUP_OID = '27907336' , -- -9999,
                        TRANSACTION_DATE = Time_TransactionDate ,
                        TRANSACTION_REFERENCE = AuditNumber ,
                        TRANS_REF1 = TransactionRef1 ,
                        TRANS_REF2 = TransactionRef2 ,
                        AuditNumber = AuditNumber ,
                        StatsLedgerSeq = StatsLedgerSeq ,
                        STATSHEADERSEQ = StatsHeaderSeq ,
                        StatsPostingSeq = StatsPostingSeq ,
                        SettlementDue_DT = SettlementDueDate ,
                        TransDesc = TransDesc ,
                        WRITE_OFF_AMT_USD = WriteOffAmountUSD ,
                        CLSD_AMT_ORIG = ClosedAmountOrig ,
                        CLSD_AMT_USD = ClosedAmountUSD ,
                        SETTLE_EXC_DIFF_USD = SettlementExchangeDifferenceUSD ,
                        TOT_ALLOC_AMT_ORIG = TotAllocAmtOrig ,
                        TOT_ALLOC_AMT_USD = TotAllocAmtUSD ,
                        TOT_UNALLOCATED_ORIG = 0 ,
                        TOT_UNALLOCATED_USD = 0 ,
                        WRITE_OFF_AMT_ORIG = 0 ,
                        WRITEOFFAMTSETT = WriteOffAmountSettlement ,
                        CLSD_AMT_SETT = ClosedAmountSettlement ,
                        SETTLE_EXC_DIFF_SETT = ISNULL(SettlementExchangeDifferenceSettlement,
                                                      0) ,
                        BANK_ACCT_DESC = BankAccountDesc ,
                        mt_acct.K1PERIOD_OF_TIME ,
                        1 -- source key openbox
                FROM    EDW_Staging.dbo.STG_TDS_Account_LLYDS trx
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_acct ON Time_AccountingDate COLLATE DATABASE_DEFAULT = mt_acct.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR acctmstr ON trx.AccountMaster COLLATE DATABASE_DEFAULT = acctmstr.ACCT_MSTR_CD
                                                              AND acctmstr.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_acctperiod ON Time_AccountingPeriod
                                                              + 'D01' COLLATE DATABASE_DEFAULT = mt_acctperiod.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_rpt ON Time_ReportingDate COLLATE DATABASE_DEFAULT = mt_rpt.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_txn ON Time_GeniusTransactionDate COLLATE DATABASE_DEFAULT = mt_txn.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_afrom ON Time_AccountedFromDate COLLATE DATABASE_DEFAULT = mt_afrom.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_ato ON Time_AccountedToDate COLLATE DATABASE_DEFAULT = mt_ato.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_entry ON Time_EntryDate COLLATE DATABASE_DEFAULT = mt_entry.DAY_CODE
                        INNER JOIN EDW_PREPROD.dbo.ATT_TXN_TYPE tt ON trx.TransactionTypeCode COLLATE DATABASE_DEFAULT = tt.TXN_TYPE_CD
                                                              AND tt.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_JRNL jnl ON trx.JournalTypeCode COLLATE DATABASE_DEFAULT = jnl.JRNL_CD
                                                              AND jnl.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH b ON trx.TransactionBranchCode COLLATE DATABASE_DEFAULT = b.TXN_BRCH_CD
                                                              AND b.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON trx.TransactionInsurerCode COLLATE DATABASE_DEFAULT = tins.TRANSACTION_INSURER_CODE
                                                              AND tins.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb ON trx.TransactionBrokerCode COLLATE DATABASE_DEFAULT = tb.TRANSACTION_BROKER_CODE
                                                              AND tb.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON trx.AllocationStatus COLLATE DATABASE_DEFAULT = alloc.ALLOC_CD
                                                              AND alloc.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB lob ON trx.TransactionLineOfBusinessCode COLLATE DATABASE_DEFAULT = lob.TRANSACTION_LINE_OF_BUSIN
                                                              AND lob.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob ON trx.TransactionASLOB COLLATE DATABASE_DEFAULT = aslob.TRANSACTION_ASLOB_CODE
                                                              AND aslob.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_BRKR payee ON trx.PayeeCode COLLATE DATABASE_DEFAULT = payee.BRKR_CD
                                                              AND payee.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_ORIG_CURR currency ON trx.OrigCurrencyCode COLLATE DATABASE_DEFAULT = currency.ORIG_CURR_CD
                                                              AND currency.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_ORIG_CURR settlcurrency ON trx.SettlementCurrencyCode COLLATE DATABASE_DEFAULT = settlcurrency.ORIG_CURR_CD
                                                              AND settlcurrency.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.ATT_TXN_ORIGIN txnorigin ON trx.Trans_Origin COLLATE DATABASE_DEFAULT = txnorigin.TXN_ORIGIN_CD
                                                              AND txnorigin.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass ON trx.TransactionAssuredCode COLLATE DATABASE_DEFAULT = tass.TRANSACTION_ASSURED_CODE
                                                              AND tass.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PAYEE py ON py.PAYEE_CD COLLATE DATABASE_DEFAULT = trx.PayeeCode
                                                              AND py.END_DATE = '12/31/9999'
                WHERE   mt_acct.K1PERIOD_OF_TIME >= @vdt_partition_date
        OPTION  ( MAXDOP 4 );





 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  

		
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
	    
        SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);
	    
        SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id;    

        COMMIT TRANSACTION;  
		
        
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id;  
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;  


