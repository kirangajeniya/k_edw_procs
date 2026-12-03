-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_COVERAGES


CREATE PROCEDURE ca.[usp_load_MIS_COVERAGES]
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-06-29	Colin Daley			Adding to ETL Controller
	**
	******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF 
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

    DELETE  t
    FROM    ca.MIS_COVERAGES t
            INNER JOIN ca.STG_MIS_COVERAGES s ON s.MCO_POLICY_REFERENCE = t.MCO_POLICY_REFERENCE

    INSERT  INTO ca.MIS_COVERAGES
            ( MCO_POLICY_REFERENCE ,
              MCO_COVERAGE_PART_REFERENCE ,
              MCO_RISK_REFERENCE ,
              MCO_COVERAGE_REFERENCE ,
              MCO_CTI_COVERAGE_CODE ,
              MCO_UNIT_RISK_REFERENCE ,
              MCO_REVISION_NUMBER ,
              MCO_RATE_EFFECTIVE_DATE ,
              MCO_COVERAGE_TYPE ,
              MCO_COVERAGE_EFFECTIVE_DATE ,
              MCO_COVERAGE_EXPIRATION_DATE ,
              MCO_FULL_TERM_FACTOR ,
              MCO_TRANSACTION_FACTOR ,
              MCO_ANNUAL_PREMIUM ,
              MCO_FULL_TERM_PREMIUM ,
              MCO_TRANSACTION_PREMIUM ,
              MCO_OLD_ANNUAL_PREMIUM ,
              MCO_COVERAGE_MINIMUM_PREMIUM ,
              MCO_COVERAGE_RETAINED_PREMIUM ,
              MCO_COMMISSIONABLE_PREMIUM ,
              MCO_PREMIUM_STATUS ,
              MCO_ENDORSEMENT_STATUS ,
              MCO_POLICY_TYPE ,
              MCO_ANNUAL_STATEMENT_LINE ,
              MCO_SUB_LINE_OF_BUSINESS ,
              MCO_COVERAGE_FORM_CODE ,
              MCO_CLASS ,
              MCO_LINE_OF_BUSINESS ,
              MCO_BUREAU_COVERAGE_CODE ,
              MCO_RATING_ID ,
              MCO_STATE_EXCEPTION ,
              MCO_COVERAGE_STATE ,
              MCO_COVERAGE_TERRITORY ,
              MCO_EXPOSURE_UNIT ,
              MCO_EXPOSURE_BASE_INDICATOR ,
              MCO_EXPOSURE ,
              MCO_RATING_BASIS ,
              MCO_BASE_RATE ,
              MCO_LOSS_COST_MULTIPLIER ,
              MCO_INCREASED_LIMITS_FACTOR ,
              MCO_DEDUCTIBLE_FACTOR ,
              MCO_RATE_DEPARTURE ,
              MCO_EXPERIENCE_MODIFIER ,
              MCO_SCHEDULE_MODIFIER ,
              MCO_COMMISSION_FACTOR ,
              MCO_PACKAGE_MODIFICATION ,
              MCO_MISC_FACTOR_1 ,
              MCO_MISC_FACTOR_2 ,
              MCO_RATE_MODIFICATION_FACTOR ,
              MCO_FINAL_RATE ,
              MCO_TAX_CODE ,
              MCO_TAX_CODE_DESCRIPTION ,
              MCO_EXPENSE_MODIFIER ,
              MCO_IRPM ,
              MCO_DEDUCTIBLE_CODE_1 ,
              MCO_DEDUCTIBLE_AMOUNT_1 ,
              MCO_DEDUCTIBLE_CODE_2 ,
              MCO_DEDUCTIBLE_AMOUNT_2 ,
              MCO_DEDUCTIBLE_PERCENTAGE ,
              MCO_TIER ,
              MCO_CLASSIFICATION_DESCRIPTION ,
              MCO_COVERAGE_FORM ,
              MCO_PREVIOUS_OCCURRENCE ,
              MCO_FORM_NUMBER ,
              MCO_TERRORISM_ACCEPT_REJECT ,
              MCO_TERROR_COVERAGE_CODE ,
              MCO_LOCATION_NUMBER ,
              MCO_BUILDING_NUMBER ,
              MCO_POLICY_TYPE_DESCRIPTION ,
              MCO_OVERRIDE_PREMIUM_INDICATOR ,
              MCO_WAIVE_PREMIUM_INDICATOR ,
              MCO_MINIMUM_PREMIUM_INDICATOR ,
              MCO_PROGRAM_DESCRIPTION ,
              MCO_PROGRAM_CODE ,
              MCO_MISC_COVERAGE_CODE ,
              MCO_COVERAGE_ZIP ,
              MCO_TX_TRANSACTION_ID ,
              MCO_LIMITED_CODING ,
              MCO_REPORTING_EXPOSURE ,
              MCO_DEPOSIT_PREMIUM ,
              MCO_MISC_FACTOR_3 ,
              MCO_MISC_FACTOR_4 ,
              MCO_ADJUSTED_FACTOR ,
              MCO_EXCESS_ADJ_FACTOR ,
              MCO_FINAL_RATE_OVERRIDE ,
              MCO_SURCHARGE_FACTOR ,
              MCO_WIND_HAIL_DED_AMOUNT ,
              MCO_INITIAL_BASE_RATE ,
              MCO_WIND_PROT_CLASS ,
              MCO_WIND_PROT_FACTOR ,
              MCO_CALCULATED_FINAL_RATE ,
              MCO_TERROR_OPP_PREMIUM ,
              MCO_MISC_CR_DB_FACTOR ,
              MCO_RECAP_FACTOR ,
              MCO_COMP_GROUP ,
              MCO_INSURED_REVENUE ,
              MCO_RETROACTIVE_DATE ,
              MCO_HAZARD_CLASS ,
              MCO_RATING_PLAN ,
              MCO_MAJOR_PERIL_CODE ,
              MCO_CONSENT_TO_RATE ,
              MCO_SUB_CODE ,
              MCO_NYFTZ_INDICATOR ,
              MCO_NYFTZ_CLASS_CODE ,
              MCO_NYFTZ_CLASS_NUMBER ,
              MCO_NYFTZ_CLASS_DESCRIPTION ,
              MCO_BASE_PREMIUM ,
              MCO_TERRORISM_PREMIUM_OVERRIDE ,
              MCO_NON_ISO_PREM_CODE ,
              MCO_COVERAGE_PREMIUM_RATIO ,
              MCO_STATE_EXCEPTION_2 ,
              MCO_WAIVED_PREMIUM ,
              MCO_TIER_RATING_FACTOR ,
              MCO_DATE_CREATED ,
              MCO_DATE_MODIFIED ,
              MCO_COMPOSITE_RATING_CLASS ,
              MCO_STAT_COVERAGE_TYPE ,
              MCO_COMPOSITE_EST_EXPOSURE ,
              MCO_COMPOSITE_AUDIT_EXPOSURE
            )
            SELECT  MCO_POLICY_REFERENCE ,
                    MCO_COVERAGE_PART_REFERENCE ,
                    MCO_RISK_REFERENCE ,
                    MCO_COVERAGE_REFERENCE ,
                    MCO_CTI_COVERAGE_CODE ,
                    MCO_UNIT_RISK_REFERENCE ,
                    MCO_REVISION_NUMBER ,
                    MCO_RATE_EFFECTIVE_DATE ,
                    MCO_COVERAGE_TYPE ,
                    MCO_COVERAGE_EFFECTIVE_DATE ,
                    MCO_COVERAGE_EXPIRATION_DATE ,
                    MCO_FULL_TERM_FACTOR ,
                    MCO_TRANSACTION_FACTOR ,
                    MCO_ANNUAL_PREMIUM ,
                    MCO_FULL_TERM_PREMIUM ,
                    MCO_TRANSACTION_PREMIUM ,
                    MCO_OLD_ANNUAL_PREMIUM ,
                    MCO_COVERAGE_MINIMUM_PREMIUM ,
                    MCO_COVERAGE_RETAINED_PREMIUM ,
                    MCO_COMMISSIONABLE_PREMIUM ,
                    MCO_PREMIUM_STATUS ,
                    MCO_ENDORSEMENT_STATUS ,
                    MCO_POLICY_TYPE ,
                    MCO_ANNUAL_STATEMENT_LINE ,
                    MCO_SUB_LINE_OF_BUSINESS ,
                    MCO_COVERAGE_FORM_CODE ,
                    MCO_CLASS ,
                    MCO_LINE_OF_BUSINESS ,
                    MCO_BUREAU_COVERAGE_CODE ,
                    MCO_RATING_ID ,
                    MCO_STATE_EXCEPTION ,
                    MCO_COVERAGE_STATE ,
                    MCO_COVERAGE_TERRITORY ,
                    MCO_EXPOSURE_UNIT ,
                    MCO_EXPOSURE_BASE_INDICATOR ,
                    MCO_EXPOSURE ,
                    MCO_RATING_BASIS ,
                    MCO_BASE_RATE ,
                    MCO_LOSS_COST_MULTIPLIER ,
                    MCO_INCREASED_LIMITS_FACTOR ,
                    MCO_DEDUCTIBLE_FACTOR ,
                    MCO_RATE_DEPARTURE ,
                    MCO_EXPERIENCE_MODIFIER ,
                    MCO_SCHEDULE_MODIFIER ,
                    MCO_COMMISSION_FACTOR ,
                    MCO_PACKAGE_MODIFICATION ,
                    MCO_MISC_FACTOR_1 ,
                    MCO_MISC_FACTOR_2 ,
                    MCO_RATE_MODIFICATION_FACTOR ,
                    MCO_FINAL_RATE ,
                    MCO_TAX_CODE ,
                    MCO_TAX_CODE_DESCRIPTION ,
                    MCO_EXPENSE_MODIFIER ,
                    MCO_IRPM ,
                    MCO_DEDUCTIBLE_CODE_1 ,
                    MCO_DEDUCTIBLE_AMOUNT_1 ,
                    MCO_DEDUCTIBLE_CODE_2 ,
                    MCO_DEDUCTIBLE_AMOUNT_2 ,
                    MCO_DEDUCTIBLE_PERCENTAGE ,
                    MCO_TIER ,
                    MCO_CLASSIFICATION_DESCRIPTION ,
                    MCO_COVERAGE_FORM ,
                    MCO_PREVIOUS_OCCURRENCE ,
                    MCO_FORM_NUMBER ,
                    MCO_TERRORISM_ACCEPT_REJECT ,
                    MCO_TERROR_COVERAGE_CODE ,
                    MCO_LOCATION_NUMBER ,
                    MCO_BUILDING_NUMBER ,
                    MCO_POLICY_TYPE_DESCRIPTION ,
                    MCO_OVERRIDE_PREMIUM_INDICATOR ,
                    MCO_WAIVE_PREMIUM_INDICATOR ,
                    MCO_MINIMUM_PREMIUM_INDICATOR ,
                    MCO_PROGRAM_DESCRIPTION ,
                    MCO_PROGRAM_CODE ,
                    MCO_MISC_COVERAGE_CODE ,
                    MCO_COVERAGE_ZIP ,
                    MCO_TX_TRANSACTION_ID ,
                    MCO_LIMITED_CODING ,
                    MCO_REPORTING_EXPOSURE ,
                    MCO_DEPOSIT_PREMIUM ,
                    MCO_MISC_FACTOR_3 ,
                    MCO_MISC_FACTOR_4 ,
                    MCO_ADJUSTED_FACTOR ,
                    MCO_EXCESS_ADJ_FACTOR ,
                    MCO_FINAL_RATE_OVERRIDE ,
                    MCO_SURCHARGE_FACTOR ,
                    MCO_WIND_HAIL_DED_AMOUNT ,
                    MCO_INITIAL_BASE_RATE ,
                    MCO_WIND_PROT_CLASS ,
                    MCO_WIND_PROT_FACTOR ,
                    MCO_CALCULATED_FINAL_RATE ,
                    MCO_TERROR_OPP_PREMIUM ,
                    MCO_MISC_CR_DB_FACTOR ,
                    MCO_RECAP_FACTOR ,
                    MCO_COMP_GROUP ,
                    MCO_INSURED_REVENUE ,
                    MCO_RETROACTIVE_DATE ,
                    MCO_HAZARD_CLASS ,
                    MCO_RATING_PLAN ,
                    MCO_MAJOR_PERIL_CODE ,
                    MCO_CONSENT_TO_RATE ,
                    MCO_SUB_CODE ,
                    MCO_NYFTZ_INDICATOR ,
                    MCO_NYFTZ_CLASS_CODE ,
                    MCO_NYFTZ_CLASS_NUMBER ,
                    MCO_NYFTZ_CLASS_DESCRIPTION ,
                    MCO_BASE_PREMIUM ,
                    MCO_TERRORISM_PREMIUM_OVERRIDE ,
                    MCO_NON_ISO_PREM_CODE ,
                    MCO_COVERAGE_PREMIUM_RATIO ,
                    MCO_STATE_EXCEPTION_2 ,
                    MCO_WAIVED_PREMIUM ,
                    MCO_TIER_RATING_FACTOR ,
                    MCO_DATE_CREATED ,
                    MCO_DATE_MODIFIED ,
                    MCO_COMPOSITE_RATING_CLASS ,
                    MCO_STAT_COVERAGE_TYPE ,
                    MCO_COMPOSITE_EST_EXPOSURE ,
                    MCO_COMPOSITE_AUDIT_EXPOSURE
            FROM    ca.STG_MIS_COVERAGES	
	/*Gather info for etl_controller*/
	SET @vn_rows_processed = ROWCOUNT_BIG();
	SET @vn_last_processed_event_id = SCOPE_IDENTITY();
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM ETL.dbo.day
			WHERE today = 1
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
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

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

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			);
END CATCH; 