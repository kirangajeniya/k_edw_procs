-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_LOB_CA


CREATE PROCEDURE ca.[usp_load_MIS_LOB_CA]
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
    FROM    ca.MIS_LOB_CA t
            INNER JOIN ca.STG_MIS_LOB_CA s ON s.MOA_ENTITY_REFERENCE = t.MOA_ENTITY_REFERENCE

    INSERT  INTO ca.MIS_LOB_CA
            ( MOA_GID ,
              MOA_POLICY_LOB_CA ,
              MOA_PRD_CPP_LOB_CA ,
              MOA_ENTITY_TYPE ,
              MOA_ADD_ENTITY_TYPE ,
              MOA_MOD_ENTITY_TYPE ,
              MOA_DEL_ENTITY_TYPE ,
              MOA_ENTITY_REFERENCE ,
              MOA_FK_COLUMN_NAME ,
              MOA_FK_COLUMN_VALUE ,
              MOA_ADD_ENTITY_REFERENCE ,
              MOA_MOD_ENTITY_REFERENCE ,
              MOA_DEL_ENTITY_REFERENCE ,
              MOA_ENTITY_STATUS ,
              MOA_ENTITY_IS_LOCKED ,
              MOA_ID ,
              MOA_DATE_CREATED ,
              MOA_USER_CREATED ,
              MOA_DATE_MODIFIED ,
              MOA_USER_MODIFIED ,
              MOA_DATE_DELETED ,
              MOA_AUDIT_FLAG ,
              MOA_RISK_STATE ,
              MOA_RISK_STATE_STAT_CODE ,
              MOA_RISK_CITY_CODE ,
              MOA_PRODUCT_CODE ,
              MOA_LOB_CODE ,
              MOA_ANNUAL_PREMIUM ,
              MOA_TRANSACTION_PREMIUM ,
              MOA_WRITTEN_PREMIUM ,
              MOA_BALANCE_TO_MINIMUM ,
              MOA_DEPOSIT_PREMIUM ,
              MOA_FULL_TERM_PREMIUM ,
              MOA_TRANS_PREM_NOT_SUB_TO_AUD ,
              MOA_SELECTED_COVERAGE ,
              MOA_PRIMARY_STATE ,
              MOA_PRIMARY_STATE_CODE ,
              MOA_IS_FLEET ,
              MOA_IS_DEBIT_CREDIT ,
              MOA_IS_RATE_DEPT ,
              MOA_IS_COM_REDUCT ,
              MOA_IS_EXP_RATING ,
              MOA_AUDIT_FREQUENCY ,
              MOA_AUDIT_FREQUENCY_STAT_CODE ,
              MOA_DEPOSIT_PERCENTAGE ,
              MOA_OVERRIDE_DEPOSIT_PCT ,
              MOA_OVERRIDE_DEPOSIT_PREMIUM ,
              MOA_POLICY_TYPE ,
              MOA_HEADING_BLNK_COLL_COV ,
              MOA_AUTO_DEALER_COLLISION ,
              MOA_AUTO_DEALER_COLL_DED ,
              MOA_REPOSS_AUTO_COLLISION ,
              MOA_REPOSS_AUTO_COLL_DED ,
              MOA_AUTO_HELD_SRV_COLLISION ,
              MOA_AUTO_HELD_SRV_COLL_DED ,
              MOA_TERRORISM_COVERAGE_CODE ,
              MOA_RISK_TAX_CODE ,
              MOA_RISK_COUNTY_CODE ,
              MOA_HAZARD_GRADE ,
              MOA_OVERRIDE_HAZARD_GRADE ,
              MOA_COV_DISP_NAME ,
              MOA_HEADING_RATING_PLANS ,
              MOA_CAL_EXP_FTR ,
              MOA_COMPOSITE_RATING ,
              MOA_SCHEDULE_RATING_NOTE ,
              MOA_IS_AUDIT ,
              MOA_WAIVED_PREMIUM ,
              MOA_WAIVE_INDICATOR ,
              MOA_PREM_COM_RED_FACTOR ,
              MOA_COMMISSIONABLE_PREMIUM ,
              MOA_HEADING_COMP_RAT_PLANS ,
              MOA_EXP_FULL_TRM_PRM_EXCD ,
              MOA_RENEWAL_REWARDS ,
              MOA_ACCOUNT_CREDIT ,
              MOA_LIABILITY_TRANSITION_FTR ,
              MOA_PHYSICAL_DMGE_TRANS_FTR ,
              MOA_LIABILITY_ASSOC_GRP_FTR ,
              MOA_PHYS_DMG_ASSOC_GRP_FTR ,
              MOA_LOGGER_CREDIT_TYPE ,
              MOA_LOGGER_CREDIT_FACTOR ,
              MOA_LIABILITY_MISC_FTR ,
              MOA_LIABILITY_MISC_REASON ,
              MOA_PHYSICAL_DMGE_MISC_FTR ,
              MOA_PHYSICAL_DMGE_MISC_REASON ,
              MOA_VAL_COPIED ,
              MOA_VAL2_COPIED ,
              MOA_EXCD1_COPIED ,
              MOA_WAIVE_COLL_DEDUCTIBLE ,
              MOA_PRIOR_WAIVED_ADJUSTMENT ,
              MOA_HEADING_MANUAL_FTR ,
              MOA_LIABILITY_MANUAL_FTR ,
              MOA_PHYSICAL_DMGE_MANUAL_FTR ,
              MOA_PRI_ST_LOC_LIAB_CSL ,
              MOA_PRI_ST_LOC_LIAB_AL ,
              MOA_PRI_ST_LOC_LIAB_OTR_AL ,
              MOA_PRI_ST_LOC_LIAB_DED ,
              MOA_PRI_ST_VEH_LIAB_DED ,
              MOA_IS_COV_MANUALLY_RATED ,
              MOA_DRIVER_NAME_MI ,
              MOA_DRIVER_NAME_IL ,
              MOA_APPLY_MANUAL_FTR ,
              MOA_COMM_ANNUAL_PREMIUM ,
              MOA_COMM_FULL_TERM_PREM ,
              MOA_PRI_ST_VEH_LIAB_DED_TYPE ,
              MOA_IS_NEW_BUSINESS ,
              MOA_IS_PRI_ST_NO_SDL_RATE ,
              MOA_HEADING_BLNK_COLL_COV_BLK ,
              MOA_PRI_ST_LOC_LIAB_DED_TYPE ,
              MOA_IS_COV_PRORATED ,
              MOA_EXTENDTTCA12 ,
              MOA_FIRST_AUTO_NO ,
              MOA_HEADING_OPTIONAL_COV ,
              MOA_ENHANCED_COVERAGE ,
              MOA_ENHANCER_PLUS ,
              MOA_ERRORS_OMMISN_LIAB ,
              MOA_TIER_RATING ,
              MOA_HEADING_GENERAL_QUES ,
              MOA_ANS_GENERAL_QUES ,
              MOA_PRD_BA_LOB_CA ,
              MOA_SELECTED_COVERAGE_DISP ,
              MOA_C_CA_LIABILITY ,
              MOA_C_HEADING_CA_VEH_COV ,
              MOA_HEADING_LOB_ACT_ERROMM ,
              MOA_LOB_IS_AOL_LIABILITY ,
              MOA_HEAD_LOB_ACT_ERROMM_EXCLU ,
              MOA_LOB_TRUTH_EXCLUSION ,
              MOA_LOB_ODOMETER_EXCLUSION ,
              MOA_LOB_INSURANCE_AGENT_EXCLU ,
              MOA_EXL_DMG_RENT_PREM_COVER ,
              MOA_HEADING_LOC_LIAB_EXCL ,
              MOA_EXC_PRODS_WORK_PERFD ,
              MOA_EXCL_PERSNL_INJU_LIAB ,
              MOA_LOB_TITLE_EXCLUSION ,
              MOA_MA_ERROR_MSG ,
              MOA_VA_RULE97 ,
              MOA_PA_MVD_OPTION ,
              MOA_PA_ERR_MSG ,
              MOA_NAICS_CODE ,
              MOA_NAICS_DESCRIPTION
            )
            SELECT  MOA_GID ,
                    MOA_POLICY_LOB_CA ,
                    MOA_PRD_CPP_LOB_CA ,
                    MOA_ENTITY_TYPE ,
                    MOA_ADD_ENTITY_TYPE ,
                    MOA_MOD_ENTITY_TYPE ,
                    MOA_DEL_ENTITY_TYPE ,
                    MOA_ENTITY_REFERENCE ,
                    MOA_FK_COLUMN_NAME ,
                    MOA_FK_COLUMN_VALUE ,
                    MOA_ADD_ENTITY_REFERENCE ,
                    MOA_MOD_ENTITY_REFERENCE ,
                    MOA_DEL_ENTITY_REFERENCE ,
                    MOA_ENTITY_STATUS ,
                    MOA_ENTITY_IS_LOCKED ,
                    MOA_ID ,
                    MOA_DATE_CREATED ,
                    MOA_USER_CREATED ,
                    MOA_DATE_MODIFIED ,
                    MOA_USER_MODIFIED ,
                    MOA_DATE_DELETED ,
                    MOA_AUDIT_FLAG ,
                    MOA_RISK_STATE ,
                    MOA_RISK_STATE_STAT_CODE ,
                    MOA_RISK_CITY_CODE ,
                    MOA_PRODUCT_CODE ,
                    MOA_LOB_CODE ,
                    MOA_ANNUAL_PREMIUM ,
                    MOA_TRANSACTION_PREMIUM ,
                    MOA_WRITTEN_PREMIUM ,
                    MOA_BALANCE_TO_MINIMUM ,
                    MOA_DEPOSIT_PREMIUM ,
                    MOA_FULL_TERM_PREMIUM ,
                    MOA_TRANS_PREM_NOT_SUB_TO_AUD ,
                    MOA_SELECTED_COVERAGE ,
                    MOA_PRIMARY_STATE ,
                    MOA_PRIMARY_STATE_CODE ,
                    MOA_IS_FLEET ,
                    MOA_IS_DEBIT_CREDIT ,
                    MOA_IS_RATE_DEPT ,
                    MOA_IS_COM_REDUCT ,
                    MOA_IS_EXP_RATING ,
                    MOA_AUDIT_FREQUENCY ,
                    MOA_AUDIT_FREQUENCY_STAT_CODE ,
                    MOA_DEPOSIT_PERCENTAGE ,
                    MOA_OVERRIDE_DEPOSIT_PCT ,
                    MOA_OVERRIDE_DEPOSIT_PREMIUM ,
                    MOA_POLICY_TYPE ,
                    MOA_HEADING_BLNK_COLL_COV ,
                    MOA_AUTO_DEALER_COLLISION ,
                    MOA_AUTO_DEALER_COLL_DED ,
                    MOA_REPOSS_AUTO_COLLISION ,
                    MOA_REPOSS_AUTO_COLL_DED ,
                    MOA_AUTO_HELD_SRV_COLLISION ,
                    MOA_AUTO_HELD_SRV_COLL_DED ,
                    MOA_TERRORISM_COVERAGE_CODE ,
                    MOA_RISK_TAX_CODE ,
                    MOA_RISK_COUNTY_CODE ,
                    MOA_HAZARD_GRADE ,
                    MOA_OVERRIDE_HAZARD_GRADE ,
                    MOA_COV_DISP_NAME ,
                    MOA_HEADING_RATING_PLANS ,
                    MOA_CAL_EXP_FTR ,
                    MOA_COMPOSITE_RATING ,
                    MOA_SCHEDULE_RATING_NOTE ,
                    MOA_IS_AUDIT ,
                    MOA_WAIVED_PREMIUM ,
                    MOA_WAIVE_INDICATOR ,
                    MOA_PREM_COM_RED_FACTOR ,
                    MOA_COMMISSIONABLE_PREMIUM ,
                    MOA_HEADING_COMP_RAT_PLANS ,
                    MOA_EXP_FULL_TRM_PRM_EXCD ,
                    MOA_RENEWAL_REWARDS ,
                    MOA_ACCOUNT_CREDIT ,
                    MOA_LIABILITY_TRANSITION_FTR ,
                    MOA_PHYSICAL_DMGE_TRANS_FTR ,
                    MOA_LIABILITY_ASSOC_GRP_FTR ,
                    MOA_PHYS_DMG_ASSOC_GRP_FTR ,
                    MOA_LOGGER_CREDIT_TYPE ,
                    MOA_LOGGER_CREDIT_FACTOR ,
                    MOA_LIABILITY_MISC_FTR ,
                    MOA_LIABILITY_MISC_REASON ,
                    MOA_PHYSICAL_DMGE_MISC_FTR ,
                    MOA_PHYSICAL_DMGE_MISC_REASON ,
                    MOA_VAL_COPIED ,
                    MOA_VAL2_COPIED ,
                    MOA_EXCD1_COPIED ,
                    MOA_WAIVE_COLL_DEDUCTIBLE ,
                    MOA_PRIOR_WAIVED_ADJUSTMENT ,
                    MOA_HEADING_MANUAL_FTR ,
                    MOA_LIABILITY_MANUAL_FTR ,
                    MOA_PHYSICAL_DMGE_MANUAL_FTR ,
                    MOA_PRI_ST_LOC_LIAB_CSL ,
                    MOA_PRI_ST_LOC_LIAB_AL ,
                    MOA_PRI_ST_LOC_LIAB_OTR_AL ,
                    MOA_PRI_ST_LOC_LIAB_DED ,
                    MOA_PRI_ST_VEH_LIAB_DED ,
                    MOA_IS_COV_MANUALLY_RATED ,
                    MOA_DRIVER_NAME_MI ,
                    MOA_DRIVER_NAME_IL ,
                    MOA_APPLY_MANUAL_FTR ,
                    MOA_COMM_ANNUAL_PREMIUM ,
                    MOA_COMM_FULL_TERM_PREM ,
                    MOA_PRI_ST_VEH_LIAB_DED_TYPE ,
                    MOA_IS_NEW_BUSINESS ,
                    MOA_IS_PRI_ST_NO_SDL_RATE ,
                    MOA_HEADING_BLNK_COLL_COV_BLK ,
                    MOA_PRI_ST_LOC_LIAB_DED_TYPE ,
                    MOA_IS_COV_PRORATED ,
                    MOA_EXTENDTTCA12 ,
                    MOA_FIRST_AUTO_NO ,
                    MOA_HEADING_OPTIONAL_COV ,
                    MOA_ENHANCED_COVERAGE ,
                    MOA_ENHANCER_PLUS ,
                    MOA_ERRORS_OMMISN_LIAB ,
                    MOA_TIER_RATING ,
                    MOA_HEADING_GENERAL_QUES ,
                    MOA_ANS_GENERAL_QUES ,
                    MOA_PRD_BA_LOB_CA ,
                    MOA_SELECTED_COVERAGE_DISP ,
                    MOA_C_CA_LIABILITY ,
                    MOA_C_HEADING_CA_VEH_COV ,
                    MOA_HEADING_LOB_ACT_ERROMM ,
                    MOA_LOB_IS_AOL_LIABILITY ,
                    MOA_HEAD_LOB_ACT_ERROMM_EXCLU ,
                    MOA_LOB_TRUTH_EXCLUSION ,
                    MOA_LOB_ODOMETER_EXCLUSION ,
                    MOA_LOB_INSURANCE_AGENT_EXCLU ,
                    MOA_EXL_DMG_RENT_PREM_COVER ,
                    MOA_HEADING_LOC_LIAB_EXCL ,
                    MOA_EXC_PRODS_WORK_PERFD ,
                    MOA_EXCL_PERSNL_INJU_LIAB ,
                    MOA_LOB_TITLE_EXCLUSION ,
                    MOA_MA_ERROR_MSG ,
                    MOA_VA_RULE97 ,
                    MOA_PA_MVD_OPTION ,
                    MOA_PA_ERR_MSG ,
                    MOA_NAICS_CODE ,
                    MOA_NAICS_DESCRIPTION
            FROM    ca.STG_MIS_LOB_CA
				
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