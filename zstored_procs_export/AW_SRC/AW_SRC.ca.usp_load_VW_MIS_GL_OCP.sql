-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_GL_OCP


CREATE PROCEDURE [ca].[usp_load_VW_MIS_GL_OCP]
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
    FROM    ca.VW_MIS_GL_OCP t
            INNER JOIN ca.STG_VW_MIS_GL_OCP s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_GL_OCP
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
      ,[LOB_OWNER_CNTRCTR_LIAB]
      ,[DESIGN_CONTRACT]
      ,[CONS_PROJ_MAN_PRO_POL]
      ,[COV_FORM]
      ,[COV_BASIS_CODE]
      ,[HEADING_LIMITS]
      ,[EACH_OCC_LIMIT]
      ,[DISP_EACH_OCC_LIMIT]
      ,[AGGREGATE_LIMIT]
      ,[DISP_AGGREGATE_LIMIT]
      ,[POLICY_LIMITS_CODE]
      ,[LIMITS_IDENTIFIER_CODE]
      ,[OPT_ENDORSEMENTS]
      ,[EXC_UG_RES_EQUIP]
      ,[PER_INJ_LIAB]
      ,[PEST_OR_HER_APP_COV]
      ,[RISK_LICENS_CERT_PEST]
      ,[OPT_FUNG_BACT_LIAB]
      ,[SIZE_OF_BUSINESS]
      ,[LIM_FUNG_BACT_COV]
      ,[FUNG_BACT_AGG_LIM]
      ,[GORG_LIM_FUNG_BACT_COV]
      ,[FUNG_BACT_PD_AGG_LIM]
      ,[DISP_FUNG_BACT_PD_AGG_LIM]
      ,[DISP_FUNG_AGG_LIM]
      ,[FUNG_OR_BACT_EXC]
      ,[EXC_EXT_INS_FIN_SYS]
      ,[SIL_REL_DUST_EXC]
      ,[RISK_TAX_CODE]
      ,[RISK_COUNTY_CODE]
      ,[PEST_HER_APP_CG3162]
      ,[NC_PEST_APP_CG2813]
      ,[PERSONAL_INJ_LIAB_2823]
      ,[LIMITED_FUNG_BACT_3357]
      ,[LIMITED_FUNG_BACT_3150]
      ,[AK_EXC_EXT_INS_FIN_SYS]
      ,[AK_SIL_REL_DUST_EXC]
      ,[WAIVED_PREMIUM]
      ,[WAIVE_INDICATOR]
      ,[PREM_COM_RED_FACTOR]
      ,[COMMISSIONABLE_PREMIUM]
      ,[PRIOR_WAIVED_ADJUSTMENT]
      ,[IS_COV_MANUALLY_RATED]
      ,[COMM_ANNUAL_PREMIUM]
      ,[COMM_FULL_TERM_PREM]
      ,[IS_COV_PRORATED]
      ,[PROJECT_DESCRIPTIONS]
      ,[CONTRACT_NO]
      ,[RATE]
      ,[C_LOC_COV_OPERATION]
      ,[C_EACH_OCC_DED_OCP]
      ,[C_DEF_COST]
      ,[C_OCP_DEF_COST]
      ,[ADJ_RNDNG_DIFF]
      ,[PERSNL_INJ_LIAB]
      ,[TRANS_PREM_RNDNG_DIFF]
      ,[ANN_PREM_RNDNG_DIFF]
      ,[HD_CYBER_LOSS_EDL]
      ,[CYBER_IN_EX_END]
      ,[BASE_ANNUAL_PREMIUM]
      ,[SYS_CUR_ANN_PREM]
      ,[SYS_CUR_TRANS_PREM]
      ,[SYS_CUR_WRIT_PREM]
      ,[SYS_CUR_TP_NOT_SUB_TO_AUD]
      ,[SYS_CUR_RATE_OF_EX]
      ,[CURRENCY_CODE]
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
				  ,[LOB_OWNER_CNTRCTR_LIAB]
				  ,[DESIGN_CONTRACT]
				  ,[CONS_PROJ_MAN_PRO_POL]
				  ,[COV_FORM]
				  ,[COV_BASIS_CODE]
				  ,[HEADING_LIMITS]
				  ,[EACH_OCC_LIMIT]
				  ,[DISP_EACH_OCC_LIMIT]
				  ,[AGGREGATE_LIMIT]
				  ,[DISP_AGGREGATE_LIMIT]
				  ,[POLICY_LIMITS_CODE]
				  ,[LIMITS_IDENTIFIER_CODE]
				  ,[OPT_ENDORSEMENTS]
				  ,[EXC_UG_RES_EQUIP]
				  ,[PER_INJ_LIAB]
				  ,[PEST_OR_HER_APP_COV]
				  ,[RISK_LICENS_CERT_PEST]
				  ,[OPT_FUNG_BACT_LIAB]
				  ,[SIZE_OF_BUSINESS]
				  ,[LIM_FUNG_BACT_COV]
				  ,[FUNG_BACT_AGG_LIM]
				  ,[GORG_LIM_FUNG_BACT_COV]
				  ,[FUNG_BACT_PD_AGG_LIM]
				  ,[DISP_FUNG_BACT_PD_AGG_LIM]
				  ,[DISP_FUNG_AGG_LIM]
				  ,[FUNG_OR_BACT_EXC]
				  ,[EXC_EXT_INS_FIN_SYS]
				  ,[SIL_REL_DUST_EXC]
				  ,[RISK_TAX_CODE]
				  ,[RISK_COUNTY_CODE]
				  ,[PEST_HER_APP_CG3162]
				  ,[NC_PEST_APP_CG2813]
				  ,[PERSONAL_INJ_LIAB_2823]
				  ,[LIMITED_FUNG_BACT_3357]
				  ,[LIMITED_FUNG_BACT_3150]
				  ,[AK_EXC_EXT_INS_FIN_SYS]
				  ,[AK_SIL_REL_DUST_EXC]
				  ,[WAIVED_PREMIUM]
				  ,[WAIVE_INDICATOR]
				  ,[PREM_COM_RED_FACTOR]
				  ,[COMMISSIONABLE_PREMIUM]
				  ,[PRIOR_WAIVED_ADJUSTMENT]
				  ,[IS_COV_MANUALLY_RATED]
				  ,[COMM_ANNUAL_PREMIUM]
				  ,[COMM_FULL_TERM_PREM]
				  ,[IS_COV_PRORATED]
				  ,[PROJECT_DESCRIPTIONS]
				  ,[CONTRACT_NO]
				  ,[RATE]
				  ,[C_LOC_COV_OPERATION]
				  ,[C_EACH_OCC_DED_OCP]
				  ,[C_DEF_COST]
				  ,[C_OCP_DEF_COST]
				  ,[ADJ_RNDNG_DIFF]
				  ,[PERSNL_INJ_LIAB]
				  ,[TRANS_PREM_RNDNG_DIFF]
				  ,[ANN_PREM_RNDNG_DIFF]
				  ,[HD_CYBER_LOSS_EDL]
				  ,[CYBER_IN_EX_END]
				  ,[BASE_ANNUAL_PREMIUM]
				  ,[SYS_CUR_ANN_PREM]
				  ,[SYS_CUR_TRANS_PREM]
				  ,[SYS_CUR_WRIT_PREM]
				  ,[SYS_CUR_TP_NOT_SUB_TO_AUD]
				  ,[SYS_CUR_RATE_OF_EX]
				  ,[CURRENCY_CODE]
            FROM    ca.STG_VW_MIS_GL_OCP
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
