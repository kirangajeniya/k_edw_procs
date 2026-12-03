-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_COV_GL_TERR_CLS_RATING


CREATE PROCEDURE [ca].[usp_load_VW_MIS_COV_GL_TERR_CLS_RATING]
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
    FROM    ca.VW_MIS_COV_GL_TERR_CLS_RATING t
            INNER JOIN ca.STG_VW_MIS_COV_GL_TERR_CLS_RATING s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_COV_GL_TERR_CLS_RATING
            ([GID]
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
      ,[GL_TERR_CLASS_RATING_DTL]
      ,[COVERAGE]
      ,[SUBLINE]
      ,[SUBLINE_CODE]
      ,[CLASS_CODE]
      ,[TERR_EXP_CLASS_TYPE]
      ,[TERR_TERRITORY_CODE]
      ,[CAT_FACTOR]
      ,[EXC_CER_AC_NU_BI_CH_RAD_FA]
      ,[UND_POLICY_OCC_LIMIT]
      ,[DISP_UND_POLICY_OCC_LIMIT]
      ,[TERR_AGG_LIM_IL_FACT]
      ,[UND_POLICY_LIM_IL_FACT]
      ,[RAT_TERR_IL_FA_TO_PO_IL_FA]
      ,[TERR_ADD_PREM_FACT]
      ,[TERR_STAT_COV_CODE]
      ,[COVERAGE_CODE]
      ,[DES]
      ,[RATING_FUNCTION]
      ,[SEQ]
      ,[RATING_FORMULA]
      ,[TERR_CLASS_RATING_UK]
      ,[RISK_TAX_CODE]
      ,[RISK_COUNTY_CODE]
      ,[A_PREMIUM]
      ,[B_PREMIUM]
      ,[TYPE_OF_COVERAGE]
      ,[SYS_START_DATE]
      ,[SYS_END_DATE]
      ,[SYS_IS_AUDITABLE]
      ,[SYS_IS_SPLIT_ON_AUDIT]
      ,[SYS_EXPOSURE_IS_UNITS]
      ,[SYS_PRORATA]
      ,[WAIVED_PREMIUM]
      ,[WAIVE_INDICATOR]
      ,[PREM_COM_RED_FACTOR]
      ,[COMMISSIONABLE_PREMIUM]
      ,[PRIOR_WAIVED_ADJUSTMENT]
      ,[IS_COV_MANUALLY_RATED]
      ,[OVERRIDE_MANUAL_FTR]
      ,[MANUAL_FTR]
      ,[COMM_ANNUAL_PREMIUM]
      ,[COMM_FULL_TERM_PREM]
      ,[IS_COV_PRORATED]
      ,[CALC_PREMIUM_FLAG]
      ,[TERR_CLS_RT_TERRITORY_CODE]
      ,[TERR_CLASS_ASLOB]
      ,[SYS_COMPANY_ANN_PREMIUM]
      ,[SYS_COMPANY_PREM_FORMULA]
      ,[SYS_COVERAGE_PREM_RATIO]
      ,[SYS_COMPOSITE_RATE]
      ,[SYS_ANNUAL_EXPOSURE]
      ,[SYS_AUDITED_EXPOSURE]
      ,[COMPOSITE_RATING_GROUP_NO]
      ,[COMP_RT_MANIPULATOR]
      ,[COMP_RT_UNT_TYP]
      ,[C_COMPOSIT_GROUP_NAME]
      ,[C_TERR_EXP_LOS_PREM]
      ,[C_COMPOSITE_MEMBER_NAME]
      ,[C_COMPOSITE_MEMBER_LOC]
      ,[IS_AUDIT_EXPO_PRORATED]
      ,[ADJ_RNDNG_DIFF]
      ,[RATING_CALC_TYPE]
      ,[OVRIDDEN_RATING_FORMULA]
      ,[EXPOSURE]
      ,[ESTIMATED_EXPOSURE]
      ,[RND_EST_EXPOSURE]
      ,[RND_AUD_EXPOSURE]
      ,[TRANS_PREM_RNDNG_DIFF]
      ,[ANN_PREM_RNDNG_DIFF]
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
      ,[MANUAL_PREMIUM]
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
				  ,[GL_TERR_CLASS_RATING_DTL]
				  ,[COVERAGE]
				  ,[SUBLINE]
				  ,[SUBLINE_CODE]
				  ,[CLASS_CODE]
				  ,[TERR_EXP_CLASS_TYPE]
				  ,[TERR_TERRITORY_CODE]
				  ,[CAT_FACTOR]
				  ,[EXC_CER_AC_NU_BI_CH_RAD_FA]
				  ,[UND_POLICY_OCC_LIMIT]
				  ,[DISP_UND_POLICY_OCC_LIMIT]
				  ,[TERR_AGG_LIM_IL_FACT]
				  ,[UND_POLICY_LIM_IL_FACT]
				  ,[RAT_TERR_IL_FA_TO_PO_IL_FA]
				  ,[TERR_ADD_PREM_FACT]
				  ,[TERR_STAT_COV_CODE]
				  ,[COVERAGE_CODE]
				  ,[DES]
				  ,[RATING_FUNCTION]
				  ,[SEQ]
				  ,[RATING_FORMULA]
				  ,[TERR_CLASS_RATING_UK]
				  ,[RISK_TAX_CODE]
				  ,[RISK_COUNTY_CODE]
				  ,[A_PREMIUM]
				  ,[B_PREMIUM]
				  ,[TYPE_OF_COVERAGE]
				  ,[SYS_START_DATE]
				  ,[SYS_END_DATE]
				  ,[SYS_IS_AUDITABLE]
				  ,[SYS_IS_SPLIT_ON_AUDIT]
				  ,[SYS_EXPOSURE_IS_UNITS]
				  ,[SYS_PRORATA]
				  ,[WAIVED_PREMIUM]
				  ,[WAIVE_INDICATOR]
				  ,[PREM_COM_RED_FACTOR]
				  ,[COMMISSIONABLE_PREMIUM]
				  ,[PRIOR_WAIVED_ADJUSTMENT]
				  ,[IS_COV_MANUALLY_RATED]
				  ,[OVERRIDE_MANUAL_FTR]
				  ,[MANUAL_FTR]
				  ,[COMM_ANNUAL_PREMIUM]
				  ,[COMM_FULL_TERM_PREM]
				  ,[IS_COV_PRORATED]
				  ,[CALC_PREMIUM_FLAG]
				  ,[TERR_CLS_RT_TERRITORY_CODE]
				  ,[TERR_CLASS_ASLOB]
				  ,[SYS_COMPANY_ANN_PREMIUM]
				  ,[SYS_COMPANY_PREM_FORMULA]
				  ,[SYS_COVERAGE_PREM_RATIO]
				  ,[SYS_COMPOSITE_RATE]
				  ,[SYS_ANNUAL_EXPOSURE]
				  ,[SYS_AUDITED_EXPOSURE]
				  ,[COMPOSITE_RATING_GROUP_NO]
				  ,[COMP_RT_MANIPULATOR]
				  ,[COMP_RT_UNT_TYP]
				  ,[C_COMPOSIT_GROUP_NAME]
				  ,[C_TERR_EXP_LOS_PREM]
				  ,[C_COMPOSITE_MEMBER_NAME]
				  ,[C_COMPOSITE_MEMBER_LOC]
				  ,[IS_AUDIT_EXPO_PRORATED]
				  ,[ADJ_RNDNG_DIFF]
				  ,[RATING_CALC_TYPE]
				  ,[OVRIDDEN_RATING_FORMULA]
				  ,[EXPOSURE]
				  ,[ESTIMATED_EXPOSURE]
				  ,[RND_EST_EXPOSURE]
				  ,[RND_AUD_EXPOSURE]
				  ,[TRANS_PREM_RNDNG_DIFF]
				  ,[ANN_PREM_RNDNG_DIFF]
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
				  ,[MANUAL_PREMIUM]
            FROM    ca.STG_VW_MIS_COV_GL_TERR_CLS_RATING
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
