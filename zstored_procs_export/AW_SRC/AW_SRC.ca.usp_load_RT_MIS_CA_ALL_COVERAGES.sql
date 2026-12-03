-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_CA_ALL_COVERAGES


CREATE PROCEDURE ca.[usp_load_RT_MIS_CA_ALL_COVERAGES]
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
        FROM    ca.RT_MIS_CA_ALL_COVERAGES t
                INNER JOIN ca.STG_RT_MIS_CA_ALL_COVERAGES s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_CA_ALL_COVERAGES
                ( SYS_PRORATA ,
                  TYPE_OF_COVERAGE ,
                  ORIGINAL_COST_NEW_FACTOR ,
                  STATED_AMNT_BASIS_FACT ,
                  NON_OWNED_RISK_TYPE ,
                  RISK_TYPE ,
                  FARM_AUTO ,
                  MEDICAL_EXPENSES ,
                  FUNERAL_EXPENSES ,
                  ESSENTIAL_SERVICES ,
                  WORK_LOSS ,
                  ADD_ESSENTIAL_SERVICES ,
                  DEATH_BENEFIT ,
                  OTHER_AGGREGATE_LIMIT ,
                  IS_ENDORSED ,
                  IS_POWER_UNIT_COVERED ,
                  FORM ,
                  PREMIUM_INCLUDED ,
                  LIABILITY_MANUAL_FACTOR ,
                  PHYS_DAM_MANUAL_FACTOR ,
                  DELIVERY ,
                  INSURANCE_AGENT_EXCLU ,
                  IS_AOL_LIABILITY ,
                  LOCATION_NO ,
                  WRITTEN_PREMIUM ,
                  DEDUCTIBLE ,
                  NUM_SPOUSE_RELATIVE ,
                  IS_AGG_BAL_MIN_LIAB ,
                  SELECTED_COVERAGE ,
                  TYPE_OF_MOBILE_HOME ,
                  IS_SUB_TO_FULLY_EARN ,
                  PRINT_LIMITS_DESC ,
                  BENEFIT_PERIOD ,
                  TOTAL_MEDICAL_EXPENSES ,
                  TOTAL_AGGREGATE_AMOUNT ,
                  TOT_WKLY_MAX_WORK_LOSS ,
                  AGGREGATE_LIMIT ,
                  FUNERAL_BENEFIT_LIMIT ,
                  COV_DISP_NAME ,
                  COV_DISP_NAME_ACTUAL ,
                  SYS_COMPANY_ANN_PREMIUM ,
                  DISPLAY_INTEREST ,
                  SYS_START_DATE ,
                  INS_LESSOR ,
                  PREMIUM_TYPE ,
                  COMP_RT_UNT_TYP ,
                  [DES] ,
                  ADDITIONAL_COVERAGE_REF_NO ,
                  TRANSACTION_PREMIUM ,
                  BI_EACH_PERSON_LIMIT ,
                  SCHEDULE_MOD ,
                  EXPERIENCE_MOD ,
                  NUM_PROP_EXEC_OFFICER ,
                  DEDUCTIBLE_FACTOR ,
                  IS_BLANKET_LIAB_COV ,
                  VALUATION_METHOD ,
                  ADD_MONTHLY_WORK_LOSS ,
                  WEEKLY ,
                  TOT_AGG_INCOME_BENEFIT ,
                  SPEC_PERILS_DEDUCT ,
                  DISP_PRIORITY ,
                  SPE_UNIT_DEDUCTIBLE ,
                  TITLE_EXCLUSION ,
                  RATING_FUNCTION ,
                  VEHICLE_NO ,
                  COVERAGE_CODE ,
                  TRANS_PREM_NOT_SUB_TO_AUD ,
                  LIMIT ,
                  DEDUCTIBLE_DESC ,
                  MED_EXPENSE_BENIFITS ,
                  DETAILED_CLASS ,
                  COMM_RED_FACTOR ,
                  REHABILITATION_EXPENSES ,
                  PER_DAY ,
                  TOT_AGG_ESS_SVC_BENEFIT ,
                  EXCESS_PIP ,
                  RISK_CITY_CODE ,
                  RISK_COUNTY_CODE ,
                  RISK_TAX_CODE ,
                  SYS_COMPANY_PREM_FORMULA ,
                  ADDITIONAL_COVERAGE_REF_ID ,
                  FARM_SEASONAL_USE ,
                  MANUAL_PREMIUM ,
                  L_GID ,
                  TRUTH_EXCLUSION ,
                  ANNUAL_PREMIUM ,
                  SUB_COVERAGE ,
                  NON_OWNED_COVERAGE_TYPE ,
                  IS_PARTNER_LIAB_COV ,
                  IS_VOLUNTEER_LIAB_COV ,
                  USAGE_RADIUS ,
                  IS_CONTENTS_COV ,
                  SUB_CLASS ,
                  AUTOMOBILE_JUNK_DEALER ,
                  DEDUCTIBLE_COVERAGE ,
                  INCR_WAGELOSS_MONTH_LIMIT ,
                  MAX_PREMIUM_LIAB_LOC_NUM ,
                  IS_SUB_TO_SCHD_RATING ,
                  COMP_RT_MANIPULATOR ,
                  SYS_PRORATA_1 ,
                  FK_COLUMN_VALUE ,
                  GID ,
                  FULL_TERM_PREMIUM ,
                  BI_EACH_OCC_LIMIT ,
                  IS_PROP_EXEC_OFF_SELECTED ,
                  RENTAL_BASIS ,
                  STATED_AMOUNT ,
                  USED_TO_TRANSPORT_EMPLOYEES ,
                  OWNED_BY_NAME_INSURED ,
                  PRINT_COV_DESC ,
                  IS_SUPPRESS_PRINT ,
                  TOT_WKLY_MAX_ESS_SERVCS ,
                  OTHER_EXPOSURE ,
                  MEDICAL_BENEFIT_LIMIT ,
                  FRF_FILING_REASON ,
                  SEC_DISP_PRIORITY ,
                  SYS_END_DATE ,
                  MISC_COV_DESCRIPTION ,
                  EXL_DMG_RENT_PREM_COV ,
                  ODOMETER_EXCLUSION ,
                  PROD_WRK_PERFD_AGG_LT ,
                  DB_TABLE_NAME ,
                  SEQ ,
                  ENTITY_REFERENCE ,
                  VEHICLE_TYPE_RATING ,
                  VEHICLE_SPECIAL_TYPE ,
                  SPECIALITY_USE ,
                  IS_FLEET ,
                  COLLISION_TYPE ,
                  MAXIMUM_LIMIT ,
                  ADD_LIM_COM_ME_EX_WO_LO ,
                  DATE_DELETED ,
                  IS_MODIFIED_ON_ENDT ,
                  ID ,
                  OLD_ANNUAL_PREMIUM ,
                  COVERAGE ,
                  RATING_FORMULA ,
                  FK_COLUMN_NAME ,
                  RISK_STATE ,
                  PROPERTY_DAM_LIMIT ,
                  IS_SUB_TO_EXP_RATING ,
                  PASSEN_HAZARD_EXCL ,
                  HIRED_AUTO_TYPE ,
                  VEHICLE_SIZE ,
                  ZONE_RATED ,
                  LEASE_RENT_CONCERN ,
                  IS_SUB_TO_COMM_RED ,
                  SURVIVORS_LOSS ,
                  EXT_MEDICAL_EXP_LIMIT ,
                  MED_EXPENSE_BENFT ,
                  AUDIT_FLAG ,
                  COMPOSITE_RATING_GROUP_NO ,
                  SEASONAL_USE ,
                  SUSPENSION_PERMITTED
                )
                SELECT  SYS_PRORATA ,
                        TYPE_OF_COVERAGE ,
                        ORIGINAL_COST_NEW_FACTOR ,
                        STATED_AMNT_BASIS_FACT ,
                        NON_OWNED_RISK_TYPE ,
                        RISK_TYPE ,
                        FARM_AUTO ,
                        MEDICAL_EXPENSES ,
                        FUNERAL_EXPENSES ,
                        ESSENTIAL_SERVICES ,
                        WORK_LOSS ,
                        ADD_ESSENTIAL_SERVICES ,
                        DEATH_BENEFIT ,
                        OTHER_AGGREGATE_LIMIT ,
                        IS_ENDORSED ,
                        IS_POWER_UNIT_COVERED ,
                        FORM ,
                        PREMIUM_INCLUDED ,
                        LIABILITY_MANUAL_FACTOR ,
                        PHYS_DAM_MANUAL_FACTOR ,
                        DELIVERY ,
                        INSURANCE_AGENT_EXCLU ,
                        IS_AOL_LIABILITY ,
                        LOCATION_NO ,
                        WRITTEN_PREMIUM ,
                        DEDUCTIBLE ,
                        NUM_SPOUSE_RELATIVE ,
                        IS_AGG_BAL_MIN_LIAB ,
                        SELECTED_COVERAGE ,
                        TYPE_OF_MOBILE_HOME ,
                        IS_SUB_TO_FULLY_EARN ,
                        PRINT_LIMITS_DESC ,
                        BENEFIT_PERIOD ,
                        TOTAL_MEDICAL_EXPENSES ,
                        TOTAL_AGGREGATE_AMOUNT ,
                        TOT_WKLY_MAX_WORK_LOSS ,
                        AGGREGATE_LIMIT ,
                        FUNERAL_BENEFIT_LIMIT ,
                        COV_DISP_NAME ,
                        COV_DISP_NAME_ACTUAL ,
                        SYS_COMPANY_ANN_PREMIUM ,
                        DISPLAY_INTEREST ,
                        SYS_START_DATE ,
                        INS_LESSOR ,
                        PREMIUM_TYPE ,
                        COMP_RT_UNT_TYP ,
                        [DES] ,
                        ADDITIONAL_COVERAGE_REF_NO ,
                        TRANSACTION_PREMIUM ,
                        BI_EACH_PERSON_LIMIT ,
                        SCHEDULE_MOD ,
                        EXPERIENCE_MOD ,
                        NUM_PROP_EXEC_OFFICER ,
                        DEDUCTIBLE_FACTOR ,
                        IS_BLANKET_LIAB_COV ,
                        VALUATION_METHOD ,
                        ADD_MONTHLY_WORK_LOSS ,
                        WEEKLY ,
                        TOT_AGG_INCOME_BENEFIT ,
                        SPEC_PERILS_DEDUCT ,
                        DISP_PRIORITY ,
                        SPE_UNIT_DEDUCTIBLE ,
                        TITLE_EXCLUSION ,
                        RATING_FUNCTION ,
                        VEHICLE_NO ,
                        COVERAGE_CODE ,
                        TRANS_PREM_NOT_SUB_TO_AUD ,
                        LIMIT ,
                        DEDUCTIBLE_DESC ,
                        MED_EXPENSE_BENIFITS ,
                        DETAILED_CLASS ,
                        COMM_RED_FACTOR ,
                        REHABILITATION_EXPENSES ,
                        PER_DAY ,
                        TOT_AGG_ESS_SVC_BENEFIT ,
                        EXCESS_PIP ,
                        RISK_CITY_CODE ,
                        RISK_COUNTY_CODE ,
                        RISK_TAX_CODE ,
                        SYS_COMPANY_PREM_FORMULA ,
                        ADDITIONAL_COVERAGE_REF_ID ,
                        FARM_SEASONAL_USE ,
                        MANUAL_PREMIUM ,
                        L_GID ,
                        TRUTH_EXCLUSION ,
                        ANNUAL_PREMIUM ,
                        SUB_COVERAGE ,
                        NON_OWNED_COVERAGE_TYPE ,
                        IS_PARTNER_LIAB_COV ,
                        IS_VOLUNTEER_LIAB_COV ,
                        USAGE_RADIUS ,
                        IS_CONTENTS_COV ,
                        SUB_CLASS ,
                        AUTOMOBILE_JUNK_DEALER ,
                        DEDUCTIBLE_COVERAGE ,
                        INCR_WAGELOSS_MONTH_LIMIT ,
                        MAX_PREMIUM_LIAB_LOC_NUM ,
                        IS_SUB_TO_SCHD_RATING ,
                        COMP_RT_MANIPULATOR ,
                        SYS_PRORATA_1 ,
                        FK_COLUMN_VALUE ,
                        GID ,
                        FULL_TERM_PREMIUM ,
                        BI_EACH_OCC_LIMIT ,
                        IS_PROP_EXEC_OFF_SELECTED ,
                        RENTAL_BASIS ,
                        STATED_AMOUNT ,
                        USED_TO_TRANSPORT_EMPLOYEES ,
                        OWNED_BY_NAME_INSURED ,
                        PRINT_COV_DESC ,
                        IS_SUPPRESS_PRINT ,
                        TOT_WKLY_MAX_ESS_SERVCS ,
                        OTHER_EXPOSURE ,
                        MEDICAL_BENEFIT_LIMIT ,
                        FRF_FILING_REASON ,
                        SEC_DISP_PRIORITY ,
                        SYS_END_DATE ,
                        MISC_COV_DESCRIPTION ,
                        EXL_DMG_RENT_PREM_COV ,
                        ODOMETER_EXCLUSION ,
                        PROD_WRK_PERFD_AGG_LT ,
                        DB_TABLE_NAME ,
                        SEQ ,
                        ENTITY_REFERENCE ,
                        VEHICLE_TYPE_RATING ,
                        VEHICLE_SPECIAL_TYPE ,
                        SPECIALITY_USE ,
                        IS_FLEET ,
                        COLLISION_TYPE ,
                        MAXIMUM_LIMIT ,
                        ADD_LIM_COM_ME_EX_WO_LO ,
                        DATE_DELETED ,
                        IS_MODIFIED_ON_ENDT ,
                        ID ,
                        OLD_ANNUAL_PREMIUM ,
                        COVERAGE ,
                        RATING_FORMULA ,
                        FK_COLUMN_NAME ,
                        RISK_STATE ,
                        PROPERTY_DAM_LIMIT ,
                        IS_SUB_TO_EXP_RATING ,
                        PASSEN_HAZARD_EXCL ,
                        HIRED_AUTO_TYPE ,
                        VEHICLE_SIZE ,
                        ZONE_RATED ,
                        LEASE_RENT_CONCERN ,
                        IS_SUB_TO_COMM_RED ,
                        SURVIVORS_LOSS ,
                        EXT_MEDICAL_EXP_LIMIT ,
                        MED_EXPENSE_BENFT ,
                        AUDIT_FLAG ,
                        COMPOSITE_RATING_GROUP_NO ,
                        SEASONAL_USE ,
                        SUSPENSION_PERMITTED
                FROM    ca.STG_RT_MIS_CA_ALL_COVERAGES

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
