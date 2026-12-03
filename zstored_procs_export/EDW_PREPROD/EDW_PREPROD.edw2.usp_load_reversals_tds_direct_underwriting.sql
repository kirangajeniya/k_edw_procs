-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_reversals_tds_direct_underwriting


/**
  09-18-2018 Punna Gangasani EDW-1566 Implement Reversals for policy and tds
**/
CREATE PROCEDURE [edw2].[usp_load_reversals_tds_direct_underwriting] 
(@source_key INT)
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

			--get current accounting period dates
			DECLARE	@accounting_period_date_be_id AS VARCHAR(10),
					@day_be_id AS VARCHAR(10) ,
					@transaction_date AS DATETIME,
					@accounting_period_code AS VARCHAR(10) ; 

			SELECT	@transaction_date = ap.accounting_period_date ,
					@accounting_period_date_be_id = ap.BE_ID , --accounting_period_date_be_id 
					@day_be_id = a.BE_ID, --day_be_id
					@accounting_period_code = ap.accounting_period_code
			FROM	
					EDW_PREPROD.dbo.accounting_periods ap
					INNER JOIN EDW_PREPROD.dbo.ATT_DAY_ a ON a.PERIOD_OF_TIME = ap.accounting_period_date
			WHERE	
					ap.accounting_period_date = (SELECT MAX(current_partition_date) AS current_accounting_period_date FROM EDW_PREPROD.dbo.partition_manager WHERE table_name = 'ALL')

			--PRINT	@accounting_period_date_be_id 
			--PRINT	@day_be_id
			--PRINT	@transaction_date

--all finance amount columns are multiplied with -1, so as to reverse the previously loaded amount
--but the transactions will be booked to the current booking period
INSERT INTO EDW_PREPROD.edw2.tds_direct_underwriting
(
			TRANSACTION_DATE,
			ORIGINAL_BROKER,
			PAYEE,
			DIRECT_MASTER_POLICY,
			CEDED_MASTER_POLICY,
			PARTICIPANT,
			GROSS_RI,
			ACCUMULATION_SEQUENCE,
			PREMIUM_FLAG,
			ORIG_ORIGINAL_CURRENCY,
			REVENUE_CODE,
			TRANSACTION_TYPE,
			JOURNAL_TYPE,
			TRANSACTION_BRANCH,
			TRANSACTION_AMOUNT,
			TRANSACTION_AMOUNT__USD_,
			FINANCIALS_EXCHANGE_RATE,
			CEDED_PREMIUM_PERCENTAGE,
			SHARE_OF_WHOLE_PERCENT,
			CLAIM_SECTION,
			ACCOUNTING_PERIOD_MONTH,
			REPORTING_DAY,
			TRANSACTION_DATE_DAY,
			ACCOUNTED_FROM_DAY,
			ACCOUNTED_TO_DAY,
			ENTRY_DATE_DAY,
			ACCOUNTING_DAY,
			AUDIT_NBR,
			TOTAL_EARNINGS_DAYS,
			EARNINGS_START_DATE,
			EARNINGS_END_DATE,
			STATSHEADERSEQ,
			StatsSecSeq,
			StatsAmtSeq,
			StatsLedgerSeq,
			StatsPostingSeq,
			TRANSACTION_INSURER,
			TRANSACTION_BROKER,
			TRANSACTION_ASSURED,
			ALLOCATION_STATUS,
			CLOSED_AMT_ORIG,
			SETTLE_EXC_DIFF_USD,
			TOT_ALLOC_AMT_ORIG,
			WRITEOFF_AMT_ORIG,
			WRITEOFF_AMT_SETT,
			WRITEOFF_AMT_USD,
			TRANS_DESC,
			TRANS_REF1,
			TRANS_REF2,
			SETTL_DUE_DT,
			TOT_UNALLOCATED_ORIG,
			TOT_UNALLOCATED_USD,
			TRANSACTION_LOB,
			TRANSACTION_ASLOB,
			PREALLOCATION_GROUP,
			ADJ_ACCT_PERIOD_MONTH,
			TRANSACTIONICPFLAG,
			TRANSACTIONICP,
			BUSINESSTYPECODE,
			source_key,
			TXN_PROD_DEPT_CD,
			reporting_currency_code_1,
			reporting_currency_code_2,
			reporting_currency_rate_1,
			reporting_currency_rate_2,
			MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			GD8,
			override_currency_flag,
			audit_number,
			insert_datetime,
			--reversal_map_policy_key,
			REINSDESIGNATIONCODE1,
			REINSDESIGNATIONCODE2,
			-- Added the new Dragon Underwriting fields on 11/20/2019
			AORTA_TRX_ID,
			--ClaimsSectionCode,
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
			--Time_AdjustedAccountingPeriod,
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
SELECT	  
				@transaction_date AS TRANSACTION_DATE ,
				t.ORIGINAL_BROKER , 
				t.PAYEE ,
				t.DIRECT_MASTER_POLICY ,
				t.CEDED_MASTER_POLICY ,
				t.PARTICIPANT ,
				t.GROSS_RI ,
				t.ACCUMULATION_SEQUENCE ,
				t.PREMIUM_FLAG ,
				t.ORIG_ORIGINAL_CURRENCY ,
				t.REVENUE_CODE ,
				t.TRANSACTION_TYPE ,
				t.JOURNAL_TYPE ,
				t.TRANSACTION_BRANCH ,
				-1*t.TRANSACTION_AMOUNT AS TRANSACTION_AMOUNT , --reversal
				-1*t.TRANSACTION_AMOUNT__USD_ AS TRANSACTION_AMOUNT__USD_ , --reversal
				t.FINANCIALS_EXCHANGE_RATE ,
				t.CEDED_PREMIUM_PERCENTAGE ,
				t.SHARE_OF_WHOLE_PERCENT ,
				t.CLAIM_SECTION ,
		  --dates to be revised--
				@accounting_period_date_be_id AS ACCOUNTING_PERIOD_MONTH ,
				@day_be_id AS REPORTING_DAY ,
				@day_be_id AS TRANSACTION_DATE_DAY ,
				t.ACCOUNTED_FROM_DAY ,
				t.ACCOUNTED_TO_DAY ,
				@day_be_id AS ENTRY_DATE_DAY ,
				@day_be_id AS ACCOUNTING_DAY ,
				a.reversal_edw_audit_number COLLATE Latin1_General_CI_AI AS AUDIT_NBR ,
				t.TOTAL_EARNINGS_DAYS ,
				t.EARNINGS_START_DATE ,
				t.EARNINGS_END_DATE ,
				t.STATSHEADERSEQ ,
				t.StatsSecSeq ,
				t.StatsAmtSeq ,
				t.StatsLedgerSeq ,
				t.StatsPostingSeq ,
				t.TRANSACTION_INSURER ,
				t.TRANSACTION_BROKER ,
				t.TRANSACTION_ASSURED ,
				t.ALLOCATION_STATUS ,
				-1*t.CLOSED_AMT_ORIG AS CLOSED_AMT_ORIG,
				-1*t.SETTLE_EXC_DIFF_USD AS CLOSED_AMT_ORIG,
				-1*t.TOT_ALLOC_AMT_ORIG AS TOT_ALLOC_AMT_ORIG,
				-1*t.WRITEOFF_AMT_ORIG AS WRITEOFF_AMT_ORIG ,
				-1*t.WRITEOFF_AMT_SETT AS WRITEOFF_AMT_SETT ,
				-1*t.WRITEOFF_AMT_USD AS WRITEOFF_AMT_USD ,
				t.TRANS_DESC ,
				t.TRANS_REF1 ,
				t.TRANS_REF2 ,
				t.SETTL_DUE_DT ,
				-1*t.TOT_UNALLOCATED_ORIG AS TOT_UNALLOCATED_ORIG,
				-1*t.TOT_UNALLOCATED_USD AS TOT_UNALLOCATED_USD ,
				t.TRANSACTION_LOB ,
				t.TRANSACTION_ASLOB ,
				t.PREALLOCATION_GROUP ,
				@accounting_period_date_be_id AS ADJ_ACCT_PERIOD_MONTH ,
				t.TRANSACTIONICPFLAG ,
				t.TRANSACTIONICP ,
				t.BUSINESSTYPECODE ,
				t.source_key AS source_key ,
				t.TXN_PROD_DEPT_CD ,
				t.reporting_currency_code_1 ,
				t.reporting_currency_code_2 ,
				t.reporting_currency_rate_1 ,
				t.reporting_currency_rate_2 ,
				t.MBU ,
				t.L01 ,
				t.L02 ,
				t.L03 ,
				t.L04 ,
				t.L05 ,
				t.L06 ,
				t.L07 ,
				t.L08 ,
				t.L09 ,
				t.L10 ,
				t.GD1 ,
				t.GD8 ,
				t.override_currency_flag ,
				a.reversal_edw_audit_number COLLATE Latin1_General_CI_AI AS audit_number , --reversal audit number
				GETDATE() AS insert_datetime,
				t.REINSDESIGNATIONCODE1,
				t.REINSDESIGNATIONCODE2,
		  	-- Added the new Dragon Underwriting fields on 11/20/2019
				 t.AORTA_TRX_ID,
                --t.ClaimsSectionCode,
                --t.ClosedAmtAcct,
                --t.CONCATENATED_AUDIT_STRING ,
                t.COVERAGE,
                t.DARWIN_TRX_ID,
                --t.EDW_AUDIT_NUMBER,
                t.FinProdGroup,
                --t.GrossRICode,
                --t.JournalTypeCode,
                --t.LineOfBusiness,
                --t.LineOfBusinessCode,
                --t.Loaded_by_subquery,
                --t.NarrativeGroupCode,
                --t.OrigBrkrCode,
                --t.OrigCurrencyCode,
                --t.Participant_MajorParticipantCode,
                --t.Participant_MinorParticipantCode,
                --t.Participant_ShareOfWhole,
                --t.PayeeCode,
                t.POLICY_ACCOUNT_ZIP,
                t.POLICY_PRODUCT_ID,
                t.POLICY_TRX_COMMENTS,
                t.POLICY_TRX_PROCESSOR,
                t.POLICY_TRX_REASON,
                --t.PolicyCode,
                --t.PolicyCoverageCode,
                --t.PolicySectionDetailCode,
                --t.PolicyState,
                --t.POSTINGDATE,
                t.PREM_W_TRIA_ORIG,
                t.PREM_W_TRIA_USD 
                --t.RESERVEGROUP,
                --t.RIPolicyCoverageCode,
                --t.RIPolicySectionDetailCode,
                --t.Time_AccountedFromDate,
                --t.Time_AccountedToDate,
                --t.Time_AccountingDate,
                --t.Time_AccountingPeriod,
                --t.Time_AdjustedAccountingPeriod,
                --t.Time_EntryDate,
                --t.Time_GeniusTransactionDate,
                --t.Time_ReportingDate,
                --t.Time_TransactionDate,
                --t.TotAllocAmtUSD,
                --t.TransactionAssuredCode,
                --t.TransactionBranchCode ,
                --t.TransactionBrokerCode,
                --t.TransactionInsurerCode,
                --t.TransactionTypeCode,
                --t.UND_COMM_RATE,
                --t.WriteOffSettCurr

FROM 
		  EDW_PREPROD.edw2.tds_direct_underwriting t WITH (NOLOCK)
		  INNER JOIN EDW_PREPROD.cognos.audit_numbers a		ON a.source_key = t.source_key
												          AND t.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
		  --INNER JOIN EDW_PREPROD.edw2.audit_numbers_to_reverse r ON r.source_key = t.source_key AND r.edw_audit_number = t.AUDIT_NBR
		  INNER JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.be_id=t.ACCOUNTING_PERIOD_MONTH
		  LEFT JOIN EDW_PREPROD.edw2.tds_direct_underwriting et WITH (NOLOCK)
		  ON et.source_key = t.source_key
		  AND et.AUDIT_NBR = '-'+ t.AUDIT_NBR
WHERE
		  t.source_key = @source_key
		  AND a.fact_type = 'premium'
		  AND a.create_reversal_in_TDS = 1
		  AND a.is_reversal_of != 0		
		  AND a.is_current =1  
		  AND et.AUDIT_NBR IS NULL
UNION 
	--corrections
	SELECT 
			@transaction_date AS TRANSACTION_DATE ,
			t.ORIGINAL_BROKER , 
			t.PAYEE ,
			t.DIRECT_MASTER_POLICY ,
			t.CEDED_MASTER_POLICY ,
			t.PARTICIPANT ,
			t.GROSS_RI ,
			t.ACCUMULATION_SEQUENCE ,
			t.PREMIUM_FLAG ,
			t.ORIG_ORIGINAL_CURRENCY ,
			t.REVENUE_CODE ,
			t.TRANSACTION_TYPE ,
			t.JOURNAL_TYPE ,
			t.TRANSACTION_BRANCH ,
			t.TRANSACTION_AMOUNT AS TRANSACTION_AMOUNT , --correction
			(t.TRANSACTION_AMOUNT * ex.ExchangeRate) AS TRANSACTION_AMOUNT__USD_ , --correction
			t.FINANCIALS_EXCHANGE_RATE ,
			t.CEDED_PREMIUM_PERCENTAGE ,
			t.SHARE_OF_WHOLE_PERCENT ,
			t.CLAIM_SECTION ,
		  --dates to be revised--
			@accounting_period_date_be_id AS ACCOUNTING_PERIOD_MONTH ,
			@day_be_id AS REPORTING_DAY ,
			@day_be_id AS TRANSACTION_DATE_DAY ,
			t.ACCOUNTED_FROM_DAY ,
			t.ACCOUNTED_TO_DAY ,
			@day_be_id AS ENTRY_DATE_DAY ,
			@day_be_id AS ACCOUNTING_DAY ,
			a.edw_audit_number COLLATE Latin1_General_CI_AI AS AUDIT_NBR ,--correction
			t.TOTAL_EARNINGS_DAYS ,
			t.EARNINGS_START_DATE ,
			t.EARNINGS_END_DATE ,
			t.STATSHEADERSEQ ,
			t.StatsSecSeq ,
			t.StatsAmtSeq ,
			t.StatsLedgerSeq ,
			t.StatsPostingSeq ,
			t.TRANSACTION_INSURER ,
			t.TRANSACTION_BROKER ,
			t.TRANSACTION_ASSURED ,
			t.ALLOCATION_STATUS ,
			t.CLOSED_AMT_ORIG AS CLOSED_AMT_ORIG,
			t.SETTLE_EXC_DIFF_USD AS CLOSED_AMT_ORIG,
			t.TOT_ALLOC_AMT_ORIG AS TOT_ALLOC_AMT_ORIG,
			t.WRITEOFF_AMT_ORIG AS WRITEOFF_AMT_ORIG ,
			t.WRITEOFF_AMT_SETT AS WRITEOFF_AMT_SETT ,
			(t.WRITEOFF_AMT_SETT* ex.ExchangeRate) AS WRITEOFF_AMT_USD ,
			t.TRANS_DESC ,
			t.TRANS_REF1 ,
			t.TRANS_REF2 ,
			t.SETTL_DUE_DT ,
			t.TOT_UNALLOCATED_ORIG AS TOT_UNALLOCATED_ORIG,
			(t.TOT_UNALLOCATED_ORIG*ex.ExchangeRate) AS TOT_UNALLOCATED_USD ,
			t.TRANSACTION_LOB ,
			t.TRANSACTION_ASLOB ,
			t.PREALLOCATION_GROUP ,
			@accounting_period_date_be_id AS ADJ_ACCT_PERIOD_MONTH ,
			t.TRANSACTIONICPFLAG ,
			t.TRANSACTIONICP ,
			t.BUSINESSTYPECODE ,
			t.source_key AS source_key ,
			t.TXN_PROD_DEPT_CD ,
			t.reporting_currency_code_1 ,
			t.reporting_currency_code_2 ,
			t.reporting_currency_rate_1 ,
			t.reporting_currency_rate_2 ,
			t.MBU ,
			t.L01 ,
			t.L02 ,
			t.L03 ,
			t.L04 ,
			t.L05 ,
			t.L06 ,
			t.L07 ,
			t.L08 ,
			t.L09 ,
			t.L10 ,
			t.GD1 ,
			t.GD8 ,
			t.override_currency_flag ,
			a.edw_audit_number COLLATE Latin1_General_CI_AI AS audit_number , --correction audit number
			 GETDATE() AS insert_datetime,
			t.REINSDESIGNATIONCODE1,
			t.REINSDESIGNATIONCODE2,
		  	-- Added the new Dragon Underwriting fields on 11/20/2019
			t.AORTA_TRX_ID,
			--t.ClaimsSectionCode,
			--t.ClosedAmtAcct,
			--t.CONCATENATED_AUDIT_STRING ,
			t.COVERAGE,
			t.DARWIN_TRX_ID,
			--t.EDW_AUDIT_NUMBER,
			t.FinProdGroup,
		--	t.GrossRICode,
			--t.JournalTypeCode,
			--t.LineOfBusiness,
			--t.LineOfBusinessCode,
			--t.Loaded_by_subquery,
			--t.NarrativeGroupCode,
			--t.OrigBrkrCode,
			--t.OrigCurrencyCode,
			--t.Participant_MajorParticipantCode,
			--t.Participant_MinorParticipantCode,
			--t.Participant_ShareOfWhole,
			--t.PayeeCode,
			t.POLICY_ACCOUNT_ZIP,
			t.POLICY_PRODUCT_ID,
			t.POLICY_TRX_COMMENTS,
			t.POLICY_TRX_PROCESSOR,
			t.POLICY_TRX_REASON,
			--t.PolicyCode,
			--t.PolicyCoverageCode,
			--t.PolicySectionDetailCode,
			--t.PolicyState,
			--t.POSTINGDATE,
			t.PREM_W_TRIA_ORIG,
			t.PREM_W_TRIA_USD 
			--t.RESERVEGROUP,
			--t.RIPolicyCoverageCode,
			--t.RIPolicySectionDetailCode,
			--t.Time_AccountedFromDate,
			--t.Time_AccountedToDate,
			--t.Time_AccountingDate,
			--t.Time_AccountingPeriod,
			--t.Time_AdjustedAccountingPeriod,
			--t.Time_EntryDate,
			--t.Time_GeniusTransactionDate,
			--t.Time_ReportingDate,
			--t.Time_TransactionDate,
			--t.TotAllocAmtUSD,
			--t.TransactionAssuredCode,
			--t.TransactionBranchCode ,
			--t.TransactionBrokerCode,
			--t.TransactionInsurerCode,
			--t.TransactionTypeCode,
			--t.UND_COMM_RATE,
			--t.WriteOffSettCurr

FROM	EDW_PREPROD.edw2.tds_direct_underwriting t WITH (NOLOCK)
		INNER JOIN EDW_PREPROD.cognos.audit_numbers a		ON a.source_key = t.source_key
												         AND t.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
		INNER JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.be_id=t.ACCOUNTING_PERIOD_MONTH
		LEFT JOIN EDW_PREPROD.cognos.att_orig_curr cy ON cy.old_be_id = t.ORIG_ORIGINAL_CURRENCY AND cy.end_date ='9999-12-31'
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = cy.orig_curr_cd COLLATE DATABASE_DEFAULT AND
																			ex.JoinMonth = @accounting_period_code
		LEFT JOIN EDW_PREPROD.edw2.tds_direct_underwriting et WITH (NOLOCK)
		ON et.source_key = t.source_key
		AND et.audit_number = a.edw_audit_number
WHERE
		  t.source_key = @source_key
		  AND a.fact_type = 'premium'
		  AND a.create_reversal_in_TDS = 1
		  AND a.is_reversal_of != 0
		  AND a.is_current =1
		  AND et.AUDIT_NBR IS NULL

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

