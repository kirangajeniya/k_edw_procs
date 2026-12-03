-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_audit_numbers_reversals


CREATE PROCEDURE cognos.usp_load_audit_numbers_reversals (@source_key INT)
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;
		
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#reversal_audit_numbers') )
        DROP TABLE #reversal_audit_numbers;

				SELECT  a.source_key ,
                        a.hash_byte_audit_number ,
                        GETDATE() AS datetime_inserted ,
                        a.fact_type ,
                        a.concatenated_source_value ,
                        a.new_audit_number AS is_reversal_of ,
                        '-' + a.edw_audit_number AS reversal_edw_audit_number ,
                        1 AS is_current ,
                        CAST(t.new_transaction_date AS DATE) AS reversal_date ,
                        1 AS create_reversal_in_tds ,
						mp.map_policy_key AS reversal_map_policy_key
				INTO	#reversal_audit_numbers
                FROM    EDW_PREPROD.cognos.map_policy mp
                        INNER JOIN EDW_PREPROD.cognos.att_plcy mpl1 ON mpl1.source_key = mp.source_key
                                                              AND mpl1.be_id = mp.PLCY
                                                              AND mpl1.end_date = '9999-12-31'
                        INNER JOIN EDW_PREPROD.edw2.tds_direct_underwriting tds ON tds.source_key = mp.source_key
                                                              AND tds.DIRECT_MASTER_POLICY = mp.old_be_id
                                                              AND RTRIM(LTRIM(tds.TRANS_REF2)) = mpl1.plcy_endrsmnt_num COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.cognos.audit_numbers a ON a.source_key = tds.source_key
                                                              AND a.edw_audit_number = tds.audit_number
                        CROSS APPLY AW_STG..get_transaction_date(GETDATE(),
                                                              GETDATE()) t
                WHERE   mp.source_key = @source_key
                        AND mp.end_date = '9999-12-31'
                        AND mp.reversal_flag_1 = 1
						AND mpl1.end_date = '9999-12-31'
                        AND a.fact_type = 'premium'
                        AND a.is_current = 1
                        AND a.reversal_edw_audit_number IS NULL;

        INSERT  INTO cognos.audit_numbers
                ( source_key ,
                  hash_byte_audit_number ,
                  datetime_inserted ,
                  fact_type ,
                  concatenated_source_value ,
                  is_reversal_of ,
                  reversal_edw_audit_number ,
                  is_current ,
                  reversal_date ,
                  create_reversal_in_TDS
                )
                SELECT  source_key ,
                        hash_byte_audit_number ,
                        datetime_inserted ,
                        fact_type ,
                        concatenated_source_value ,
                        is_reversal_of ,
                        reversal_edw_audit_number ,
                        is_current ,
                        reversal_date ,
                        create_reversal_in_tds
                FROM    #reversal_audit_numbers;

		SET @vn_rows_processed = @@ROWCOUNT;

		--update the actual audit txn audit numbers is_current to 0
        UPDATE	a
		SET		a.is_current= 0
        FROM	
				cognos.audit_numbers a
				JOIN cognos.audit_numbers r ON  a.source_key = r.source_key
												AND a.fact_type = r.fact_type
												AND a.new_audit_number = r.is_reversal_of
        WHERE   a.source_key = @source_key
				and a.fact_type = 'premium'
				AND r.datetime_inserted >= GETDATE() - .1    ;
		
		
--stage the reversal & corrections rows into TDS table--
INSERT  INTO EDW_PREPROD.edw2.tds_direct_underwriting
        ( TRANSACTION_DATE ,
          ORIGINAL_BROKER ,
          PAYEE ,
          DIRECT_MASTER_POLICY ,
          CEDED_MASTER_POLICY ,
          PARTICIPANT ,
          GROSS_RI ,
          ACCUMULATION_SEQUENCE ,
          PREMIUM_FLAG ,
          ORIG_ORIGINAL_CURRENCY ,
          REVENUE_CODE ,
          TRANSACTION_TYPE ,
          JOURNAL_TYPE ,
          TRANSACTION_BRANCH ,
          TRANSACTION_AMOUNT ,
          TRANSACTION_AMOUNT__USD_ ,
          FINANCIALS_EXCHANGE_RATE ,
          CEDED_PREMIUM_PERCENTAGE ,
          SHARE_OF_WHOLE_PERCENT ,
          CLAIM_SECTION ,
          ACCOUNTING_PERIOD_MONTH ,
          REPORTING_DAY ,
          TRANSACTION_DATE_DAY ,
          ACCOUNTED_FROM_DAY ,
          ACCOUNTED_TO_DAY ,
          ENTRY_DATE_DAY ,
          ACCOUNTING_DAY ,
          AUDIT_NBR ,
          TOTAL_EARNINGS_DAYS ,
          EARNINGS_START_DATE ,
          EARNINGS_END_DATE ,
          STATSHEADERSEQ ,
          StatsSecSeq ,
          StatsAmtSeq ,
          StatsLedgerSeq ,
          StatsPostingSeq ,
          TRANSACTION_INSURER ,
          TRANSACTION_BROKER ,
          TRANSACTION_ASSURED ,
          ALLOCATION_STATUS ,
          CLOSED_AMT_ORIG ,
          SETTLE_EXC_DIFF_USD ,
          TOT_ALLOC_AMT_ORIG ,
          WRITEOFF_AMT_ORIG ,
          WRITEOFF_AMT_SETT ,
          WRITEOFF_AMT_USD ,
          TRANS_DESC ,
          TRANS_REF1 ,
          TRANS_REF2 ,
          SETTL_DUE_DT ,
          TOT_UNALLOCATED_ORIG ,
          TOT_UNALLOCATED_USD ,
          TRANSACTION_LOB ,
          TRANSACTION_ASLOB ,
          PREALLOCATION_GROUP ,
          ADJ_ACCT_PERIOD_MONTH ,
          TRANSACTIONICPFLAG ,
          TRANSACTIONICP ,
          BUSINESSTYPECODE ,
          source_key ,
          TXN_PROD_DEPT_CD ,
          reporting_currency_code_1 ,
          reporting_currency_code_2 ,
          reporting_currency_rate_1 ,
          reporting_currency_rate_2 ,
          MBU ,
          L01 ,
          L02 ,
          L03 ,
          L04 ,
          L05 ,
          L06 ,
          L07 ,
          L08 ,
          L09 ,
          L10 ,
          GD1 ,
          GD8 ,
          override_currency_flag ,
          audit_number ,
          insert_datetime ,
		  reversal_map_policy_key,

		  --- New Dragon Underwriting fields, added on 11/20/2019
			AORTA_TRX_ID,
		--	ClaimsSectionCode,
			--ClosedAmtAcct,
			--CONCATENATED_AUDIT_STRING ,
			COVERAGE,
			DARWIN_TRX_ID,
			--EDW_AUDIT_NUMBER,
			FinProdGroup,
			--GrossRICode,
			--JournalTypeCode,
			--LineOfBusiness,
			--LineOfBusinessCode,
			--Loaded_by_subquery,
			--NarrativeGroupCode,
			--OrigBrkrCode,
			--OrigCurrencyCode,
			--Participant_MajorParticipantCode,
			--Participant_MinorParticipantCode,
			--Participant_ShareOfWhole,
			--PayeeCode,
			POLICY_ACCOUNT_ZIP,
			POLICY_PRODUCT_ID,
			POLICY_TRX_COMMENTS,
			POLICY_TRX_PROCESSOR,
			POLICY_TRX_REASON,
			--PolicyCode,
			--PolicyCoverageCode,
			--PolicySectionDetailCode,
			--PolicyState,
			--POSTINGDATE,
			PREM_W_TRIA_ORIG,
			PREM_W_TRIA_USD 
			--RESERVEGROUP,
			--RIPolicyCoverageCode,
			--RIPolicySectionDetailCode,
			--Time_AccountedFromDate,
			--Time_AccountedToDate,
			--Time_AccountingDate,
			--Time_AccountingPeriod,
			--Time_AdjustedAccountingPeriodL,
			--Time_EntryDate,
			--Time_GeniusTransactionDate,
			--Time_ReportingDate,
			--Time_TransactionDate,
			--TotAllocAmtUSD,
			--TransactionAssuredCode,
			--TransactionBranchCode ,
			--TransactionBrokerCode,
			--TransactionInsurerCode,
			--TransactionTypeCode,
			--UND_COMM_RATE,
			--WriteOffSettCurr
        )
		--reversal rows--
        SELECT  tds.transaction_date AS TRANSACTION_DATE ,
                tds.ORIGINAL_BROKER ,
                tds.PAYEE ,
                tds.DIRECT_MASTER_POLICY ,
                tds.CEDED_MASTER_POLICY ,
                tds.PARTICIPANT ,
                tds.GROSS_RI ,
                tds.ACCUMULATION_SEQUENCE ,
                tds.PREMIUM_FLAG ,
                tds.ORIG_ORIGINAL_CURRENCY ,
                tds.REVENUE_CODE ,
                tds.TRANSACTION_TYPE ,
                tds.JOURNAL_TYPE ,
                tds.TRANSACTION_BRANCH ,
                -1*tds.TRANSACTION_AMOUNT AS TRANSACTION_AMOUNT,
                -1*tds.TRANSACTION_AMOUNT__USD_ AS TRANSACTION_AMOUNT__USD,
                tds.FINANCIALS_EXCHANGE_RATE , -- to be modified
                tds.CEDED_PREMIUM_PERCENTAGE ,
                tds.SHARE_OF_WHOLE_PERCENT ,
                tds.CLAIM_SECTION ,
                tds.ACCOUNTING_PERIOD_MONTH ,
                tds.REPORTING_DAY ,
                tds.TRANSACTION_DATE_DAY ,
                tds.ACCOUNTED_FROM_DAY ,
                tds.ACCOUNTED_TO_DAY ,
                tds.ENTRY_DATE_DAY ,
                tds.ACCOUNTING_DAY ,
                a.reversal_edw_audit_number AS AUDIT_NBR ,
                tds.TOTAL_EARNINGS_DAYS ,
                tds.EARNINGS_START_DATE ,
                tds.EARNINGS_END_DATE ,
                tds.STATSHEADERSEQ ,
                tds.StatsSecSeq ,
                tds.StatsAmtSeq ,
                tds.StatsLedgerSeq ,
                tds.StatsPostingSeq ,
                tds.TRANSACTION_INSURER ,
                tds.TRANSACTION_BROKER ,
                tds.TRANSACTION_ASSURED ,
                tds.ALLOCATION_STATUS ,
                -1*tds.CLOSED_AMT_ORIG AS CLOSED_AMT_ORIG ,
                -1*tds.SETTLE_EXC_DIFF_USD AS SETTLE_EXC_DIFF_USD ,
                -1*tds.TOT_ALLOC_AMT_ORIG AS TOT_ALLOC_AMT_ORIG ,
                -1*tds.WRITEOFF_AMT_ORIG AS WRITEOFF_AMT_ORIG ,
                -1*tds.WRITEOFF_AMT_SETT AS WRITEOFF_AMT_SETT ,
                -1*tds.WRITEOFF_AMT_USD AS WRITEOFF_AMT_USD ,
                tds.TRANS_DESC ,
                tds.TRANS_REF1 ,
                tds.TRANS_REF2 ,
                tds.SETTL_DUE_DT ,
                -1*tds.TOT_UNALLOCATED_ORIG AS TOT_UNALLOCATED_ORIG ,
                -1*tds.TOT_UNALLOCATED_USD AS TOT_UNALLOCATED_USD ,
                tds.TRANSACTION_LOB ,
                tds.TRANSACTION_ASLOB ,
                tds.PREALLOCATION_GROUP ,
                tds.ADJ_ACCT_PERIOD_MONTH ,
                tds.TRANSACTIONICPFLAG ,
                tds.TRANSACTIONICP ,
                tds.BUSINESSTYPECODE ,
                tds.source_key ,
                tds.TXN_PROD_DEPT_CD ,
                tds.reporting_currency_code_1 ,
                tds.reporting_currency_code_2 ,
                tds.reporting_currency_rate_1 ,
                tds.reporting_currency_rate_2 ,
                tds.MBU ,
                tds.L01 ,
                tds.L02 ,
                tds.L03 ,
                tds.L04 ,
                tds.L05 ,
                tds.L06 ,
                tds.L07 ,
                tds.L08 ,
                tds.L09 ,
                tds.L10 ,
                tds.GD1 ,
                tds.GD8 ,
                tds.override_currency_flag ,
                a.reversal_edw_audit_number AS audit_number ,
                a.datetime_inserted AS insert_datetime ,
				r.reversal_map_policy_key AS reversal_map_policy_key,

				  --- New Dragon Underwriting fields, added on 11/20/2019
				tds.AORTA_TRX_ID,
				--tds.ClaimsSectionCode,
				--tds.ClosedAmtAcct,
				--tds.CONCATENATED_AUDIT_STRING ,
				tds.COVERAGE,
				tds.DARWIN_TRX_ID,
				--tds.EDW_AUDIT_NUMBER,
				tds.FinProdGroup,
				--tds.GrossRICode,
				--tds.JournalTypeCode,
				--tds.LineOfBusiness,
				--tds.LineOfBusinessCode,
				--tds.Loaded_by_subquery,
				--tds.NarrativeGroupCode,
				--tds.OrigBrkrCode,
				--tds.OrigCurrencyCode,
				--tds.Participant_MajorParticipantCode,
				--tds.Participant_MinorParticipantCode,
				--tds.Participant_ShareOfWhole,
				--tds.PayeeCode,
				tds.POLICY_ACCOUNT_ZIP,
				tds.POLICY_PRODUCT_ID,
				tds.POLICY_TRX_COMMENTS,
				tds.POLICY_TRX_PROCESSOR,
				tds.POLICY_TRX_REASON,
				--tds.PolicyCode,
				--tds.PolicyCoverageCode,
				--tds.PolicySectionDetailCode,
				--tds.PolicyState,
				--tds.POSTINGDATE,
				tds.PREM_W_TRIA_ORIG,
				tds.PREM_W_TRIA_USD 
				--tds.RESERVEGROUP,
				--tds.RIPolicyCoverageCode,
				--tds.RIPolicySectionDetailCode,
				--tds.Time_AccountedFromDate,
				--tds.Time_AccountedToDate,
				--tds.Time_AccountingDate,
				--tds.Time_AccountingPeriod,
				--tds.Time_AdjustedAccountingPeriodL,
				--tds.Time_EntryDate,
				--tds.Time_GeniusTransactionDate,
				--tds.Time_ReportingDate,
				--tds.Time_TransactionDate,
				--tds.TotAllocAmtUSD,
				--tds.TransactionAssuredCode,
				--tds.TransactionBranchCode ,
				--tds.TransactionBrokerCode,
				--tds.TransactionInsurerCode,
				--tds.TransactionTypeCode,
				--tds.UND_COMM_RATE,
				--tds.WriteOffSettCurr

        FROM    edw2.tds_direct_underwriting tds
                JOIN cognos.audit_numbers a		ON a.source_key = tds.source_key
												AND tds.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
				LEFT JOIN #reversal_audit_numbers r ON tds.audit_number = REPLACE(r.reversal_edw_audit_number,'-', '')
        WHERE   a.source_key = @source_key
				AND a.fact_type= 'premium'
				AND a.is_reversal_of != 0			--is reversal
				AND a.create_reversal_in_TDS = 1	--flag to insert into tds

		UNION
		
		--correction rows--
		SELECT  a.reversal_date AS TRANSACTION_DATE ,
                tds.ORIGINAL_BROKER ,
                tds.PAYEE ,
                tds.DIRECT_MASTER_POLICY ,
                tds.CEDED_MASTER_POLICY ,
                tds.PARTICIPANT ,
                tds.GROSS_RI ,
                tds.ACCUMULATION_SEQUENCE ,
                tds.PREMIUM_FLAG ,
                tds.ORIG_ORIGINAL_CURRENCY ,
                tds.REVENUE_CODE ,
                tds.TRANSACTION_TYPE ,
                tds.JOURNAL_TYPE ,
                tds.TRANSACTION_BRANCH ,
                tds.TRANSACTION_AMOUNT AS TRANSACTION_AMOUNT,
                (tds.TRANSACTION_AMOUNT * ex.ExchangeRate) AS TRANSACTION_AMOUNT__USD,
                ex.Exchangerate AS FINANCIALS_EXCHANGE_RATE , -- to be modified
                tds.CEDED_PREMIUM_PERCENTAGE ,
                tds.SHARE_OF_WHOLE_PERCENT ,
                tds.CLAIM_SECTION ,
				ap.accounting_period_key AS ACCOUNTING_PERIOD_MONTH ,
                apd.BE_ID AS REPORTING_DAY ,
                apd.BE_ID AS TRANSACTION_DATE_DAY ,
                apd.BE_ID AS ACCOUNTED_FROM_DAY ,
                apd.BE_ID AS ACCOUNTED_TO_DAY ,
                tds.ENTRY_DATE_DAY ,
                apd.BE_ID AS ACCOUNTING_DAY ,
                a.edw_audit_number AS AUDIT_NBR , --correction audit number
                tds.TOTAL_EARNINGS_DAYS ,
                tds.EARNINGS_START_DATE ,
                tds.EARNINGS_END_DATE ,
                tds.STATSHEADERSEQ ,
                tds.StatsSecSeq ,
                tds.StatsAmtSeq ,
                tds.StatsLedgerSeq ,
                tds.StatsPostingSeq ,
                tds.TRANSACTION_INSURER ,
                tds.TRANSACTION_BROKER ,
                tds.TRANSACTION_ASSURED ,
                tds.ALLOCATION_STATUS ,
                tds.CLOSED_AMT_ORIG AS CLOSED_AMT_ORIG ,
                tds.SETTLE_EXC_DIFF_USD AS SETTLE_EXC_DIFF_USD ,
                tds.TOT_ALLOC_AMT_ORIG AS TOT_ALLOC_AMT_ORIG ,
                tds.WRITEOFF_AMT_ORIG AS WRITEOFF_AMT_ORIG ,
                tds.WRITEOFF_AMT_SETT AS WRITEOFF_AMT_SETT ,
                (tds.WRITEOFF_AMT_SETT * ex.ExchangeRate) AS WRITEOFF_AMT_USD ,
                tds.TRANS_DESC ,
                tds.TRANS_REF1 ,
                tds.TRANS_REF2 ,
                tds.SETTL_DUE_DT ,
                tds.TOT_UNALLOCATED_ORIG AS TOT_UNALLOCATED_ORIG ,
                (tds.TOT_UNALLOCATED_ORIG * ex.ExchangeRate) AS TOT_UNALLOCATED_USD ,
                tds.TRANSACTION_LOB ,
                tds.TRANSACTION_ASLOB ,
                tds.PREALLOCATION_GROUP ,
                tds.ADJ_ACCT_PERIOD_MONTH ,
                tds.TRANSACTIONICPFLAG ,
                tds.TRANSACTIONICP ,
                tds.BUSINESSTYPECODE ,
                tds.source_key ,
                tds.TXN_PROD_DEPT_CD ,
                tds.reporting_currency_code_1 ,
                tds.reporting_currency_code_2 ,
                tds.reporting_currency_rate_1 ,
                tds.reporting_currency_rate_2 ,
                tds.MBU ,
                tds.L01 ,
                tds.L02 ,
                tds.L03 ,
                tds.L04 ,
                tds.L05 ,
                tds.L06 ,
                tds.L07 ,
                tds.L08 ,
                tds.L09 ,
                tds.L10 ,
                tds.GD1 ,
                tds.GD8 ,
                tds.override_currency_flag ,
                a.edw_audit_number AS audit_number ,
                a.datetime_inserted AS insert_datetime ,
				r.reversal_map_policy_key AS reversal_map_policy_key,

  --- New Dragon Underwriting fields, added on 11/20/2019
				tds.AORTA_TRX_ID,
				--tds.ClaimsSectionCode,
				--tds.ClosedAmtAcct,
				--tds.CONCATENATED_AUDIT_STRING ,
				tds.COVERAGE,
				tds.DARWIN_TRX_ID,
				--tds.EDW_AUDIT_NUMBER,
				tds.FinProdGroup,
				--tds.GrossRICode,
				--tds.JournalTypeCode,
				--tds.LineOfBusiness,
				--tds.LineOfBusinessCode,
				--tds.Loaded_by_subquery,
				--tds.NarrativeGroupCode,
				--tds.OrigBrkrCode,
				--tds.OrigCurrencyCode,
				--tds.Participant_MajorParticipantCode,
				--tds.Participant_MinorParticipantCode,
				--tds.Participant_ShareOfWhole,
				--tds.PayeeCode,
				tds.POLICY_ACCOUNT_ZIP,
				tds.POLICY_PRODUCT_ID,
				tds.POLICY_TRX_COMMENTS,
				tds.POLICY_TRX_PROCESSOR,
				tds.POLICY_TRX_REASON,
				--tds.PolicyCode,
				--tds.PolicyCoverageCode,
				--tds.PolicySectionDetailCode,
				--tds.PolicyState,
				--tds.POSTINGDATE,
				tds.PREM_W_TRIA_ORIG,
				tds.PREM_W_TRIA_USD 
				--tds.RESERVEGROUP,
				--tds.RIPolicyCoverageCode,
				--tds.RIPolicySectionDetailCode,
				--tds.Time_AccountedFromDate,
				--tds.Time_AccountedToDate,
				--tds.Time_AccountingDate,
				--tds.Time_AccountingPeriod,
				--tds.Time_AdjustedAccountingPeriodL,
				--tds.Time_EntryDate,
				--tds.Time_GeniusTransactionDate,
				--tds.Time_ReportingDate,
				--tds.Time_TransactionDate,
				--tds.TotAllocAmtUSD,
				--tds.TransactionAssuredCode,
				--tds.TransactionBranchCode ,
				--tds.TransactionBrokerCode,
				--tds.TransactionInsurerCode,
				--tds.TransactionTypeCode,
				--tds.UND_COMM_RATE,
				--tds.WriteOffSettCurr
		FROM    edw2.tds_direct_underwriting tds
                JOIN cognos.audit_numbers a		ON a.source_key = tds.source_key
												AND tds.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
				LEFT JOIN #reversal_audit_numbers r ON tds.audit_number = REPLACE(r.reversal_edw_audit_number,'-', '')
				CROSS APPLY AW_STG.dbo.get_transaction_date(CONVERT(date, getdate()),a.reversal_date) ap
				LEFT JOIN etl.dbo.day apd ON ap.new_transaction_date = apd.sql_date

				LEFT JOIN EDW_PREPROD.cognos.att_orig_curr cy ON cy.old_be_id = tds.ORIG_ORIGINAL_CURRENCY AND cy.end_date ='9999-12-31'
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = cy.orig_curr_cd COLLATE DATABASE_DEFAULT AND
																			ex.JoinMonth = apd.accounting_period_code
        WHERE   a.source_key = @source_key
				AND a.fact_type= 'premium'
				AND a.is_reversal_of != 0			--is reversal
				AND a.create_reversal_in_TDS = 1;	--flag to insert into tds
        
		
		/*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

