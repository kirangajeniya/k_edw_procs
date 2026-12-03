-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_COV_CA_TOWING_AND_LABOR


CREATE PROCEDURE ca.usp_load_RT_MIS_COV_CA_TOWING_AND_LABOR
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
    FROM    ca.RT_MIS_COV_CA_TOWING_AND_LABOR t
            INNER JOIN ca.STG_RT_MIS_COV_CA_TOWING_AND_LABOR s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.RT_MIS_COV_CA_TOWING_AND_LABOR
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
              IS_SUB_TO_FULLY_EARN ,
              IS_SUB_TO_COMM_RED ,
              IS_SUB_TO_FULLY_CHARGE ,
              IS_SUB_TO_EXP_RATING ,
              IS_SUB_TO_SCHD_RATING ,
              IS_SUB_TO_IRPM_RATING ,
              COV_MINIMUM_PREMIUM ,
              COMM_RED_FACTOR ,
              EXPERIENCE_MOD_FACT ,
              SCHEDULE_MOD_FACT ,
              IRPM_FACT ,
              DATE_DELETED ,
              AUDIT_FLAG ,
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
              VEH_TOWING_AND_LABOR_COV ,
              LIMIT ,
              LOSS_COST ,
              LOSS_COST_MULTIPLIER ,
              CSP_SUBLINE_CODE ,
              STATE_EXCEPTION ,
              COVERAGE_CODE ,
              STAT_CODE ,
              PRICE_BRACKET ,
              STAT_TERRIOTORY ,
              EXPOSURE ,
              CLASSIFICATION_CODE ,
              DES ,
              RATING_FUNCTION ,
              SEQ ,
              ASLOB ,
              RATING_FORMULA ,
              VEH_AGE_GROUP_CODE ,
              VAL_PER_RATING_UNIT_CODE ,
              STAT_ZONE_RATING_CODE ,
              MANUAL_PREMIUM ,
              STAT_DEDUCTIBLE_AMOUNT ,
              TYPE_OF_COVERAGE ,
              SCHEDULE_MOD ,
              EXPERIENCE_MOD ,
              PRINT_COV_DESC ,
              PRINT_LIMITS_DESC ,
              IS_SUPPRESS_PRINT ,
              ZIP_CODE ,
              RISK_TAX_CODE ,
              RISK_COUNTY_CODE ,
              COV_DISP_NAME ,
              SYS_COMPANY_ANN_PREMIUM ,
              SYS_COMPANY_PREM_FORMULA ,
              SYS_COVERAGE_PREM_RATIO ,
              SYS_COMPOSITE_RATE ,
              SYS_ANNUAL_EXPOSURE ,
              SYS_AUDITED_EXPOSURE ,
              COMPOSITE_RATING_GROUP_NO ,
              SYS_START_DATE ,
              SYS_END_DATE ,
              SYS_IS_AUDITABLE ,
              SYS_IS_SPLIT_ON_AUDIT ,
              FARM_AUTO_FACTOR ,
              SYS_EXPOSURE_IS_UNITS ,
              SYS_PRORATA ,
              VEHICLE_TYPE_RATING_LCM ,
              FARM_SEASONAL_FTR ,
              WAIVED_PREMIUM ,
              WAIVE_INDICATOR ,
              PREM_COM_RED_FACTOR ,
              COMMISSIONABLE_PREMIUM ,
              PHYSICAL_DMGE_TRANS_FTR ,
              PHYS_DMG_ASSOC_GRP_FTR ,
              PHYSICAL_DMGE_MISC_FTR ,
              PHY_DMG_MISC_FACTOR ,
              RENEWAL_REWARDS_FACTOR ,
              ACCOUNT_CREDIT_FACTOR ,
              LOGGER_CREDIT_FACTOR ,
              PRIOR_WAIVED_ADJUSTMENT ,
              PHYSICAL_DMGE_MANUAL_FTR ,
              IS_COV_MANUALLY_RATED ,
              COMM_ANNUAL_PREMIUM ,
              COMM_FULL_TERM_PREM ,
              IS_COV_PRORATED ,
              STANDARD_FACTORS ,
              PREFERRED_FACTOR ,
              LIMIT_DEFAULT ,
              COVERAGE_INCLUDED ,
              EXTENDTTCA12 ,
              ANNL_PREM_PRIOR_SCH_EXP ,
              PERIOD_NUMBER ,
              COMP_RT_MANIPULATOR ,
              COMP_RT_UNT_TYP 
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
                    IS_SUB_TO_FULLY_EARN ,
                    IS_SUB_TO_COMM_RED ,
                    IS_SUB_TO_FULLY_CHARGE ,
                    IS_SUB_TO_EXP_RATING ,
                    IS_SUB_TO_SCHD_RATING ,
                    IS_SUB_TO_IRPM_RATING ,
                    COV_MINIMUM_PREMIUM ,
                    COMM_RED_FACTOR ,
                    EXPERIENCE_MOD_FACT ,
                    SCHEDULE_MOD_FACT ,
                    IRPM_FACT ,
                    DATE_DELETED ,
                    AUDIT_FLAG ,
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
                    VEH_TOWING_AND_LABOR_COV ,
                    LIMIT ,
                    LOSS_COST ,
                    LOSS_COST_MULTIPLIER ,
                    CSP_SUBLINE_CODE ,
                    STATE_EXCEPTION ,
                    COVERAGE_CODE ,
                    STAT_CODE ,
                    PRICE_BRACKET ,
                    STAT_TERRIOTORY ,
                    EXPOSURE ,
                    CLASSIFICATION_CODE ,
                    DES ,
                    RATING_FUNCTION ,
                    SEQ ,
                    ASLOB ,
                    RATING_FORMULA ,
                    VEH_AGE_GROUP_CODE ,
                    VAL_PER_RATING_UNIT_CODE ,
                    STAT_ZONE_RATING_CODE ,
                    MANUAL_PREMIUM ,
                    STAT_DEDUCTIBLE_AMOUNT ,
                    TYPE_OF_COVERAGE ,
                    SCHEDULE_MOD ,
                    EXPERIENCE_MOD ,
                    PRINT_COV_DESC ,
                    PRINT_LIMITS_DESC ,
                    IS_SUPPRESS_PRINT ,
                    ZIP_CODE ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    COV_DISP_NAME ,
                    SYS_COMPANY_ANN_PREMIUM ,
                    SYS_COMPANY_PREM_FORMULA ,
                    SYS_COVERAGE_PREM_RATIO ,
                    SYS_COMPOSITE_RATE ,
                    SYS_ANNUAL_EXPOSURE ,
                    SYS_AUDITED_EXPOSURE ,
                    COMPOSITE_RATING_GROUP_NO ,
                    SYS_START_DATE ,
                    SYS_END_DATE ,
                    SYS_IS_AUDITABLE ,
                    SYS_IS_SPLIT_ON_AUDIT ,
                    FARM_AUTO_FACTOR ,
                    SYS_EXPOSURE_IS_UNITS ,
                    SYS_PRORATA ,
                    VEHICLE_TYPE_RATING_LCM ,
                    FARM_SEASONAL_FTR ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    PHYSICAL_DMGE_TRANS_FTR ,
                    PHYS_DMG_ASSOC_GRP_FTR ,
                    PHYSICAL_DMGE_MISC_FTR ,
                    PHY_DMG_MISC_FACTOR ,
                    RENEWAL_REWARDS_FACTOR ,
                    ACCOUNT_CREDIT_FACTOR ,
                    LOGGER_CREDIT_FACTOR ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    PHYSICAL_DMGE_MANUAL_FTR ,
                    IS_COV_MANUALLY_RATED ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    IS_COV_PRORATED ,
                    STANDARD_FACTORS ,
                    PREFERRED_FACTOR ,
                    LIMIT_DEFAULT ,
                    COVERAGE_INCLUDED ,
                    EXTENDTTCA12 ,
                    ANNL_PREM_PRIOR_SCH_EXP ,
                    PERIOD_NUMBER ,
                    COMP_RT_MANIPULATOR ,
                    COMP_RT_UNT_TYP
            FROM    ca.STG_RT_MIS_COV_CA_TOWING_AND_LABOR
				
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
