-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_direct_account_genius


CREATE PROC [legacy].[usp_load_RS_direct_account_genius]
----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 04 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_Direct_Account
-- TAP 03/04/2013 - Change to truncate table and insert into for RS_Direct_Account


----------------------------------------------------------------------------'  
AS 
    SET NOCOUNT ON  
    SET XACT_ABORT ON  
  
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
        @vn_error_state INT   
  
    SET @vn_error = 0  
    SET @vs_process_name = 'legacy.usp_load_RS_Direct_Account_genius'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

	ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_Direct_Account DISABLE
	
    BEGIN TRY  

        BEGIN TRANSACTION  
  
        TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_Direct_Account

		INSERT INTO EDW_PREPROD.WHSUSR.RS_Direct_Account
				   (
					CEDED_MSTR_PLCY_OID, DIRECT_MSTR_PLCY_OID, ACCT_MSTR_OID, ACCOUNTED_FROM_DAY__OID
					, ACCOUNTED_TO_DAY__OID, ACCOUNTING_DAY__OID, ACCOUNTING_PERIOD_MONTH__, ALLOC_STATUS_OID
					, ENTRY_DATE_DAY__OID, GROSS_RI_OID, JRNL_OID, ORIG_ORIG_CURR_OID, PART_OID
					, REPORTING_DAY__OID, TRANSACTION_DATE_DAY__OID, SETTLEMENT_ORIG_CURR_OID, PAYEE_OID
					, TXN_ORIGIN_OID, TXN_TYPE_OID, TRANSACTION_ASSURED_OID, TXN_BRCH_OID
					, TRANSACTION_BROKER_OID, TRANSACTION_INSURER_OID, NARRATIVE_OID, TRANSACTION_LOB_OID
					, TRANSACTION_ASLOB_OID, PREALLOCATION_GROUP_OID, TRANSACTION_DATE, TRANSACTION_REFERENCE
					, TRANS_REF1, TRANS_REF2, AuditNumber, StatsLedgerSeq, StatsHeaderSeq, StatsPostingSeq
					, SettlementDue_DT, TransDesc, WRITE_OFF_AMT_USD, CLSD_AMT_ORIG, CLSD_AMT_USD
					, SETTLE_EXC_DIFF_USD, TOT_ALLOC_AMT_ORIG, TOT_ALLOC_AMT_USD, TOT_UNALLOCATED_ORIG
					, TOT_UNALLOCATED_USD, WRITE_OFF_AMT_ORIG, WRITEOFFAMTSETT
			)
		
		Select			K0.CEDED_MSTR_PLCY_OID As CEDED_MSTR_PLCY_OID,			K0.DIRECT_MSTR_PLCY_OID As DIRECT_MSTR_PLCY_OID,			K0.ACCT_MSTR_OID As ACCT_MSTR_OID,			K0.ACCOUNTED_FROM_DAY__OID As ACCOUNTED_FROM_DAY__OID,			K0.ACCOUNTED_TO_DAY__OID As ACCOUNTED_TO_DAY__OID,			K0.ACCOUNTING_DAY__OID As ACCOUNTING_DAY__OID,			K0.ACCOUNTING_PERIOD_MONTH__ As ACCOUNTING_PERIOD_MONTH__,			K0.ALLOC_STATUS_OID As ALLOC_STATUS_OID,			K0.ENTRY_DATE_DAY__OID As ENTRY_DATE_DAY__OID,			K0.GROSS_RI_OID As GROSS_RI_OID,			K0.JRNL_OID As JRNL_OID,			K0.ORIG_ORIG_CURR_OID As ORIG_ORIG_CURR_OID,			K0.PART_OID As PART_OID,			K0.REPORTING_DAY__OID As REPORTING_DAY__OID,			K0.TRANSACTION_DATE_DAY__OID As TRANSACTION_DATE_DAY__OID,			K0.SETTLEMENT_ORIG_CURR_OID As SETTLEMENT_ORIG_CURR_OID,			K0.PAYEE_OID As PAYEE_OID,			K0.TXN_ORIGIN_OID As TXN_ORIGIN_OID,			K0.TXN_TYPE_OID As TXN_TYPE_OID,			K0.TRANSACTION_ASSURED_OID As TRANSACTION_ASSURED_OID,			K0.TXN_BRCH_OID As TXN_BRCH_OID,			K0.TRANSACTION_BROKER_OID As TRANSACTION_BROKER_OID,			K0.TRANSACTION_INSURER_OID As TRANSACTION_INSURER_OID,			K0.NARRATIVE_OID As NARRATIVE_OID,			K0.TRANSACTION_LOB_OID As TRANSACTION_LOB_OID,			K0.TRANSACTION_ASLOB_OID As TRANSACTION_ASLOB_OID,			K0.PREALLOCATION_GROUP_OID As PREALLOCATION_GROUP_OID,			K0.TRANSACTION_DATE As TRANSACTION_DATE,			K0.TRANSACTION_REFERENCE As TRANSACTION_REFERENCE,			K0.TRANS_REF1 As TRANS_REF1,			K0.TRANS_REF2 As TRANS_REF2,			K0.AuditNumber As AuditNumber,			K0.StatsLedgerSeq As StatsLedgerSeq,			K0.StatsHeaderSeq As StatsHeaderSeq,			K0.StatsPostingSeq As StatsPostingSeq,			K0.SettlementDue_DT As SettlementDue_DT,			K0.TransDesc As TransDesc,			Sum( K0.WRITE_OFF_AMT_USD ) As WRITE_OFF_AMT_USD,			Sum( K0.CLSD_AMT_ORIG ) As CLSD_AMT_ORIG,			Sum( K0.CLSD_AMT_USD ) As CLSD_AMT_USD,			Sum( K0.SETTLE_EXC_DIFF_USD ) As SETTLE_EXC_DIFF_USD,			Sum( K0.TOT_ALLOC_AMT_ORIG ) As TOT_ALLOC_AMT_ORIG,			Sum( K0.TOT_ALLOC_AMT_USD ) As TOT_ALLOC_AMT_USD,			IsNull( Sum( K0.CLSD_AMT_ORIG ), 0) - IsNull( Sum( K0.TOT_ALLOC_AMT_ORIG ), 0) - IsNull( Sum( K0.WRITE_OFF_AMT_ORIG ), 0) As TOT_UNALLOCATED_ORIG,			IsNull( Sum( K0.CLSD_AMT_USD ), 0) - IsNull( Sum( K0.TOT_ALLOC_AMT_USD ), 0) - IsNull( Sum( K0.WRITE_OFF_AMT_USD ), 0) - IsNull( Sum( K0.SETTLE_EXC_DIFF_USD ), 0) As TOT_UNALLOCATED_USD,			Sum( K0.WRITE_OFF_AMT_ORIG ) As WRITE_OFF_AMT_ORIG,			Sum( K0.WRITEOFFAMTSETT ) As WRITEOFFAMTSETT From
(
Select			isnull(case K1.MSTR_PLCY_3 when '$NOOID' then NULL else K1.MSTR_PLCY_3 end, isnull(case K1.MSTR_PLCY_2 when '$NOOID' then NULL else K1.MSTR_PLCY_2 end, isnull(case K1.MSTR_PLCY_1 when '$NOOID' then NULL else K1.MSTR_PLCY_1 end, K1.MSTR_PLCY))) As CEDED_MSTR_PLCY_OID,			isnull(case K2.MSTR_PLCY_3 when '$NOOID' then NULL else K2.MSTR_PLCY_3 end, isnull(case K2.MSTR_PLCY_2 when '$NOOID' then NULL else K2.MSTR_PLCY_2 end, isnull(case K2.MSTR_PLCY_1 when '$NOOID' then NULL else K2.MSTR_PLCY_1 end, K2.MSTR_PLCY))) As DIRECT_MSTR_PLCY_OID,			K0.ACCOUNT_MASTER As ACCT_MSTR_OID,			K0.ACCOUNTED_FROM_DAY As ACCOUNTED_FROM_DAY__OID,			K0.ACCOUNTED_TO_DAY As ACCOUNTED_TO_DAY__OID,			K0.ACCOUNTING_DAY As ACCOUNTING_DAY__OID,			K0.ACCOUNTING_PERIOD_MONTH As ACCOUNTING_PERIOD_MONTH__,			K0.ALLOCATION_STATUS As ALLOC_STATUS_OID,			K0.ENTRY_DATE_DAY As ENTRY_DATE_DAY__OID,			K0.GROSS_RI As GROSS_RI_OID,			K0.JOURNAL_TYPE As JRNL_OID,			K0.ORIG_ORIGINAL_CURRENCY As ORIG_ORIG_CURR_OID,			K0.PARTICIPANT As PART_OID,			K0.REPORTING_DAY As REPORTING_DAY__OID,			K0.TRANSACTION_DATE_DAY As TRANSACTION_DATE_DAY__OID,			K0.SETTLEMENT_ORIGINAL_CURRE1 As SETTLEMENT_ORIG_CURR_OID,			K0.PAYEE As PAYEE_OID,			K0.TRANSACTION_ORIGIN As TXN_ORIGIN_OID,			K0.TRANSACTION_TYPE As TXN_TYPE_OID,			K0.TRANSACTION_ASSURED As TRANSACTION_ASSURED_OID,			K0.TRANSACTION_BRANCH As TXN_BRCH_OID,			K0.TRANSACTION_BROKER As TRANSACTION_BROKER_OID,			K0.TRANSACTION_INSURER As TRANSACTION_INSURER_OID,			K0.NARRATIVE As NARRATIVE_OID,			K0.TRANSACTION_LINE_OF_BUSIN As TRANSACTION_LOB_OID,			K0.TRANSACTION_ASLOB As TRANSACTION_ASLOB_OID,			K0.PREALLOCATION_GROUP As PREALLOCATION_GROUP_OID,			K0.TRANSACTION_DATE As TRANSACTION_DATE,			K0.TRANSACTION_REF As TRANSACTION_REFERENCE,			K0.TRANS_REF1 As TRANS_REF1,			K0.TRANS_REF2 As TRANS_REF2,			K0.AuditNumber As AuditNumber,			K0.StatsLedgerSeq As StatsLedgerSeq,			K0.StatsHeaderSeq As StatsHeaderSeq,			K0.StatsPostingSeq As StatsPostingSeq,			K0.SettlementDue_DT As SettlementDue_DT,			K0.TransDesc As TransDesc,			Sum( K0.WRITEOFFAMTUSD ) As WRITE_OFF_AMT_USD,			Sum( K0.CLOSEDAMTORIG ) As CLSD_AMT_ORIG,			Sum( K0.CLOSEDAMTUSD ) As CLSD_AMT_USD,			Sum( K0.SETTLEEXCDIFFUSD ) As SETTLE_EXC_DIFF_USD,			Sum( K0.TOTALLOCAMTORIG ) As TOT_ALLOC_AMT_ORIG,			Sum( K0.TOTALLOCAMTUSD ) As TOT_ALLOC_AMT_USD,			Sum( K0.WRITEOFFAMTORIG ) As WRITE_OFF_AMT_ORIG,			Sum( K0.WRITEOFFAMTSETT ) As WRITEOFFAMTSETT From			EDW_PREPROD.dbo.TDS_ACCOUNT AS K0			JOIN EDW_PREPROD.dbo.MAP_POLICY AS K1			ON K0.CEDED_MASTER_POLICY = K1.BE_ID			JOIN EDW_PREPROD.dbo.MAP_POLICY AS K2			ON K0.DIRECT_MASTER_POLICY = K2.BE_ID Where			K0.AD_ID = '638552' And			K1.START_DATE <= GETDATE() And			K1.END_DATE > GETDATE()And			K2.START_DATE <= GETDATE() And			K2.END_DATE > GETDATE() Group By			isnull(case K1.MSTR_PLCY_3 when '$NOOID' then NULL else K1.MSTR_PLCY_3 end, isnull(case K1.MSTR_PLCY_2 when '$NOOID' then NULL else K1.MSTR_PLCY_2 end, isnull(case K1.MSTR_PLCY_1 when '$NOOID' then NULL else K1.MSTR_PLCY_1 end, K1.MSTR_PLCY))),			isnull(case K2.MSTR_PLCY_3 when '$NOOID' then NULL else K2.MSTR_PLCY_3 end, isnull(case K2.MSTR_PLCY_2 when '$NOOID' then NULL else K2.MSTR_PLCY_2 end, isnull(case K2.MSTR_PLCY_1 when '$NOOID' then NULL else K2.MSTR_PLCY_1 end, K2.MSTR_PLCY))),			K0.ACCOUNT_MASTER,			K0.ACCOUNTED_FROM_DAY,			K0.ACCOUNTED_TO_DAY,			K0.ACCOUNTING_DAY,			K0.ACCOUNTING_PERIOD_MONTH,			K0.ALLOCATION_STATUS,			K0.ENTRY_DATE_DAY,			K0.GROSS_RI,			K0.JOURNAL_TYPE,			K0.ORIG_ORIGINAL_CURRENCY,			K0.PARTICIPANT,			K0.REPORTING_DAY,			K0.TRANSACTION_DATE_DAY,			K0.SETTLEMENT_ORIGINAL_CURRE1,			K0.PAYEE,			K0.TRANSACTION_ORIGIN,			K0.TRANSACTION_TYPE,			K0.TRANSACTION_ASSURED,			K0.TRANSACTION_BRANCH,			K0.TRANSACTION_BROKER,			K0.TRANSACTION_INSURER,			K0.NARRATIVE,			K0.TRANSACTION_LINE_OF_BUSIN,			K0.TRANSACTION_ASLOB,			K0.PREALLOCATION_GROUP,			K0.TRANSACTION_DATE,			K0.TRANSACTION_REF,			K0.TRANS_REF1,			K0.TRANS_REF2,			K0.AuditNumber,			K0.StatsLedgerSeq,			K0.StatsHeaderSeq,			K0.StatsPostingSeq,			K0.SettlementDue_DT,			K0.TransDesc
) K0
Group By			K0.CEDED_MSTR_PLCY_OID,			K0.DIRECT_MSTR_PLCY_OID,			K0.ACCT_MSTR_OID,			K0.ACCOUNTED_FROM_DAY__OID,			K0.ACCOUNTED_TO_DAY__OID,			K0.ACCOUNTING_DAY__OID,			K0.ACCOUNTING_PERIOD_MONTH__,			K0.ALLOC_STATUS_OID,			K0.ENTRY_DATE_DAY__OID,			K0.GROSS_RI_OID,			K0.JRNL_OID,			K0.ORIG_ORIG_CURR_OID,			K0.PART_OID,			K0.REPORTING_DAY__OID,			K0.TRANSACTION_DATE_DAY__OID,			K0.SETTLEMENT_ORIG_CURR_OID,			K0.PAYEE_OID,			K0.TXN_ORIGIN_OID,			K0.TXN_TYPE_OID,			K0.TRANSACTION_ASSURED_OID,			K0.TXN_BRCH_OID,			K0.TRANSACTION_BROKER_OID,			K0.TRANSACTION_INSURER_OID,			K0.NARRATIVE_OID,			K0.TRANSACTION_LOB_OID,			K0.TRANSACTION_ASLOB_OID,			K0.PREALLOCATION_GROUP_OID,			K0.TRANSACTION_DATE,			K0.TRANSACTION_REFERENCE,			K0.TRANS_REF1,			K0.TRANS_REF2,			K0.AuditNumber,			K0.StatsLedgerSeq,			K0.StatsHeaderSeq,			K0.StatsPostingSeq,			K0.SettlementDue_DT,			K0.TransDesc
			
			OPTION  ( MAXDOP 8 )
        ;
  
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG()  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
	    
        SET @vn_max_external_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	    
        SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_external_event_id)
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id    

        COMMIT TRANSACTION  
        
		ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
		
	
                
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION ;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY() ;  
        SET @vn_error_state = ERROR_STATE() ;  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .'  
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id  
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE() ;  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH

