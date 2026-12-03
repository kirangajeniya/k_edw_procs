-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_COV_GL_CLASS_RATING


CREATE PROCEDURE [ca].[usp_load_VW_MIS_COV_GL_CLASS_RATING]
AS	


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
    FROM    ca.VW_MIS_COV_GL_CLASS_RATING t
            INNER JOIN ca.STG_VW_MIS_COV_GL_CLASS_RATING s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_COV_GL_CLASS_RATING
            ( [GID]
      ,[ENTITY_TYPE]
      ,[ADD_ENTITY_TYPE]
      ,[MOD_ENTITY_TYPE]
      ,[DEL_ENTITY_TYPE]
      ,[ENTITY_REFERENCE]
      ,[FK_COLUMN_NAME]
      ,[FK_COLUMN_VALUE]
      ,[ADD_ENTITY_REFERENCE]
      ,[MOD_ENTITY_REFERENCE]
      ,[DEL_ENTITY_REFERENCE]
      ,[ENTITY_STATUS]
      ,[ENTITY_IS_LOCKED]
      ,[ID]
      ,[DATE_CREATED]
      ,[USER_CREATED]
      ,[DATE_MODIFIED]
      ,[USER_MODIFIED]
      ,[IS_SUB_TO_FULLY_EARN]
      ,[IS_SUB_TO_COMM_RED]
      ,[IS_SUB_TO_FULLY_CHARGE]
      ,[IS_SUB_TO_EXP_RATING]
      ,[IS_SUB_TO_SCHD_RATING]
      ,[IS_SUB_TO_IRPM_RATING]
      ,[COV_MINIMUM_PREMIUM]
      ,[COMM_RED_FACTOR]
      ,[EXPERIENCE_MOD_FACT]
      ,[SCHEDULE_MOD_FACT]
      ,[IRPM_FACT]
      ,[DATE_DELETED]
      ,[AUDIT_FLAG]
      ,[RISK_STATE]
      ,[RISK_STATE_STAT_CODE]
      ,[RISK_CITY_CODE]
      ,[PRODUCT_CODE]
      ,[LOB_CODE]
      ,[ANNUAL_PREMIUM]
      ,[TRANSACTION_PREMIUM]
      ,[WRITTEN_PREMIUM]
      ,[BALANCE_TO_MINIMUM]
      ,[DEPOSIT_PREMIUM]
      ,[FULL_TERM_PREMIUM]
      ,[TRANS_PREM_NOT_SUB_TO_AUD]
      ,[GL_CLASS_RATING_DETAILS]
      ,[COVERAGE]
      ,[SUBLINE]
      ,[SUBLINE_CODE]
      ,[CLASS_CODE]
      ,[TERRITORY]
      ,[TERRITORY_STAT_CODE]
      ,[MOLD_COVERAGE_CODE]
      ,[INC_LMT_TBL_ASSIGNMENT]
      ,[LC_CC_16292_CONST_OP_OWN]
      ,[ELP_FAC_CC_40014_CONST_OP]
      ,[ELP_CC_40013]
      ,[LOSS_COST]
      ,[WEIGHT_RATIO]
      ,[WEIGHT_CLASS_LOST_COST]
      ,[LOSS_COST_MULTIPLIER]
      ,[RATE_DEPARTURE_FACT]
      ,[COV_A_PROD_WDRWL_EXP_F]
      ,[COV_B_PROD_WDRWL_LIAB_F]
      ,[LMT_PROD_WITHDRW_FACT]
      ,[COMP_RATE_DEVIATION]
      ,[CLAIMS_MADE_FTR]
      ,[BASE_RATE]
      ,[COVERAGE_CHANGES_FACT]
      ,[IMD_RELF_INC_LMT_FACT]
      ,[DAMAG_PRMS_RNT_LI_FACT]
      ,[MED_EXPENSE_INC_LMT_FACT]
      ,[INC_LMT_CSL_FACTOR]
      ,[INC_LMT_BI_FACTOR]
      ,[INC_LMT_PD_FACTOR]
      ,[S_MIN_PRE_INC_LMT_CSL_FACT]
      ,[SP_MIN_PRE_INC_LMT_BI_FACT]
      ,[SP_MIN_PRE_INC_LMT_PD_FACT]
      ,[DED_BI_FACTOR]
      ,[DED_PD_FACTOR]
      ,[DED_BI_PD_FACTOR]
      ,[SPT_LMT_CONV_BI_FACT]
      ,[SPT_LMT_CONV_PD_FACT]
      ,[SPT_LMT_CONV_CONST_FACT]
      ,[INC_LMT_LESS_DED_FACT]
      ,[S_MIN_PREM_I_LMT_LESS_DED]
      ,[WT_CLASS_INC_LIM_FACT]
      ,[PKG_MOD_FACT]
      ,[RATING_ID]
      ,[EXPENCE_MOD_FACT]
      ,[RATING_MOD_FACT]
      ,[RATING_MOD_FACT_CODE]
      ,[COMM_REDUCTION_FACT]
      ,[RECAP_FACT]
      ,[MANUAL_FACT]
      ,[MISC_CR_DBT]
      ,[PARTICIPATION_PERCENT_FACT]
      ,[ADJ_BASE_RATE]
      ,[EXPOSURE]
      ,[EXP_RATES_PER_FACT]
      ,[RATING_EXP]
      ,[EXPOSURE_CODE]
      ,[EMP_EXT_COV_FACT]
      ,[CLS_BL_MIN_PREMIUM]
      ,[CLS_MIN_PREMIUM]
      ,[RATING_DETAILS_UK]
      ,[COVERAGE_CODE]
      ,[DES]
      ,[RATING_FUNCTION]
      ,[SEQ]
      ,[RATING_FORMULA]
      ,[INC_LIMIT_FACTOR]
      ,[DEDUCTIBLE_FACTOR]
      ,[ISO_ELP_PER_APP_TO_WK_LC]
      ,[ADJ_BASE_MANUAL_RATE]
      ,[MANUAL_PREMIUM]
      ,[ADJ_BASE_RATE_FORMULA]
      ,[RATING_EXPOSURE_FORMULA]
      ,[RISK_TAX_CODE]
      ,[RISK_COUNTY_CODE]
      ,[EXCESS_ADJ_BR]
      ,[MAN_PREM]
      ,[COVERAGE_PART]
      ,[SYS_COMPANY_ANN_PREMIUM]
      ,[SYS_COMPANY_PREM_FORMULA]
      ,[SYS_COVERAGE_PREM_RATIO]
      ,[SYS_COMPOSITE_RATE]
      ,[SYS_ANNUAL_EXPOSURE]
      ,[SYS_AUDITED_EXPOSURE]
      ,[COMPOSITE_RATING_GROUP_NO]
      ,[TYPE_OF_COVERAGE]
      ,[SYS_START_DATE]
      ,[SYS_END_DATE]
      ,[SYS_EXPOSURE_IS_UNITS]
      ,[SYS_PRORATA]
      ,[SYS_IS_AUDITABLE]
      ,[SYS_IS_SPLIT_ON_AUDIT]
      ,[ESTIMATED_EXPOSURE]
      ,[FINAL_RATE]
      ,[WAIVED_PREMIUM]
      ,[WAIVE_INDICATOR]
      ,[PREM_COM_RED_FACTOR]
      ,[COMMISSIONABLE_PREMIUM]
      ,[LICENS_PEST_APP_OFFSET]
      ,[COMP_RATING_GROUP_NAME]
      ,[RRPL_FACTOR_FORMULA]
      ,[LC_ELP_OVERRIDE]
      ,[BASE_RATE_FORMULA]
      ,[PRIOR_WAIVED_ADJUSTMENT]
      ,[LOSS_COST_FORMULA]
      ,[PKG_MOD_FACT_FORMULA]
      ,[CLS_RAT_CONSOLIDT_FORMULA]
      ,[IS_COV_MANUALLY_RATED]
      ,[OVERRIDE_MANUAL_FTR]
      ,[MANUAL_FTR]
      ,[COMM_ANNUAL_PREMIUM]
      ,[COMM_FULL_TERM_PREM]
      ,[LCADD_FCTR]
      ,[DISP_INC_LMT_TBL_ASSIGN]
      ,[DEFENSE_COSTS_FACTOR]
      ,[ALAE_FACTOR]
      ,[LOSS_COST_OVERRIDE]
      ,[CLASS_RATING_KEY_WORD]
      ,[CLASS_RATING_LOC_INFO]
      ,[IS_COV_PRORATED]
      ,[LEAD_EXCLUSION_FTR]
      ,[ASBESTOS_EXCLUSION_FTR]
      ,[FIRE_DAMAGE_FACTOR]
      ,[CLASS_HIGHER_FIRE_PREMIUM]
      ,[CLS_HGHR_FIRE_PRE_FORMULA]
      ,[DEV_DEDUCT_PREMIUM_CREDIT]
      ,[ADDNL_LOSS_COST]
      ,[HIGHR_FIRE_FINAL_RATE]
      ,[IS_SUBLINE_A_RATED]
      ,[CLASS_RATING_ASLOB]
      ,[FINAL_RATE_BASED]
      ,[FINAL_BASE_RATE]
      ,[IS_LIMIT_VALID]
      ,[COMP_RT_MANIPULATOR]
      ,[COMP_RT_UNT_TYP]
      ,[C_EXP_LOSS_BASE_LMT]
      ,[C_ILF_OCC_SIR]
      ,[C_EXP_LOSS_ILF_OCC_SIR]
      ,[C_ILF_LIMIT_35]
      ,[C_EXP_LOSS_ILF_25]
      ,[IS_AUDITABLE]
      ,[GL_UA_RATING_DETAILS]
      ,[OWNER_AND_OPER_FACT]
      ,[USAGE_FACTOR]
      ,[PRI_PLACE_OF_OPER_FACT]
      ,[IS_AUDIT_EXPO_PRORATED]
      ,[AUDIT_AP]
      ,[ADJ_RNDNG_DIFF]
      ,[RATING_CALC_TYPE]
      ,[OVRIDDEN_RATING_FORMULA]
      ,[RND_EST_EXPOSURE]
      ,[RND_AUD_EXPOSURE]
      ,[TRANS_PREM_RNDNG_DIFF]
      ,[ANN_PREM_RNDNG_DIFF]
      ,[CRD_DEF_LMT_MULTIPLIER]
      ,[SOR_TABLE_ASSING]
      ,[SOR_CLASS_MIN_REL_FTR]
      ,[SOR_CLASS_MAX_REL_FTR]
      ,[SOR_EXPOSURE_REL_FTR]
      ,[SOR_RELATIVITY_FTR]
      ,[SOR_RELTVTY_FTR_OVRD]
      ,[GL_CYB_LEDL_RTG_DTLS]
      ,[ENDORSEMENT]
      ,[CYBER_INC_HZD_FTR]
      ,[LOSS_EDL_HZD_FTR]
      ,[HAZARD_GRADE_CYBER]
      ,[HAZARD_GRADE_EDL]
      ,[BASE_ANNUAL_PREMIUM]
      ,[SYS_CUR_ANN_PREM]
      ,[SYS_CUR_TRANS_PREM]
      ,[SYS_CUR_WRIT_PREM]
      ,[SYS_CUR_TP_NOT_SUB_TO_AUD]
      ,[SYS_CUR_RATE_OF_EX]
      ,[CURRENCY_CODE]
      ,[COV_CUR_DEPOSIT_PREM]
      ,[COV_CUR_COMM_PREM]
      ,[COV_CUR_ANN_PREM]
      ,[COV_CUR_TRANS_PREM]
      ,[COV_CUR_WRIT_PREM]
      ,[COV_CUR_TP_NOT_SUB_TO_AUD]
      ,[COV_CUR_RATE_OF_EX]
      ,[COV_EX_RATE_DATE]
            )
            SELECT [GID]
				  ,[ENTITY_TYPE]
				  ,[ADD_ENTITY_TYPE]
				  ,[MOD_ENTITY_TYPE]
				  ,[DEL_ENTITY_TYPE]
				  ,[ENTITY_REFERENCE]
				  ,[FK_COLUMN_NAME]
				  ,[FK_COLUMN_VALUE]
				  ,[ADD_ENTITY_REFERENCE]
				  ,[MOD_ENTITY_REFERENCE]
				  ,[DEL_ENTITY_REFERENCE]
				  ,[ENTITY_STATUS]
				  ,[ENTITY_IS_LOCKED]
				  ,[ID]
				  ,[DATE_CREATED]
				  ,[USER_CREATED]
				  ,[DATE_MODIFIED]
				  ,[USER_MODIFIED]
				  ,[IS_SUB_TO_FULLY_EARN]
				  ,[IS_SUB_TO_COMM_RED]
				  ,[IS_SUB_TO_FULLY_CHARGE]
				  ,[IS_SUB_TO_EXP_RATING]
				  ,[IS_SUB_TO_SCHD_RATING]
				  ,[IS_SUB_TO_IRPM_RATING]
				  ,[COV_MINIMUM_PREMIUM]
				  ,[COMM_RED_FACTOR]
				  ,[EXPERIENCE_MOD_FACT]
				  ,[SCHEDULE_MOD_FACT]
				  ,[IRPM_FACT]
				  ,[DATE_DELETED]
				  ,[AUDIT_FLAG]
				  ,[RISK_STATE]
				  ,[RISK_STATE_STAT_CODE]
				  ,[RISK_CITY_CODE]
				  ,[PRODUCT_CODE]
				  ,[LOB_CODE]
				  ,[ANNUAL_PREMIUM]
				  ,[TRANSACTION_PREMIUM]
				  ,[WRITTEN_PREMIUM]
				  ,[BALANCE_TO_MINIMUM]
				  ,[DEPOSIT_PREMIUM]
				  ,[FULL_TERM_PREMIUM]
				  ,[TRANS_PREM_NOT_SUB_TO_AUD]
				  ,[GL_CLASS_RATING_DETAILS]
				  ,[COVERAGE]
				  ,[SUBLINE]
				  ,[SUBLINE_CODE]
				  ,[CLASS_CODE]
				  ,[TERRITORY]
				  ,[TERRITORY_STAT_CODE]
				  ,[MOLD_COVERAGE_CODE]
				  ,[INC_LMT_TBL_ASSIGNMENT]
				  ,[LC_CC_16292_CONST_OP_OWN]
				  ,[ELP_FAC_CC_40014_CONST_OP]
				  ,[ELP_CC_40013]
				  ,[LOSS_COST]
				  ,[WEIGHT_RATIO]
				  ,[WEIGHT_CLASS_LOST_COST]
				  ,[LOSS_COST_MULTIPLIER]
				  ,[RATE_DEPARTURE_FACT]
				  ,[COV_A_PROD_WDRWL_EXP_F]
				  ,[COV_B_PROD_WDRWL_LIAB_F]
				  ,[LMT_PROD_WITHDRW_FACT]
				  ,[COMP_RATE_DEVIATION]
				  ,[CLAIMS_MADE_FTR]
				  ,[BASE_RATE]
				  ,[COVERAGE_CHANGES_FACT]
				  ,[IMD_RELF_INC_LMT_FACT]
				  ,[DAMAG_PRMS_RNT_LI_FACT]
				  ,[MED_EXPENSE_INC_LMT_FACT]
				  ,[INC_LMT_CSL_FACTOR]
				  ,[INC_LMT_BI_FACTOR]
				  ,[INC_LMT_PD_FACTOR]
				  ,[S_MIN_PRE_INC_LMT_CSL_FACT]
				  ,[SP_MIN_PRE_INC_LMT_BI_FACT]
				  ,[SP_MIN_PRE_INC_LMT_PD_FACT]
				  ,[DED_BI_FACTOR]
				  ,[DED_PD_FACTOR]
				  ,[DED_BI_PD_FACTOR]
				  ,[SPT_LMT_CONV_BI_FACT]
				  ,[SPT_LMT_CONV_PD_FACT]
				  ,[SPT_LMT_CONV_CONST_FACT]
				  ,[INC_LMT_LESS_DED_FACT]
				  ,[S_MIN_PREM_I_LMT_LESS_DED]
				  ,[WT_CLASS_INC_LIM_FACT]
				  ,[PKG_MOD_FACT]
				  ,[RATING_ID]
				  ,[EXPENCE_MOD_FACT]
				  ,[RATING_MOD_FACT]
				  ,[RATING_MOD_FACT_CODE]
				  ,[COMM_REDUCTION_FACT]
				  ,[RECAP_FACT]
				  ,[MANUAL_FACT]
				  ,[MISC_CR_DBT]
				  ,[PARTICIPATION_PERCENT_FACT]
				  ,[ADJ_BASE_RATE]
				  ,[EXPOSURE]
				  ,[EXP_RATES_PER_FACT]
				  ,[RATING_EXP]
				  ,[EXPOSURE_CODE]
				  ,[EMP_EXT_COV_FACT]
				  ,[CLS_BL_MIN_PREMIUM]
				  ,[CLS_MIN_PREMIUM]
				  ,[RATING_DETAILS_UK]
				  ,[COVERAGE_CODE]
				  ,[DES]
				  ,[RATING_FUNCTION]
				  ,[SEQ]
				  ,[RATING_FORMULA]
				  ,[INC_LIMIT_FACTOR]
				  ,[DEDUCTIBLE_FACTOR]
				  ,[ISO_ELP_PER_APP_TO_WK_LC]
				  ,[ADJ_BASE_MANUAL_RATE]
				  ,[MANUAL_PREMIUM]
				  ,[ADJ_BASE_RATE_FORMULA]
				  ,[RATING_EXPOSURE_FORMULA]
				  ,[RISK_TAX_CODE]
				  ,[RISK_COUNTY_CODE]
				  ,[EXCESS_ADJ_BR]
				  ,[MAN_PREM]
				  ,[COVERAGE_PART]
				  ,[SYS_COMPANY_ANN_PREMIUM]
				  ,[SYS_COMPANY_PREM_FORMULA]
				  ,[SYS_COVERAGE_PREM_RATIO]
				  ,[SYS_COMPOSITE_RATE]
				  ,[SYS_ANNUAL_EXPOSURE]
				  ,[SYS_AUDITED_EXPOSURE]
				  ,[COMPOSITE_RATING_GROUP_NO]
				  ,[TYPE_OF_COVERAGE]
				  ,[SYS_START_DATE]
				  ,[SYS_END_DATE]
				  ,[SYS_EXPOSURE_IS_UNITS]
				  ,[SYS_PRORATA]
				  ,[SYS_IS_AUDITABLE]
				  ,[SYS_IS_SPLIT_ON_AUDIT]
				  ,[ESTIMATED_EXPOSURE]
				  ,[FINAL_RATE]
				  ,[WAIVED_PREMIUM]
				  ,[WAIVE_INDICATOR]
				  ,[PREM_COM_RED_FACTOR]
				  ,[COMMISSIONABLE_PREMIUM]
				  ,[LICENS_PEST_APP_OFFSET]
				  ,[COMP_RATING_GROUP_NAME]
				  ,[RRPL_FACTOR_FORMULA]
				  ,[LC_ELP_OVERRIDE]
				  ,[BASE_RATE_FORMULA]
				  ,[PRIOR_WAIVED_ADJUSTMENT]
				  ,[LOSS_COST_FORMULA]
				  ,[PKG_MOD_FACT_FORMULA]
				  ,[CLS_RAT_CONSOLIDT_FORMULA]
				  ,[IS_COV_MANUALLY_RATED]
				  ,[OVERRIDE_MANUAL_FTR]
				  ,[MANUAL_FTR]
				  ,[COMM_ANNUAL_PREMIUM]
				  ,[COMM_FULL_TERM_PREM]
				  ,[LCADD_FCTR]
				  ,[DISP_INC_LMT_TBL_ASSIGN]
				  ,[DEFENSE_COSTS_FACTOR]
				  ,[ALAE_FACTOR]
				  ,[LOSS_COST_OVERRIDE]
				  ,[CLASS_RATING_KEY_WORD]
				  ,[CLASS_RATING_LOC_INFO]
				  ,[IS_COV_PRORATED]
				  ,[LEAD_EXCLUSION_FTR]
				  ,[ASBESTOS_EXCLUSION_FTR]
				  ,[FIRE_DAMAGE_FACTOR]
				  ,[CLASS_HIGHER_FIRE_PREMIUM]
				  ,[CLS_HGHR_FIRE_PRE_FORMULA]
				  ,[DEV_DEDUCT_PREMIUM_CREDIT]
				  ,[ADDNL_LOSS_COST]
				  ,[HIGHR_FIRE_FINAL_RATE]
				  ,[IS_SUBLINE_A_RATED]
				  ,[CLASS_RATING_ASLOB]
				  ,[FINAL_RATE_BASED]
				  ,[FINAL_BASE_RATE]
				  ,[IS_LIMIT_VALID]
				  ,[COMP_RT_MANIPULATOR]
				  ,[COMP_RT_UNT_TYP]
				  ,[C_EXP_LOSS_BASE_LMT]
				  ,[C_ILF_OCC_SIR]
				  ,[C_EXP_LOSS_ILF_OCC_SIR]
				  ,[C_ILF_LIMIT_35]
				  ,[C_EXP_LOSS_ILF_25]
				  ,[IS_AUDITABLE]
				  ,[GL_UA_RATING_DETAILS]
				  ,[OWNER_AND_OPER_FACT]
				  ,[USAGE_FACTOR]
				  ,[PRI_PLACE_OF_OPER_FACT]
				  ,[IS_AUDIT_EXPO_PRORATED]
				  ,[AUDIT_AP]
				  ,[ADJ_RNDNG_DIFF]
				  ,[RATING_CALC_TYPE]
				  ,[OVRIDDEN_RATING_FORMULA]
				  ,[RND_EST_EXPOSURE]
				  ,[RND_AUD_EXPOSURE]
				  ,[TRANS_PREM_RNDNG_DIFF]
				  ,[ANN_PREM_RNDNG_DIFF]
				  ,[CRD_DEF_LMT_MULTIPLIER]
				  ,[SOR_TABLE_ASSING]
				  ,[SOR_CLASS_MIN_REL_FTR]
				  ,[SOR_CLASS_MAX_REL_FTR]
				  ,[SOR_EXPOSURE_REL_FTR]
				  ,[SOR_RELATIVITY_FTR]
				  ,[SOR_RELTVTY_FTR_OVRD]
				  ,[GL_CYB_LEDL_RTG_DTLS]
				  ,[ENDORSEMENT]
				  ,[CYBER_INC_HZD_FTR]
				  ,[LOSS_EDL_HZD_FTR]
				  ,[HAZARD_GRADE_CYBER]
				  ,[HAZARD_GRADE_EDL]
				  ,[BASE_ANNUAL_PREMIUM]
				  ,[SYS_CUR_ANN_PREM]
				  ,[SYS_CUR_TRANS_PREM]
				  ,[SYS_CUR_WRIT_PREM]
				  ,[SYS_CUR_TP_NOT_SUB_TO_AUD]
				  ,[SYS_CUR_RATE_OF_EX]
				  ,[CURRENCY_CODE]
				  ,[COV_CUR_DEPOSIT_PREM]
				  ,[COV_CUR_COMM_PREM]
				  ,[COV_CUR_ANN_PREM]
				  ,[COV_CUR_TRANS_PREM]
				  ,[COV_CUR_WRIT_PREM]
				  ,[COV_CUR_TP_NOT_SUB_TO_AUD]
				  ,[COV_CUR_RATE_OF_EX]
				  ,[COV_EX_RATE_DATE]
            FROM    ca.STG_VW_MIS_COV_GL_CLASS_RATING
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
