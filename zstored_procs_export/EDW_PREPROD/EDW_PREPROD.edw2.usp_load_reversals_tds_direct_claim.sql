-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_reversals_tds_direct_claim

/**
  09-18-2018 Punna Gangasani EDW-1566 Implement Reversals for policy and tds
  07-22-2022 Masha Shatveman Added [PAYMENTMETHOD],[PAYMENTDELIVERYTYPE]
**/

CREATE PROCEDURE edw2.usp_load_reversals_tds_direct_claim 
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
					@accounting_period_code AS VARCHAR(10); 

			SELECT	@transaction_date = ap.accounting_period_date , --transaction_date
					@accounting_period_date_be_id = ap.BE_ID ,		--accounting_period_date_be_id 
					@day_be_id = a.BE_ID,							--day_be_id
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
INSERT INTO EDW_PREPROD.edw2.tds_direct_claim
(		TRANSACTION_DATE,
		TRANSACTION_REF,
		Direct_Master_Policy,
		CLAIM_MVMT_TYPE_2,
		AUTHORISATION_STATUS,
		FGU_AMOUNT,
		GGN_OUTSTANDING_TYPE,
		OS_STATUS,
		OUTSTANDING_PAYMENT,
		ORIG_ORIGINAL_CURRENCY,
		PAYEE,
		RI_ATTACHMENT_SEQUENCE,
		ENTRY_DATE_DAY,
		CLAIM_USER,
		MVMT_AMT,
		MVMT_AMT_USD,
		TRAN_AMT,
		TRAN_AMT_USD,
		CEDED_MASTER_POLICY,
		CLAIM_SECTION,
		PAYMENT_DAY,
		CLM_PAID_FROM_DAY,
		CLM_PAID_TO_DAY,
		REPORTING_DAY,
		POSTING_DAY,
		TRANSACTION_DATE_DAY,
		STATSHEADERSEQ,
		STATSSECTIONSEQ,
		CLM_TXN_HDR,
		CLM_TXN_AMT,
		AMOUNT_RETAINED_FLAG,
		CLAIM_PAYMENT_AUTHORISER,
		PAYMENT_AUTH_DATE,
		PAYMENT_AUTH_TIME,
		CLM_TXN_ASLOB,
		CLAIMTRANSACTIONFXRATE,
		TRANSACTIONICPFLAG,
		TRANSACTIONICP,
		accounting_period_key,
		source_key,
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
		PARTICIPANT,
		PAYMENTMETHOD,
		PAYMENTDELIVERYTYPE
)
SELECT 
		@transaction_date AS TRANSACTION_DATE,
		t.TRANSACTION_REF,
		t.DIRECT_MASTER_POLICY,
		t.CLAIM_MVMT_TYPE_2,
		t.AUTHORISATION_STATUS,
		t.FGU_AMOUNT,
		t.GGN_OUTSTANDING_TYPE,
		t.OS_STATUS,
		t.OUTSTANDING_PAYMENT,
		t.ORIG_ORIGINAL_CURRENCY,
		t.PAYEE,
		t.RI_ATTACHMENT_SEQUENCE,
		@day_be_id AS ENTRY_DATE_DAY,
		t.CLAIM_USER,
		-1 * t.MVMT_AMT AS MVMT_AMT,
		-1 * t.MVMT_AMT_USD AS MVMT_AMT_USD,
		-1 * t.TRAN_AMT AS TRAN_AMT,
		-1 * t.TRAN_AMT_USD AS TRAN_AMT_USD,
		t.CEDED_MASTER_POLICY,
		t.CLAIM_SECTION,
		@day_be_id AS PAYMENT_DAY,
		@day_be_id AS CLM_PAID_FROM_DAY,
		@day_be_id AS CLM_PAID_TO_DAY,
		@day_be_id AS REPORTING_DAY,
		@day_be_id AS POSTING_DAY,
		@day_be_id AS TRANSACTION_DATE_DAY,
		t.STATSHEADERSEQ,
		t.STATSSECTIONSEQ,
		t.CLM_TXN_HDR,
		t.CLM_TXN_AMT,
		t.AMOUNT_RETAINED_FLAG,
		t.CLAIM_PAYMENT_AUTHORISER,
		t.PAYMENT_AUTH_DATE,
		t.PAYMENT_AUTH_TIME,
		t.CLM_TXN_ASLOB,
		t.CLAIMTRANSACTIONFXRATE,
		t.TRANSACTIONICPFLAG,
		t.TRANSACTIONICP,
		@accounting_period_date_be_id AS accounting_period_key,
		t.source_key,
		t.reporting_currency_code_1,
		t.reporting_currency_code_2,
		t.reporting_currency_rate_1,
		t.reporting_currency_rate_2,
		t.MBU,
		t.L01,
		t.L02,
		t.L03,
		t.L04,
		t.L05,
		t.L06,
		t.L07,
		t.L08,
		t.L09,
		t.L10,
		t.GD1,
		t.GD8,
		t.override_currency_flag,
		a.reversal_edw_audit_number COLLATE Latin1_General_CI_AI AS audit_number,
		GETDATE() AS insert_datetime,
		t.PARTICIPANT ,
		t.PAYMENTMETHOD,
		t.PAYMENTDELIVERYTYPE
FROM	EDW_PREPROD.edw2.tds_direct_claim t WITH (NOLOCK)
		INNER JOIN EDW_PREPROD.cognos.audit_numbers a		ON a.source_key = t.source_key
												          AND t.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
		INNER JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.be_id=t.accounting_period_key
		LEFT JOIN  EDW_PREPROD.edw2.tds_direct_claim et WITH (NOLOCK)
		                           ON et.source_key = t.source_key
								   AND et.audit_number = '-'+ t.audit_number
WHERE
		  t.source_key = @source_key
		  AND a.fact_type = 'claim'
		  AND a.create_reversal_in_TDS = 1
		  AND a.is_reversal_of != 0		
		  AND a.is_current =1
		  AND et.audit_number IS NULL
UNION 
	--corrections
	SELECT 
		@transaction_date AS TRANSACTION_DATE,
		t.TRANSACTION_REF,
		t.DIRECT_MASTER_POLICY,
		t.CLAIM_MVMT_TYPE_2,
		t.AUTHORISATION_STATUS,
		t.FGU_AMOUNT,
		t.GGN_OUTSTANDING_TYPE,
		t.OS_STATUS,
		t.OUTSTANDING_PAYMENT,
		t.ORIG_ORIGINAL_CURRENCY,
		t.PAYEE,
		t.RI_ATTACHMENT_SEQUENCE,
		@day_be_id AS ENTRY_DATE_DAY,
		t.CLAIM_USER,
		t.MVMT_AMT AS MVMT_AMT,
		(t.MVMT_AMT * ex.ExchangeRate) AS MVMT_AMT_USD,
		t.TRAN_AMT AS TRAN_AMT,
		(t.TRAN_AMT * ex.ExchangeRate) AS TRAN_AMT_USD,
		t.CEDED_MASTER_POLICY,
		t.CLAIM_SECTION,
		@day_be_id AS PAYMENT_DAY,
		@day_be_id AS CLM_PAID_FROM_DAY,
		@day_be_id AS CLM_PAID_TO_DAY,
		@day_be_id AS REPORTING_DAY,
		@day_be_id AS POSTING_DAY,
		@day_be_id AS TRANSACTION_DATE_DAY,
		t.STATSHEADERSEQ,
		t.STATSSECTIONSEQ,
		t.CLM_TXN_HDR,
		t.CLM_TXN_AMT,
		t.AMOUNT_RETAINED_FLAG,
		t.CLAIM_PAYMENT_AUTHORISER,
		t.PAYMENT_AUTH_DATE,
		t.PAYMENT_AUTH_TIME,
		t.CLM_TXN_ASLOB,
		t.CLAIMTRANSACTIONFXRATE,
		t.TRANSACTIONICPFLAG,
		t.TRANSACTIONICP,
		@accounting_period_date_be_id AS accounting_period_key,
		t.source_key,
		t.reporting_currency_code_1,
		t.reporting_currency_code_2,
		t.reporting_currency_rate_1,
		t.reporting_currency_rate_2,
		t.MBU,
		t.L01,
		t.L02,
		t.L03,
		t.L04,
		t.L05,
		t.L06,
		t.L07,
		t.L08,
		t.L09,
		t.L10,
		t.GD1,
		t.GD8,
		t.override_currency_flag,
		a.edw_audit_number COLLATE Latin1_General_CI_AI AS audit_number,
		GETDATE() AS insert_datetime,
		t.PARTICIPANT,
		t.PAYMENTMETHOD,
		t.PAYMENTDELIVERYTYPE
FROM	EDW_PREPROD.edw2.tds_direct_claim t WITH (NOLOCK)
		INNER JOIN EDW_PREPROD.cognos.audit_numbers a		ON a.source_key = t.source_key
												          AND t.audit_number = REPLACE(a.reversal_edw_audit_number,'-', '')
        INNER JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.be_id=t.accounting_period_key
		LEFT JOIN EDW_PREPROD.cognos.att_orig_curr cy ON cy.old_be_id = t.ORIG_ORIGINAL_CURRENCY AND cy.end_date ='9999-12-31'
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = cy.orig_curr_cd COLLATE DATABASE_DEFAULT AND
																			ex.JoinMonth = @accounting_period_code
		LEFT JOIN EDW_PREPROD.edw2.tds_direct_claim et WITH (NOLOCK)
								   ON et.source_key = t.source_key
								   AND et.audit_number = a.edw_audit_number
WHERE
		  t.source_key = @source_key
		  AND a.fact_type = 'claim'
		  AND a.create_reversal_in_TDS = 1
		  AND a.is_reversal_of != 0		
		  AND a.is_current =1
		  AND et.audit_number IS NULL
																						 ;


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