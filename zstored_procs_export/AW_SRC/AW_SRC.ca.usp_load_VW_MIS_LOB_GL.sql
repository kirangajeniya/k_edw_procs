-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_LOB_GL


CREATE PROCEDURE ca.usp_load_VW_MIS_LOB_GL
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	-- EDW-2363-coverall-gl-refresh-extract-components
	--COV-94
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
    FROM    ca.VW_MIS_LOB_GL t
            INNER JOIN ca.STG_VW_MIS_LOB_GL s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_LOB_GL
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
              AUDIT_FLAG ,
              DATE_DELETED ,
              RISK_STATE ,
              RISK_STATE_STAT_CODE ,
              RISK_CITY_CODE ,
              PRODUCT_CODE ,
              LOB_CODE ,
              ANNUAL_PREMIUM ,
              TRANSACTION_PREMIUM ,
              WRITTEN_PREMIUM ,
              BALANCE_TO_MINIMUM ,
              DEPOSIT_PREMIUM ,
              FULL_TERM_PREMIUM ,
              TRANS_PREM_NOT_SUB_TO_AUD ,
              POLICY_LOB_GL ,
              PRD_CPP_LOB_GL ,
              POLICY_TYPE_CODE ,
              COVERAGE_TYPE ,
              PRIMARY_STATE ,
              PRIMARY_STATE_CODE ,
              PREMISES_OPERATIONS ,
              OTHER_LIABILITY_CODE ,
              PROD_COMP_OP ,
              COVERAGE_PART_PRODS ,
              PROD_LIAB_CODE ,
              EMP_BENEFIT_LIAB ,
              LIAB_WITHDRAW_EXPE ,
              COVERAGE_PART_LPWE ,
              LIQUOR_COVERAGE ,
              COVERAGE_PART_LIQUOR ,
              POLLUTION_COVERAGE ,
              COVERAGE_PART_POLLUTION ,
              STOP_GAP_EMP_LIAB_COV ,
              ELECTRONIC_DATA_COV ,
              COVERAGE_PART_ELEC ,
              PRODUCT_WITHDRAWAL_LIAB ,
              OWNER_CONTRACTORS_LIAB ,
              PRINC_PROTEC_LIAB ,
              NEW_YORK_PROT_HIGH_LIAB ,
              RAILROAD_PROTEC_LIAB ,
              UNDERG_STORAGE_LIAB ,
              SPORTS_PARTICIPANTS_COV ,
              INJURY_LEAS_WORKERS_COV ,
              TERRORISM ,
              TERRORISM_STAT_CODE ,
              PACKAGE_POLICY ,
              IS_DEBIT_CREDIT ,
              IS_EXP_RATING ,
              IS_COM_REDUCT ,
              RISK_TAX_CODE ,
              RISK_COUNTY_CODE ,
              ATTORNEY_FEES ,
              COMPOSITE_RATING ,
              CALC_EXP_FACTORS ,
              IS_AUDIT ,
              AUDIT_FREQUENCY ,
              AUDIT_FREQUENCY_STAT_CODE ,
              DEPOSIT_PERCENTAGE ,
              OVERRIDE_DEPOSIT_PCT ,
              OVERRIDE_DEPOSIT_PREMIUM ,
              LOB_GL_RAT_PLANS_HEADING ,
              SCHEDULE_RATING_NOTE ,
              WAIVED_PREMIUM ,
              WAIVE_INDICATOR ,
              PREM_COM_RED_FACTOR ,
              COMMISSIONABLE_PREMIUM ,
              MISC_COVERAGE ,
              PRIOR_WAIVED_ADJUSTMENT ,
              IS_COV_MANUALLY_RATED ,
              APPLY_MANUAL_FTR ,
              HEADING_MANUAL_FTR ,
              MANUAL_FTR ,
              COMM_ANNUAL_PREMIUM ,
              COMM_FULL_TERM_PREM ,
              EBL_NOTE ,
              GL_POLICY_TYPE_DESC ,
              IS_COV_PRORATED ,
              OVERRIDE_PRODUCT_CODE ,
              DECLARATION_TITLE ,
              EDL_NOTE ,
              PREMISE_HAZARD_GRADE ,
              OVERRIDE_PREM_HAZARD_GRADE ,
              PRODUCTS_HAZARD_GRADE ,
              OVERRIDE_PROD_HAZARD_GRADE ,
              EXS_OVR_SCH_WRPUP_COV ,
              SELF_INSRD_RETAINTION ,
              SELF_INSRD_RETAINTION_AMT ,
              SIR_INDICATOR ,
              SIR_INDICATOR_CODE ,
              SPECIAL_OPTIONS ,
              IS_PKG_MOD_FTR ,
              CORP_ID_PROT_YN ,
              GL_NYFT ,
              C_PROGRAM_TYPE ,
              ASLOB ,
              C_LOSS_RATING ,
              C_LOSS_RATING_LABEL ,
              C_DMY_CHK_LOSS_RATING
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
                    AUDIT_FLAG ,
                    DATE_DELETED ,
                    RISK_STATE ,
                    RISK_STATE_STAT_CODE ,
                    RISK_CITY_CODE ,
                    PRODUCT_CODE ,
                    LOB_CODE ,
                    ANNUAL_PREMIUM ,
                    TRANSACTION_PREMIUM ,
                    WRITTEN_PREMIUM ,
                    BALANCE_TO_MINIMUM ,
                    DEPOSIT_PREMIUM ,
                    FULL_TERM_PREMIUM ,
                    TRANS_PREM_NOT_SUB_TO_AUD ,
                    POLICY_LOB_GL ,
                    PRD_CPP_LOB_GL ,
                    POLICY_TYPE_CODE ,
                    COVERAGE_TYPE ,
                    PRIMARY_STATE ,
                    PRIMARY_STATE_CODE ,
                    PREMISES_OPERATIONS ,
                    OTHER_LIABILITY_CODE ,
                    PROD_COMP_OP ,
                    COVERAGE_PART_PRODS ,
                    PROD_LIAB_CODE ,
                    EMP_BENEFIT_LIAB ,
                    LIAB_WITHDRAW_EXPE ,
                    COVERAGE_PART_LPWE ,
                    LIQUOR_COVERAGE ,
                    COVERAGE_PART_LIQUOR ,
                    POLLUTION_COVERAGE ,
                    COVERAGE_PART_POLLUTION ,
                    STOP_GAP_EMP_LIAB_COV ,
                    ELECTRONIC_DATA_COV ,
                    COVERAGE_PART_ELEC ,
                    PRODUCT_WITHDRAWAL_LIAB ,
                    OWNER_CONTRACTORS_LIAB ,
                    PRINC_PROTEC_LIAB ,
                    NEW_YORK_PROT_HIGH_LIAB ,
                    RAILROAD_PROTEC_LIAB ,
                    UNDERG_STORAGE_LIAB ,
                    SPORTS_PARTICIPANTS_COV ,
                    INJURY_LEAS_WORKERS_COV ,
                    TERRORISM ,
                    TERRORISM_STAT_CODE ,
                    PACKAGE_POLICY ,
                    IS_DEBIT_CREDIT ,
                    IS_EXP_RATING ,
                    IS_COM_REDUCT ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    ATTORNEY_FEES ,
                    COMPOSITE_RATING ,
                    CALC_EXP_FACTORS ,
                    IS_AUDIT ,
                    AUDIT_FREQUENCY ,
                    AUDIT_FREQUENCY_STAT_CODE ,
                    DEPOSIT_PERCENTAGE ,
                    OVERRIDE_DEPOSIT_PCT ,
                    OVERRIDE_DEPOSIT_PREMIUM ,
                    LOB_GL_RAT_PLANS_HEADING ,
                    SCHEDULE_RATING_NOTE ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    MISC_COVERAGE ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    IS_COV_MANUALLY_RATED ,
                    APPLY_MANUAL_FTR ,
                    HEADING_MANUAL_FTR ,
                    MANUAL_FTR ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    EBL_NOTE ,
                    GL_POLICY_TYPE_DESC ,
                    IS_COV_PRORATED ,
                    OVERRIDE_PRODUCT_CODE ,
                    DECLARATION_TITLE ,
                    EDL_NOTE ,
                    PREMISE_HAZARD_GRADE ,
                    OVERRIDE_PREM_HAZARD_GRADE ,
                    PRODUCTS_HAZARD_GRADE ,
                    OVERRIDE_PROD_HAZARD_GRADE ,
                    EXS_OVR_SCH_WRPUP_COV ,
                    SELF_INSRD_RETAINTION ,
                    SELF_INSRD_RETAINTION_AMT ,
                    SIR_INDICATOR ,
                    SIR_INDICATOR_CODE ,
                    SPECIAL_OPTIONS ,
                    IS_PKG_MOD_FTR ,
                    CORP_ID_PROT_YN ,
                    GL_NYFT ,
                    C_PROGRAM_TYPE ,
                    ASLOB ,
                    C_LOSS_RATING ,
                    C_LOSS_RATING_LABEL ,
                    C_DMY_CHK_LOSS_RATING
            FROM    ca.STG_VW_MIS_LOB_GL 	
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