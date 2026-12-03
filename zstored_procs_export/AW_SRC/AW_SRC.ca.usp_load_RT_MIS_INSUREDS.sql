-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_INSUREDS


CREATE PROCEDURE ca.[usp_load_RT_MIS_INSUREDS]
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

    BEGIN
        DELETE  t
        FROM    ca.RT_MIS_INSUREDS t
                INNER JOIN ca.STG_RT_MIS_INSUREDS s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_INSUREDS
                ( GID ,
                  ENTITY_TYPE ,
                  ADD_ENTITY_TYPE ,
                  MOD_ENTITY_TYPE ,
                  DEL_ENTITY_TYPE ,
                  ENTITY_REFERENCE ,
                  FK_COLUMN_NAME ,
                  FK_COLUMN_VALUE ,
                  ADD_ENTITY_REFERENCE ,
                  MOD_ENTITY_REFERENCE ,
                  DEL_ENTITY_REFERENCE ,
                  ENTITY_STATUS ,
                  ENTITY_IS_LOCKED ,
                  ID ,
                  DATE_CREATED ,
                  USER_CREATED ,
                  DATE_MODIFIED ,
                  USER_MODIFIED ,
                  DATE_DELETED ,
                  AUDIT_FLAG ,
                  POLICY_INSURED ,
                  POLICY_EXTENDED_INSURED ,
                  NAME_TYPE ,
                  NAME_TYPE_STAT_CODE ,
                  FIRST_NAME ,
                  MIDDLE_NAME ,
                  SURNAME ,
                  BUSINESS_NAME ,
                  INSURED_TYPE ,
                  INSURED_TYPE_DESCRIPTION ,
                  INSURED_TYPE_CODE ,
                  BUSINESS_DESCRIPTION ,
                  SIC_CODE ,
                  NAICS_CODE ,
                  DOING_BUSINESS_AS ,
                  STATE_OF_INCORPORATION ,
                  YEARS_OF_OPERATION ,
                  SEARCH_KEY_WORDS ,
                  ACCOUNT_NUMBER ,
                  DB_NUMBER ,
                  CREATE_SHELL_ACCOUNT ,
                  SLA_NUMBER ,
                  SHOW_SLA_NUMBER ,
                  IS_CHARITABLE_ORG ,
                  FEIN ,
                  SOCIAL_SECURITY_NUMBER ,
                  ENTITY_NUMBER ,
                  SEQ_NUMBER ,
                  NOB_ERROR ,
                  NOB_REFERRAL ,
                  DESCRIPTION_OF_OPERATIONS ,
                  IS_DEREGULATED ,
                  IND_RISK_SITUATION ,
                  MASTER_RECORD_GID ,
                  NO_OF_EMPLOYEES ,
                  INSRD_POL_FOR_SP_BS_EXTS ,
                  INSRD_PRO_LOSS_CLM_EXTS ,
                  ADD_EXTENDED_NAME ,
                  EXTENDED_NAME ,
                  ELP_LEASING_TYPE ,
                  AW_SUBMISSION_AW_SUB_INS ,
                  C_OVERRIDE_MAIL_ADD ,
                  C_SEC_NAICS_CODE ,
                  ELP_LEASING_TYPE_FLAG ,
                  LABOR_PEO_POLICY_NUM ,
                  ENTITY_VIEW_MODE ,
                  FEIN_PHONE_REQUIRED ,
                  INSURED_BRIDGE_REQUEST_ID ,
                  INSURED_DETAILS_HEADING ,
                  INSURED_PROGRAM_CODE ,
                  INSURED_PROGRAM_NAME ,
                  INSURED_SEARCH_COMPLETE ,
                  INS_MARKET_GROUP_DESC ,
                  INS_MARKET_SEG_CODE ,
                  IS_LOCKED_LONGER ,
                  MATCHING_ACCOUNTS ,
                  MATCHING_ACC_POPULATED ,
                  QUOTE_NUMBER ,
                  RC_FAILURE_CANCEL ,
                  RETRIEVE_QUOTE_NUMBER ,
                  INSURED_MIC_VERSION ,
                  COVERAGE_EFFECTIVE_DATE ,
                  IS_RC_EXECUTED ,
                  IS_HIDDEN ,
                  IS_READ_ONLY ,
                  IS_BOOTSTRAP ,
                  IS_SPECIAL_EVENTS ,
                  DISPLAY_MATCHING_POPUP ,
                  INS_PREFIX ,
                  INS_PREFIX_CODE ,
                  INS_SUFFIX_CODE ,
                  INS_SUFFIX ,
                  INS_GENDER ,
                  INS_DOB ,
                  INS_MARITAL_STATUS ,
                  INS_MARITAL_CODE ,
                  RELATIONSHIP_TO_INSURED ,
                  TASK_ENTITY_REFRENCE ,
                  SCORE_PROCESSED_DATE ,
                  SCORE ,
                  ORDER_CREDIT_SCORE ,
                  SCORE_STATUS
                )
                SELECT  GID ,
                        ENTITY_TYPE ,
                        ADD_ENTITY_TYPE ,
                        MOD_ENTITY_TYPE ,
                        DEL_ENTITY_TYPE ,
                        ENTITY_REFERENCE ,
                        FK_COLUMN_NAME ,
                        FK_COLUMN_VALUE ,
                        ADD_ENTITY_REFERENCE ,
                        MOD_ENTITY_REFERENCE ,
                        DEL_ENTITY_REFERENCE ,
                        ENTITY_STATUS ,
                        ENTITY_IS_LOCKED ,
                        ID ,
                        DATE_CREATED ,
                        USER_CREATED ,
                        DATE_MODIFIED ,
                        USER_MODIFIED ,
                        DATE_DELETED ,
                        AUDIT_FLAG ,
                        POLICY_INSURED ,
                        POLICY_EXTENDED_INSURED ,
                        NAME_TYPE ,
                        NAME_TYPE_STAT_CODE ,
                        FIRST_NAME ,
                        MIDDLE_NAME ,
                        SURNAME ,
                        BUSINESS_NAME ,
                        INSURED_TYPE ,
                        INSURED_TYPE_DESCRIPTION ,
                        INSURED_TYPE_CODE ,
                        BUSINESS_DESCRIPTION ,
                        SIC_CODE ,
                        NAICS_CODE ,
                        DOING_BUSINESS_AS ,
                        STATE_OF_INCORPORATION ,
                        YEARS_OF_OPERATION ,
                        SEARCH_KEY_WORDS ,
                        ACCOUNT_NUMBER ,
                        DB_NUMBER ,
                        CREATE_SHELL_ACCOUNT ,
                        SLA_NUMBER ,
                        SHOW_SLA_NUMBER ,
                        IS_CHARITABLE_ORG ,
                        FEIN ,
                        SOCIAL_SECURITY_NUMBER ,
                        ENTITY_NUMBER ,
                        SEQ_NUMBER ,
                        NOB_ERROR ,
                        NOB_REFERRAL ,
                        DESCRIPTION_OF_OPERATIONS ,
                        IS_DEREGULATED ,
                        IND_RISK_SITUATION ,
                        MASTER_RECORD_GID ,
                        NO_OF_EMPLOYEES ,
                        INSRD_POL_FOR_SP_BS_EXTS ,
                        INSRD_PRO_LOSS_CLM_EXTS ,
                        ADD_EXTENDED_NAME ,
                        EXTENDED_NAME ,
                        ELP_LEASING_TYPE ,
                        AW_SUBMISSION_AW_SUB_INS ,
                        C_OVERRIDE_MAIL_ADD ,
                        C_SEC_NAICS_CODE ,
                        ELP_LEASING_TYPE_FLAG ,
                        LABOR_PEO_POLICY_NUM ,
                        ENTITY_VIEW_MODE ,
                        FEIN_PHONE_REQUIRED ,
                        INSURED_BRIDGE_REQUEST_ID ,
                        INSURED_DETAILS_HEADING ,
                        INSURED_PROGRAM_CODE ,
                        INSURED_PROGRAM_NAME ,
                        INSURED_SEARCH_COMPLETE ,
                        INS_MARKET_GROUP_DESC ,
                        INS_MARKET_SEG_CODE ,
                        IS_LOCKED_LONGER ,
                        MATCHING_ACCOUNTS ,
                        MATCHING_ACC_POPULATED ,
                        QUOTE_NUMBER ,
                        RC_FAILURE_CANCEL ,
                        RETRIEVE_QUOTE_NUMBER ,
                        INSURED_MIC_VERSION ,
                        COVERAGE_EFFECTIVE_DATE ,
                        IS_RC_EXECUTED ,
                        IS_HIDDEN ,
                        IS_READ_ONLY ,
                        IS_BOOTSTRAP ,
                        IS_SPECIAL_EVENTS ,
                        DISPLAY_MATCHING_POPUP ,
                        INS_PREFIX ,
                        INS_PREFIX_CODE ,
                        INS_SUFFIX_CODE ,
                        INS_SUFFIX ,
                        INS_GENDER ,
                        INS_DOB ,
                        INS_MARITAL_STATUS ,
                        INS_MARITAL_CODE ,
                        RELATIONSHIP_TO_INSURED ,
                        TASK_ENTITY_REFRENCE ,
                        SCORE_PROCESSED_DATE ,
                        SCORE ,
                        ORDER_CREDIT_SCORE ,
                        SCORE_STATUS
                FROM    ca.STG_RT_MIS_INSUREDS

    END
		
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
