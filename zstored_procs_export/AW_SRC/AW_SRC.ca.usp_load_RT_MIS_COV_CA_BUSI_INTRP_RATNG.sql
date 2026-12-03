-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_COV_CA_BUSI_INTRP_RATNG


CREATE PROCEDURE ca.usp_load_RT_MIS_COV_CA_BUSI_INTRP_RATNG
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
    FROM    ca.RT_MIS_COV_CA_BUSI_INTRP_RATNG t
            INNER JOIN ca.STG_RT_MIS_COV_CA_BUSI_INTRP_RATNG s ON s.GID = t.GID

    INSERT  INTO ca.RT_MIS_COV_CA_BUSI_INTRP_RATNG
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
              RISK_STATE ,
              RISK_STATE_STAT_CODE ,
              RISK_CITY_CODE ,
              RISK_TAX_CODE ,
              RISK_COUNTY_CODE ,
              PRODUCT_CODE ,
              LOB_CODE ,
              ANNUAL_PREMIUM ,
              TRANSACTION_PREMIUM ,
              WRITTEN_PREMIUM ,
              BALANCE_TO_MINIMUM ,
              DEPOSIT_PREMIUM ,
              FULL_TERM_PREMIUM ,
              TRANS_PREM_NOT_SUB_TO_AUD ,
              WAIVED_PREMIUM ,
              PRIOR_WAIVED_ADJUSTMENT ,
              WAIVE_INDICATOR ,
              IS_COV_MANUALLY_RATED ,
              PREM_COM_RED_FACTOR ,
              COMMISSIONABLE_PREMIUM ,
              COMM_ANNUAL_PREMIUM ,
              COMM_FULL_TERM_PREM ,
              DATE_DELETED ,
              IS_SUB_TO_FULLY_EARN ,
              IS_SUB_TO_COMM_RED ,
              IS_SUB_TO_FULLY_CHARGE ,
              IS_SUB_TO_EXP_RATING ,
              IS_SUB_TO_SCHD_RATING ,
              IS_SUB_TO_IRPM_RATING ,
              IS_COV_PRORATED ,
              COV_MINIMUM_PREMIUM ,
              COMM_RED_FACTOR ,
              EXPERIENCE_MOD_FACT ,
              SCHEDULE_MOD_FACT ,
              IRPM_FACT ,
              SYS_START_DATE ,
              SYS_END_DATE ,
              SYS_IS_AUDITABLE ,
              SYS_IS_SPLIT_ON_AUDIT ,
              BUSINS_INTRP_RATNG_DETAIL ,
              STAT_TERRI_CODE ,
              CSP_SUBLINE_CODE ,
              EX_BI_ADCOV_FTR ,
              BI_COV_WAITP_FTR ,
              STAT_DED_AMOUNT ,
              LIAB_DED_CODE ,
              STATE_EXCEP ,
              LIMIT_CODE ,
              AGG_LIMIT_FTR ,
              LIMIT_IDENTIFR ,
              ASLOB ,
              TYPE_OF_COVERAGE ,
              ANNL_PREM_PRIOR_SCH_EXP ,
              EXPERIENCE_MOD ,
              DES ,
              STANDARD_FACTORS ,
              IS_SUPPRESS_PRINT ,
              PREFERRED_FACTOR ,
              PRINT_LIMITS_DESC ,
              RATING_FUNCTION ,
              SEQ_NUMBER ,
              COVERAGE_CODE ,
              RATING_FORMULA ,
              PRINT_COV_DESC ,
              COV_DISP_NAME ,
              SCHEDULE_MOD ,
              SEQ ,
              MANUAL_PREMIUM ,
              CLASSIFICATION_CODE ,
              RISK_TYPE ,
              NAME_UK ,
              LOSS_COST_MULTIPLIER ,
              LOSS_COST ,
              INSU_EXPOSRE_FTR ,
              LIMITS_IDENTIFIER ,
              EXPOSURE ,
              AGG_LIMIT_INDICATOR ,
              STATE_EXCEPTION ,
              STAT_TERRIOTORY ,
              LIAB_DEDUCTIBLE_CODE ,
              STAT_DEDUCTIBLE_AMOUNT ,
              STAT_ZONE_RATING_CODE ,
              OPT ,
              OPT_ID ,
              LIMIT_OF_INSURENCE ,
              SUB_COVERAGE ,
              COVD_CAUSE_OF_LOSS ,
              BUSI_INRPT_NO_OF_DAYS_CODE ,
              BUSI_INRP_OTC_COV_CODE ,
              BUSI_INRP_COLL_CODE_B ,
              BUSI_INRP_COLL_CODE ,
              BUSI_INRP_OTC_COV_CODE_B ,
              BI_OPT_B_EXPOSURE ,
              BI_OPT_A_EXPOSURE ,
              BUSI_INTRP_EXPOSURE_CODE ,
              PHYSICAL_DMGE_MANUAL_FTR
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
                    RISK_STATE ,
                    RISK_STATE_STAT_CODE ,
                    RISK_CITY_CODE ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    PRODUCT_CODE ,
                    LOB_CODE ,
                    ANNUAL_PREMIUM ,
                    TRANSACTION_PREMIUM ,
                    WRITTEN_PREMIUM ,
                    BALANCE_TO_MINIMUM ,
                    DEPOSIT_PREMIUM ,
                    FULL_TERM_PREMIUM ,
                    TRANS_PREM_NOT_SUB_TO_AUD ,
                    WAIVED_PREMIUM ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    WAIVE_INDICATOR ,
                    IS_COV_MANUALLY_RATED ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    DATE_DELETED ,
                    IS_SUB_TO_FULLY_EARN ,
                    IS_SUB_TO_COMM_RED ,
                    IS_SUB_TO_FULLY_CHARGE ,
                    IS_SUB_TO_EXP_RATING ,
                    IS_SUB_TO_SCHD_RATING ,
                    IS_SUB_TO_IRPM_RATING ,
                    IS_COV_PRORATED ,
                    COV_MINIMUM_PREMIUM ,
                    COMM_RED_FACTOR ,
                    EXPERIENCE_MOD_FACT ,
                    SCHEDULE_MOD_FACT ,
                    IRPM_FACT ,
                    SYS_START_DATE ,
                    SYS_END_DATE ,
                    SYS_IS_AUDITABLE ,
                    SYS_IS_SPLIT_ON_AUDIT ,
                    BUSINS_INTRP_RATNG_DETAIL ,
                    STAT_TERRI_CODE ,
                    CSP_SUBLINE_CODE ,
                    EX_BI_ADCOV_FTR ,
                    BI_COV_WAITP_FTR ,
                    STAT_DED_AMOUNT ,
                    LIAB_DED_CODE ,
                    STATE_EXCEP ,
                    LIMIT_CODE ,
                    AGG_LIMIT_FTR ,
                    LIMIT_IDENTIFR ,
                    ASLOB ,
                    TYPE_OF_COVERAGE ,
                    ANNL_PREM_PRIOR_SCH_EXP ,
                    EXPERIENCE_MOD ,
                    DES ,
                    STANDARD_FACTORS ,
                    IS_SUPPRESS_PRINT ,
                    PREFERRED_FACTOR ,
                    PRINT_LIMITS_DESC ,
                    RATING_FUNCTION ,
                    SEQ_NUMBER ,
                    COVERAGE_CODE ,
                    RATING_FORMULA ,
                    PRINT_COV_DESC ,
                    COV_DISP_NAME ,
                    SCHEDULE_MOD ,
                    SEQ ,
                    MANUAL_PREMIUM ,
                    CLASSIFICATION_CODE ,
                    RISK_TYPE ,
                    NAME_UK ,
                    LOSS_COST_MULTIPLIER ,
                    LOSS_COST ,
                    INSU_EXPOSRE_FTR ,
                    LIMITS_IDENTIFIER ,
                    EXPOSURE ,
                    AGG_LIMIT_INDICATOR ,
                    STATE_EXCEPTION ,
                    STAT_TERRIOTORY ,
                    LIAB_DEDUCTIBLE_CODE ,
                    STAT_DEDUCTIBLE_AMOUNT ,
                    STAT_ZONE_RATING_CODE ,
                    OPT ,
                    OPT_ID ,
                    LIMIT_OF_INSURENCE ,
                    SUB_COVERAGE ,
                    COVD_CAUSE_OF_LOSS ,
                    BUSI_INRPT_NO_OF_DAYS_CODE ,
                    BUSI_INRP_OTC_COV_CODE ,
                    BUSI_INRP_COLL_CODE_B ,
                    BUSI_INRP_COLL_CODE ,
                    BUSI_INRP_OTC_COV_CODE_B ,
                    BI_OPT_B_EXPOSURE ,
                    BI_OPT_A_EXPOSURE ,
                    BUSI_INTRP_EXPOSURE_CODE ,
                    PHYSICAL_DMGE_MANUAL_FTR
            FROM    ca.STG_RT_MIS_COV_CA_BUSI_INTRP_RATNG
				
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