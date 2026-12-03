-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_GL_POLLUTION_LIABILITY


CREATE PROCEDURE ca.[usp_load_VW_MIS_GL_POLLUTION_LIABILITY]
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	-- EDW-2363-coverall-gl-refresh-extract-components
	--COV-94-- COV-71-coverall-gl-DDL-setup 
	-- COV-71-coverall-gl-DDL-setup 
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
    FROM    ca.VW_MIS_GL_POLLUTION_LIABILITY t
            INNER JOIN ca.STG_VW_MIS_GL_POLLUTION_LIABILITY s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_GL_POLLUTION_LIABILITY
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
                    LOB_POLLUTION_LIAB ,
                    POLLUTION_COV_FORM ,
                    POLLUTION_EXT_FORM ,
                    YEAR_IN_CLAIMS_MADE ,
                    RETRO_DATE_SET_CLMS_MD ,
                    RETROACTIVE_DATE ,
                    EPA_IDNT_NO ,
                    EXT_REP_PERIOD_COV ,
                    SUP_EXT_REP_PERIOD_COV ,
                    COV_BASIS_CODE ,
                    LIMITS ,
                    CGL_COV_PART_LMT_R_APPL ,
                    RIS_CG_SUB_FI_RES_LPG ,
                    DISP_EACH_POLL_INC_LIM ,
                    EACH_POLL_INC_LIM ,
                    DISP_AGGREGATE_LIMIT ,
                    AGGREGATE_LIMIT ,
                    POLICY_LIMITS_CODE ,
                    LIMITS_IDENTIFIER_CODE ,
                    LMT_EXT_AGGREGATE_LIMIT ,
                    DISP_LMT_EXT_AGGREGATE_LMT ,
                    DEDUCTIBLES ,
                    CGL_COV_PART_DEDUCT_APP ,
                    DEDUCTIBLE_APPLIES ,
                    DEDUCTIBLE_APPLICATION ,
                    DEDUCTIBLE_TYPE ,
                    BI_DEDECT_AMOUNT ,
                    BI_DEDECT_CODE ,
                    PRPTY_DMG_DEDCT_AMOUNT ,
                    PRPTY_DMG_DEDCT_CODE ,
                    BI_PD_COMB_DEDUCT_AMOUNT ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    IS_RISK_ENG_LIQ_PET_GAS ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    IS_COV_MANUALLY_RATED ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    IS_COV_PRORATED ,
                    C_POL_DED_APP ,
                    C_SIR_APPLIES ,
                    C_BIPD_COMB_SIR_POL_AMT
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
                    LOB_POLLUTION_LIAB ,
                    POLLUTION_COV_FORM ,
                    POLLUTION_EXT_FORM ,
                    YEAR_IN_CLAIMS_MADE ,
                    RETRO_DATE_SET_CLMS_MD ,
                    RETROACTIVE_DATE ,
                    EPA_IDNT_NO ,
                    EXT_REP_PERIOD_COV ,
                    SUP_EXT_REP_PERIOD_COV ,
                    COV_BASIS_CODE ,
                    LIMITS ,
                    CGL_COV_PART_LMT_R_APPL ,
                    RIS_CG_SUB_FI_RES_LPG ,
                    DISP_EACH_POLL_INC_LIM ,
                    EACH_POLL_INC_LIM ,
                    DISP_AGGREGATE_LIMIT ,
                    AGGREGATE_LIMIT ,
                    POLICY_LIMITS_CODE ,
                    LIMITS_IDENTIFIER_CODE ,
                    LMT_EXT_AGGREGATE_LIMIT ,
                    DISP_LMT_EXT_AGGREGATE_LMT ,
                    DEDUCTIBLES ,
                    CGL_COV_PART_DEDUCT_APP ,
                    DEDUCTIBLE_APPLIES ,
                    DEDUCTIBLE_APPLICATION ,
                    DEDUCTIBLE_TYPE ,
                    BI_DEDECT_AMOUNT ,
                    BI_DEDECT_CODE ,
                    PRPTY_DMG_DEDCT_AMOUNT ,
                    PRPTY_DMG_DEDCT_CODE ,
                    BI_PD_COMB_DEDUCT_AMOUNT ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    IS_RISK_ENG_LIQ_PET_GAS ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    IS_COV_MANUALLY_RATED ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    IS_COV_PRORATED ,
                    C_POL_DED_APP ,
                    C_SIR_APPLIES ,
                    C_BIPD_COMB_SIR_POL_AMT
            FROM    ca.STG_VW_MIS_GL_POLLUTION_LIABILITY	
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
