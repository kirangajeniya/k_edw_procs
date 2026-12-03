-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_edw_2



CREATE PROC [dbo].[usp_load_rs_direct_account_edw_2] (@p_source_key TINYINT)
AS
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @vs_process_name VARCHAR(100),    -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT,
        @vn_max_processed_event_id BIGINT,
        @vn_max_external_event_id BIGINT,
        @vdt_process_start_datetime DATETIME, -- run start time  
        @vdt_process_end_datetime DATETIME,   -- run end time  
        @vn_rows_processed BIGINT,            -- rows inserted  
        @vdt_data_datetime DATETIME,          -- data processed up to  
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT;

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    SELECT @vn_max_processed_event_id = max_processed_event_id
    FROM ETL.dbo.etl_controller
    WHERE process_name = @vs_process_name;

    BEGIN TRY

        BEGIN TRANSACTION;

		IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('tempdb.dbo.#missing_rs_audit_numbers') )
					DROP TABLE #missing_rs_audit_numbers;
		--extract the recent 15 days tds account records from the tdsa table--
        SELECT	
                tds.auditnumber AS audit_number
        INTO    #missing_rs_audit_numbers
        FROM    edw_preprod.edw2.tds_direct_account tds
                LEFT OUTER JOIN edw_preprod.whsusr.rs_direct_account rsa ON	tds.auditnumber = rsa.auditnumber
																			AND tds.source_key = rsa.source_key
        WHERE   tds.source_key = @p_source_key
                AND tds.insert_datetime > GETDATE() - 15
                AND rsa.auditnumber IS NULL 
				

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers (audit_number);

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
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
                  SETTLEMENTDUE_DT ,
                  TRANSDESC ,
				  CashTransactionType ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_ORIG ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT,
				  accounting_period_date ,
				  --created_allocnumber ,
				  cheque_number,
				  PYMNT_TYP_ID,
				  voucher_reference,
				  source_key,
				  TRANSACTION_FXRATE,
				  SETTLEMENT_FXRATE,
				  RPTCURR1_CD,
				  RPTCURR1,
				  RPTCURR2_CD,
				  RPTCURR2,
				  ENTRYUSER_OID,
				  policy_source
			    )
                SELECT  K0.CEDED_MSTR_PLCY_OID AS CEDED_MSTR_PLCY_OID ,
                        K0.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID ,
                        K0.ACCT_MSTR_OID AS ACCT_MSTR_OID ,
                        K0.ACCOUNTED_FROM_DAY__OID AS ACCOUNTED_FROM_DAY__OID ,
                        K0.ACCOUNTED_TO_DAY__OID AS ACCOUNTED_TO_DAY__OID ,
                        K0.ACCOUNTING_DAY__OID AS ACCOUNTING_DAY__OID ,
                        K0.ACCOUNTING_PERIOD_MONTH__ AS ACCOUNTING_PERIOD_MONTH__ ,
                        K0.ALLOC_STATUS_OID AS ALLOC_STATUS_OID ,
                        K0.ENTRY_DATE_DAY__OID AS ENTRY_DATE_DAY__OID ,
                        K0.GROSS_RI_OID AS GROSS_RI_OID ,
                        K0.JRNL_OID AS JRNL_OID ,
                        K0.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
                        K0.PART_OID AS PART_OID ,
                        K0.REPORTING_DAY__OID AS REPORTING_DAY__OID ,
                        K0.TRANSACTION_DATE_DAY__OID AS TRANSACTION_DATE_DAY__OID ,
                        k0.settlement_orig_curr_oid AS SETTLEMENT_ORIG_CURR_OID ,
                        K0.PAYEE_OID AS PAYEE_OID ,
                        K0.TXN_ORIGIN_OID AS TXN_ORIGIN_OID ,
                        K0.TXN_TYPE_OID AS TXN_TYPE_OID ,
                        K0.TRANSACTION_ASSURED_OID AS TRANSACTION_ASSURED_OID ,
                        K0.TXN_BRCH_OID AS TXN_BRCH_OID ,
                        K0.TRANSACTION_BROKER_OID AS TRANSACTION_BROKER_OID ,
                        K0.TRANSACTION_INSURER_OID AS TRANSACTION_INSURER_OID ,
                        K0.NARRATIVE_OID AS NARRATIVE_OID ,
                        K0.TRANSACTION_LOB_OID AS TRANSACTION_LOB_OID ,
                        K0.TRANSACTION_ASLOB_OID AS TRANSACTION_ASLOB_OID ,
                        K0.PREALLOCATION_GROUP_OID AS PREALLOCATION_GROUP_OID ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        K0.TRANS_REF1 AS TRANS_REF1 ,
                        K0.TRANS_REF2 AS TRANS_REF2 ,
                        K0.AuditNumber AS AuditNumber ,
                        K0.StatsLedgerSeq AS StatsLedgerSeq ,
                        K0.StatsHeaderSeq AS StatsHeaderSeq ,
                        K0.StatsPostingSeq AS StatsPostingSeq ,
                        K0.SettlementDue_DT AS SettlementDue_DT ,
                        K0.TRANSDESC AS TransDesc ,
						K0.CashTransactionType AS CashTransactionType ,
                        SUM(K0.WRITE_OFF_AMT_USD) AS WRITE_OFF_AMT_USD ,
                        SUM(K0.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG ,
                        SUM(K0.CLSD_AMT_USD) AS CLSD_AMT_USD ,
                        SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
                        SUM(K0.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG ,
                        SUM(K0.TOT_ALLOC_AMT_USD) AS TOT_ALLOC_AMT_USD ,
                        ISNULL(SUM(K0.CLSD_AMT_ORIG), 0)
                        - ISNULL(SUM(K0.TOT_ALLOC_AMT_ORIG), 0)
                        - ISNULL(SUM(K0.WRITE_OFF_AMT_ORIG), 0) AS TOT_UNALLOCATED_ORIG ,
                        ISNULL(SUM(K0.CLSD_AMT_USD), 0)
                        - ISNULL(SUM(K0.TOT_ALLOC_AMT_USD), 0)
                        - ISNULL(SUM(K0.WRITE_OFF_AMT_USD), 0)
                        - ISNULL(SUM(K0.SETTLE_EXC_DIFF_USD), 0) AS TOT_UNALLOCATED_USD ,
                        SUM(K0.WRITE_OFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG ,
                        SUM(K0.WRITEOFFAMTSETT) AS WRITEOFFAMTSETT ,
						k0.ACCOUNTING_PERIOD_DATE AS ACCOUNTING_PERIOD_DATE,
						--Created_AllocNumber,
						k0.cheque_number,
						k0.PYMNT_TYP_ID,
						k0.voucher_reference,
						K0.source_key AS source_key,
						k0.TRANSACTION_FXRATE,
						k0.TRANSACTION_FXRATE AS SETTLEMENT_FXRATE,
						k0.RPTCURR1_CD,
						k0.RPTCURR1,
						k0.RPTCURR2_CD,
						k0.RPTCURR2,
						k0.ENTRYUSER AS ENTRYUSER_OID,
						CASE 	WHEN K0.source_key IN (9,10) THEN 'FIRSTGEN'
                WHEN K0.source_key IN (11) THEN 'WEBSURE'
								WHEN K0.source_key IN (5,6,7,18,17) THEN 'PREMIUM'
                WHEN K0.source_key IN (2) THEN 'GENIUS'
                WHEN K0.source_key IN (3) THEN 'DRAGON'
				WHEN K0.source_key IN (1) THEN 'OPENBOX'
								ELSE NULL END AS premium_source
                FROM    ( SELECT    k0.CEDED_MASTER_POLICY AS ceded_mstr_plcy_oid ,
                                    k0.DIRECT_MASTER_POLICY AS direct_mstr_plcy_oid ,
                                    k0.ACCOUNT_MASTER AS acct_mstr_oid ,
                                    k0.ACCOUNTED_FROM_DAY AS accounted_from_day__oid ,
                                    k0.ACCOUNTED_TO_DAY AS accounted_to_day__oid ,
                                    k0.ACCOUNTING_DAY AS accounting_day__oid ,
                                    k0.ACCOUNTING_PERIOD_MONTH AS accounting_period_month__ ,
                                    k0.ALLOCATION_STATUS AS alloc_status_oid ,
                                    k0.ENTRY_DATE_DAY AS entry_date_day__oid ,
                                    k0.GROSS_RI AS gross_ri_oid ,
                                    k0.JOURNAL_TYPE AS jrnl_oid ,
                                    k0.ORIG_ORIGINAL_CURRENCY AS orig_orig_curr_oid ,
                                    k0.PARTICIPANT AS part_oid ,
                                    k0.REPORTING_DAY AS reporting_day__oid ,
                                    k0.TRANSACTION_DATE_DAY AS transaction_date_day__oid ,
                                    k0.SETTLEMENT_ORIGINAL_CURRE1 AS settlement_orig_curr_oid ,
                                    k0.PAYEE AS payee_oid ,
                                    k0.TRANSACTION_ORIGIN AS txn_origin_oid ,
                                    k0.TRANSACTION_TYPE AS txn_type_oid ,
                                    k0.TRANSACTION_ASSURED AS transaction_assured_oid ,
                                    k0.TRANSACTION_BRANCH AS txn_brch_oid ,
                                    k0.TRANSACTION_BROKER AS transaction_broker_oid ,
                                    k0.TRANSACTION_INSURER AS transaction_insurer_oid ,
                                    --k0.NARRATIVE AS narrative_oid ,
                                    CASE WHEN Source_Key IN (1,2,3) THEN '24010831' ELSE ISNULL(k0.NARRATIVE, '-9999') END as NARRATIVE_OID,
                                    k0.TRANSACTION_LINE_OF_BUSIN AS transaction_lob_oid ,
                                    k0.TRANSACTION_ASLOB AS transaction_aslob_oid ,
                                    k0.PREALLOCATION_GROUP AS preallocation_group_oid ,
                                    k0.TRANSACTION_DATE AS transaction_date ,
                                    k0.TRANSACTION_REF AS transaction_reference ,
                                    k0.TRANS_REF1 AS trans_ref1 ,
                                    k0.TRANS_REF2 AS trans_ref2 ,
                                    k0.AuditNumber AS auditnumber ,
                                    k0.StatsLedgerSeq AS statsledgerseq ,
                                    k0.StatsHeaderSeq AS statsheaderseq ,
                                    k0.StatsPostingSeq AS statspostingseq ,
                                    k0.SETTLEMENTDUE_DT AS settlementdue_dt ,
                                    k0.TRANSDESC AS transdesc ,
									k0.CashTransactionType AS CashTransactionType ,
                                    SUM(k0.CLOSEDAMTORIG) AS clsd_amt_orig ,
                                    SUM(k0.CLOSEDAMTUSD) AS clsd_amt_usd ,
									SUM(k0.TOTALLOCAMTORIG) AS tot_alloc_amt_orig ,
                                    SUM(k0.TOTALLOCAMTUSD) AS tot_alloc_amt_usd ,
                                    SUM(k0.WRITEOFFAMTORIG) AS write_off_amt_orig ,
                                    SUM(k0.WRITEOFFAMTUSD) AS write_off_amt_usd ,
									SUM(k0.WRITEOFFAMTSETT) AS writeoffamtsett ,
                                    SUM(k0.SETTLEEXCDIFFUSD) AS settle_exc_diff_usd ,
									k0.ACCOUNTING_PERIOD_DATE AS accounting_period_date ,
									k0.cheque_number,
									k0.PYMNT_TYP_ID,
									k0.voucher_reference,
									k0.source_key AS source_key,
									k0.ExchangeRate AS TRANSACTION_FXRATE,
									k0.reporting_currency_code_1 AS RPTCURR1_CD,
									k0.reporting_currency_rate_1 AS RPTCURR1,
									k0.reporting_currency_code_2 AS RPTCURR2_CD,
									k0.reporting_currency_rate_2 AS RPTCURR2,
									k0.ENTRYUSER
						  FROM      
									EDW_PREPROD.edw2.tds_direct_account k0
						  WHERE		K0.source_key = @p_source_key
									AND K0.auditnumber IN	(SELECT audit_number FROM #missing_rs_audit_numbers)
									and k0.accounting_period_date >=(SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
                          GROUP BY  k0.CEDED_MASTER_POLICY ,
                                    k0.DIRECT_MASTER_POLICY ,
                                    k0.ACCOUNT_MASTER ,
                                    k0.ACCOUNTED_FROM_DAY ,
                                    k0.ACCOUNTED_TO_DAY ,
                                    k0.ACCOUNTING_DAY ,
                                    k0.ACCOUNTING_PERIOD_MONTH ,
                                    k0.ALLOCATION_STATUS ,
                                    k0.ENTRY_DATE_DAY ,
                                    GROSS_RI ,
                                    k0.JOURNAL_TYPE ,
                                    k0.ORIG_ORIGINAL_CURRENCY ,
                                    k0.PARTICIPANT ,
                                    k0.REPORTING_DAY ,
                                    k0.TRANSACTION_DATE_DAY ,
                                    k0.SETTLEMENT_ORIGINAL_CURRE1 ,
                                    k0.PAYEE ,
                                    k0.TRANSACTION_ORIGIN ,
                                    k0.TRANSACTION_TYPE ,
                                    k0.TRANSACTION_ASSURED ,
                                    k0.TRANSACTION_BRANCH ,
                                    k0.TRANSACTION_BROKER ,
                                    k0.TRANSACTION_INSURER ,
                                    k0.NARRATIVE ,
                                    k0.TRANSACTION_LINE_OF_BUSIN ,
                                    k0.TRANSACTION_ASLOB ,
                                    k0.PREALLOCATION_GROUP ,
                                    k0.TRANSACTION_DATE ,
                                    k0.TRANSACTION_REF ,
                                    k0.TRANS_REF1 ,
                                    k0.TRANS_REF2 ,
                                    k0.AuditNumber ,
                                    k0.StatsLedgerSeq ,
                                    k0.StatsHeaderSeq ,
                                    k0.StatsPostingSeq ,
                                    k0.SETTLEMENTDUE_DT ,
                                    k0.TRANSDESC ,
									k0.CashTransactionType ,
									k0.ACCOUNTING_PERIOD_DATE ,
									k0.cheque_number,
									k0.PYMNT_TYP_ID,
									K0.voucher_reference,
									k0.source_key,
									k0.ExchangeRate,
									k0.reporting_currency_code_1,
									k0.reporting_currency_rate_1,
									k0.reporting_currency_code_2,
									k0.reporting_currency_rate_2,
									k0.ENTRYUSER
						) k0
						GROUP BY	k0.ceded_mstr_plcy_oid ,
                                    k0.direct_mstr_plcy_oid ,
                                    k0.acct_mstr_oid ,
                                    k0.accounted_from_day__oid ,
                                    k0.accounted_to_day__oid ,
                                    k0.accounting_day__oid ,
                                    k0.accounting_period_month__ ,
                                    k0.alloc_status_oid ,
                                    k0.entry_date_day__oid ,
                                    k0.gross_ri_oid ,
                                    k0.jrnl_oid ,
                                    k0.orig_orig_curr_oid ,
                                    k0.part_oid ,
                                    k0.reporting_day__oid ,
                                    k0.transaction_date_day__oid ,
                                    k0.settlement_orig_curr_oid ,
                                    k0.payee_oid ,
                                    k0.txn_origin_oid ,
                                    k0.txn_type_oid,
                                    k0.transaction_assured_oid ,
                                    k0.txn_brch_oid ,
                                    k0.transaction_broker_oid ,
                                    k0.transaction_insurer_oid ,
                                    k0.narrative_oid ,
                                    k0.transaction_lob_oid ,
                                    k0.transaction_aslob_oid ,
                                    k0.preallocation_group_oid ,
                                    k0.TRANSACTION_DATE ,
                                    k0.transaction_reference ,
                                    k0.trans_ref1 ,
                                    k0.trans_ref2 ,
                                    k0.auditnumber ,
                                    k0.statsledgerseq ,
                                    k0.statsheaderseq ,
                                    k0.statspostingseq ,
                                    k0.settlementdue_dt ,
                                    k0.transdesc,
									k0.CashTransactionType ,
									k0.accounting_period_date ,
									k0.cheque_number,
									k0.PYMNT_TYP_ID,
									k0.voucher_reference,
									k0.source_key,
									k0.TRANSACTION_FXRATE,
									k0.RPTCURR1_CD,
									k0.RPTCURR1,
									k0.RPTCURR2_CD,
									k0.RPTCURR2,
									k0.ENTRYUSER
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
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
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

        SET @vs_user_message
            = 'Error: Loading ' + @vs_process_name + ' data between event range '
              + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0') + ' and '
              + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id;

        /*Log the error into the error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact DB-DW';

        /*Still need to raise the Error back to SQL Agent*/
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();
        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;


