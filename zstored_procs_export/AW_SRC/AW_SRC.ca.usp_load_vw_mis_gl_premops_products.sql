-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_vw_mis_gl_premops_products


CREATE PROCEDURE ca.[usp_load_vw_mis_gl_premops_products]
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
    FROM    ca.vw_mis_gl_premops_products t
            INNER JOIN ca.STG_vw_mis_gl_premops_products s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.vw_mis_gl_premops_products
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
                    LOB_GL_PREMOPS_AND_PRODCO ,
                    OCC_COVERAGE_BASIS ,
                    CLAIMS_MADE_COV_BASIS ,
                    YEAR_IN_CLAIMS_MADE ,
                    RETRO_DATE_SET_CLMS_MD ,
                    RETROACTIVE_DATE ,
                    SUP_EXT_REP_PERIOD_COV ,
                    COV_BASIS_CODE ,
                    HEADING_LIMITS ,
                    RISK_CLS_FIN_RESP_LPG ,
                    DO_RIS_CO_CL_OP_HOM_REP ,
                    PER_OCC_HOME_REP_REMO_LIAB ,
                    EACH_OCC_LIMIT_PCO ,
                    DISP_EACH_OCC_LIMIT_PCO ,
                    GENERAL_AGG_LIMIT_PCO ,
                    DISP_GEN_AGG_LIMIT_PCO ,
                    COMBINED_SINGLE_LIMIT ,
                    EACH_OCC_LIMIT_CSL ,
                    DISP_EACH_OCC_LIMIT_CSL ,
                    EACH_OCC_LIMIT_BI ,
                    DISP_EACH_OCC_LIMIT_BI ,
                    EACH_OCC_LIMIT_PD ,
                    DISP_EACH_OCC_LIMIT_PD ,
                    GENERAL_AGG_LIMIT_CSL ,
                    DISP_GEN_AGG_LIMIT_CSL ,
                    GENERAL_AGG_LIMIT_BI ,
                    DISP_GEN_AGG_LIMIT_BI ,
                    GENERAL_AGG_LIMIT_PD ,
                    DISP_GEN_AGG_LIMIT_PD ,
                    POLICY_LIMITS_CODE ,
                    PRD_COMPOP_AGGLIMIT_CSL ,
                    DISP_PRDCO_AGGLIMIT_CSL ,
                    PRD_COMPOP_AGGLIMIT_BI ,
                    DISP_PRDCO_AGGLIMIT_BI ,
                    PRD_COMPOP_AGGLIMIT_PD ,
                    DISP_PRDCO_AGGLIMIT_PD ,
                    DAMAGE_PRMS_RNTD_LIMIT ,
                    DMG_PRMS_RNTD_LMT_AMT ,
                    DMG_PRMS_RNTD_LMT_FACT ,
                    MED_EXPENSE_LIMIT ,
                    MED_EXPENSE_LMT_AMT ,
                    PERSONAL_AD_INJURY_LIMIT ,
                    LIMITS_IDENTIFIER_CODE ,
                    HEADING_DEDUCTIBLES ,
                    DEDUCT_LIAB_INSURANCE ,
                    DEDUCTIBLE_APPLICATION ,
                    PREM_OP_DEDUCT ,
                    PREM_OPS_BI_DEDUCT ,
                    PREM_OPS_BI_DEDUCT_CODE ,
                    PRMOPS_PRPTY_DMG_DEDCT ,
                    PRMOPS_PRPTY_DMG_DEDCT_CD ,
                    PREM_OPS_BI_PD_COMB_DEDUCT ,
                    PRODUCTS_DEDUCT ,
                    PRODUCTS_BI_DEDUCT ,
                    PRODUCTS_BI_DEDUCT_CODE ,
                    PRODUCTS_PD_DEDUCT ,
                    PRODUCTS_PD_DEDUCT_CODE ,
                    PRODUCTS_BI_PD_COMB_DEDUCT ,
                    DEDUCT_HOME_REP_REM_LIAB ,
                    SMALL_BIZ_OPT_FUNGI_BACT ,
                    SMAL_BIZ_LIAB_OPT_FUNG ,
                    GEORGIA_FUNGI_CG3201 ,
                    GEORGIA_FUGI_CG3165 ,
                    FUNG_PROP_DAMAGE_AGG_LIM ,
                    DISP_FUNG_AGG_LIM ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    OPT_FUNGI_BACT_COV ,
                    LA_CHG_LIM_FUN_BAC_3211 ,
                    IS_RISK_ENG_LIQ_PET_GAS ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    IS_COV_MANUALLY_RATED ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    DEFENSE_COST_POL_LMT ,
                    IS_COV_PRORATED ,
                    OVERRIDE_PRODUCT_DEDUCT ,
                    OVERRIDE_REASON ,
                    ALAE_IN_EX_SH ,
                    DEDUCT_PLAN ,
                    FACTOR_OPT ,
                    CMBINED_DEDUCT_FACT ,
                    DEDUCT_CREDIT_AMT ,
                    SHARED_PERCENTAGE ,
                    MEDICAL_EXP_LIMIT_CUST ,
                    MEDICAL_EXP_LIMIT_SB ,
                    EX_CONF_PER_INFO ,
                    EXCLUSION ,
                    DESC_EXCLUSION ,
                    PERS_AND_ADV_INC_EXCL ,
                    LOSS_ELECTRIC_DATA_LMT ,
                    IS_PRODUCT_INCLUDED ,
                    C_PREM_AGLM_CSL ,
                    C_PRD_PRG_LIM ,
                    C_RETENTION ,
                    C_COLLA_DED ,
                    C_DED_APPLICTION ,
                    C_SIR_APP ,
                    C_PREMS_SIR ,
                    C_PREM_BI_PD_SIR_DED ,
                    C_PROD_SIR ,
                    C_PROD_BI_PD_SIR_DED ,
                    C_PREM_BIPD_GURNT ,
                    C_PROD_BIPD_GURNT ,
                    C_GENERAL_AGG_LIMIT_SIR ,
                    C_EACH_OCC_LIMIT_SIR ,
                    C_ECH_OCCLMT_PROD_PCO ,
                    C_GENRL_AGG_LMT_PROD_SIR ,
                    C_GENRL_AGG_LMT_PROD_PCO ,
                    C_EACH_OCC_LMT_PROD_SIR ,
                    DMG_PRMS_RNTD_LMT_AMT_NULL ,
                    C_DEF_COST ,
                    C_SIR_DEF_COST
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
                    LOB_GL_PREMOPS_AND_PRODCO ,
                    OCC_COVERAGE_BASIS ,
                    CLAIMS_MADE_COV_BASIS ,
                    YEAR_IN_CLAIMS_MADE ,
                    RETRO_DATE_SET_CLMS_MD ,
                    RETROACTIVE_DATE ,
                    SUP_EXT_REP_PERIOD_COV ,
                    COV_BASIS_CODE ,
                    HEADING_LIMITS ,
                    RISK_CLS_FIN_RESP_LPG ,
                    DO_RIS_CO_CL_OP_HOM_REP ,
                    PER_OCC_HOME_REP_REMO_LIAB ,
                    EACH_OCC_LIMIT_PCO ,
                    DISP_EACH_OCC_LIMIT_PCO ,
                    GENERAL_AGG_LIMIT_PCO ,
                    DISP_GEN_AGG_LIMIT_PCO ,
                    COMBINED_SINGLE_LIMIT ,
                    EACH_OCC_LIMIT_CSL ,
                    DISP_EACH_OCC_LIMIT_CSL ,
                    EACH_OCC_LIMIT_BI ,
                    DISP_EACH_OCC_LIMIT_BI ,
                    EACH_OCC_LIMIT_PD ,
                    DISP_EACH_OCC_LIMIT_PD ,
                    GENERAL_AGG_LIMIT_CSL ,
                    DISP_GEN_AGG_LIMIT_CSL ,
                    GENERAL_AGG_LIMIT_BI ,
                    DISP_GEN_AGG_LIMIT_BI ,
                    GENERAL_AGG_LIMIT_PD ,
                    DISP_GEN_AGG_LIMIT_PD ,
                    POLICY_LIMITS_CODE ,
                    PRD_COMPOP_AGGLIMIT_CSL ,
                    DISP_PRDCO_AGGLIMIT_CSL ,
                    PRD_COMPOP_AGGLIMIT_BI ,
                    DISP_PRDCO_AGGLIMIT_BI ,
                    PRD_COMPOP_AGGLIMIT_PD ,
                    DISP_PRDCO_AGGLIMIT_PD ,
                    DAMAGE_PRMS_RNTD_LIMIT ,
                    DMG_PRMS_RNTD_LMT_AMT ,
                    DMG_PRMS_RNTD_LMT_FACT ,
                    MED_EXPENSE_LIMIT ,
                    MED_EXPENSE_LMT_AMT ,
                    PERSONAL_AD_INJURY_LIMIT ,
                    LIMITS_IDENTIFIER_CODE ,
                    HEADING_DEDUCTIBLES ,
                    DEDUCT_LIAB_INSURANCE ,
                    DEDUCTIBLE_APPLICATION ,
                    PREM_OP_DEDUCT ,
                    PREM_OPS_BI_DEDUCT ,
                    PREM_OPS_BI_DEDUCT_CODE ,
                    PRMOPS_PRPTY_DMG_DEDCT ,
                    PRMOPS_PRPTY_DMG_DEDCT_CD ,
                    PREM_OPS_BI_PD_COMB_DEDUCT ,
                    PRODUCTS_DEDUCT ,
                    PRODUCTS_BI_DEDUCT ,
                    PRODUCTS_BI_DEDUCT_CODE ,
                    PRODUCTS_PD_DEDUCT ,
                    PRODUCTS_PD_DEDUCT_CODE ,
                    PRODUCTS_BI_PD_COMB_DEDUCT ,
                    DEDUCT_HOME_REP_REM_LIAB ,
                    SMALL_BIZ_OPT_FUNGI_BACT ,
                    SMAL_BIZ_LIAB_OPT_FUNG ,
                    GEORGIA_FUNGI_CG3201 ,
                    GEORGIA_FUGI_CG3165 ,
                    FUNG_PROP_DAMAGE_AGG_LIM ,
                    DISP_FUNG_AGG_LIM ,
                    RISK_TAX_CODE ,
                    RISK_COUNTY_CODE ,
                    OPT_FUNGI_BACT_COV ,
                    LA_CHG_LIM_FUN_BAC_3211 ,
                    IS_RISK_ENG_LIQ_PET_GAS ,
                    WAIVED_PREMIUM ,
                    WAIVE_INDICATOR ,
                    PREM_COM_RED_FACTOR ,
                    COMMISSIONABLE_PREMIUM ,
                    PRIOR_WAIVED_ADJUSTMENT ,
                    IS_COV_MANUALLY_RATED ,
                    COMM_ANNUAL_PREMIUM ,
                    COMM_FULL_TERM_PREM ,
                    DEFENSE_COST_POL_LMT ,
                    IS_COV_PRORATED ,
                    OVERRIDE_PRODUCT_DEDUCT ,
                    OVERRIDE_REASON ,
                    ALAE_IN_EX_SH ,
                    DEDUCT_PLAN ,
                    FACTOR_OPT ,
                    CMBINED_DEDUCT_FACT ,
                    DEDUCT_CREDIT_AMT ,
                    SHARED_PERCENTAGE ,
                    MEDICAL_EXP_LIMIT_CUST ,
                    MEDICAL_EXP_LIMIT_SB ,
                    EX_CONF_PER_INFO ,
                    EXCLUSION ,
                    DESC_EXCLUSION ,
                    PERS_AND_ADV_INC_EXCL ,
                    LOSS_ELECTRIC_DATA_LMT ,
                    IS_PRODUCT_INCLUDED ,
                    C_PREM_AGLM_CSL ,
                    C_PRD_PRG_LIM ,
                    C_RETENTION ,
                    C_COLLA_DED ,
                    C_DED_APPLICTION ,
                    C_SIR_APP ,
                    C_PREMS_SIR ,
                    C_PREM_BI_PD_SIR_DED ,
                    C_PROD_SIR ,
                    C_PROD_BI_PD_SIR_DED ,
                    C_PREM_BIPD_GURNT ,
                    C_PROD_BIPD_GURNT ,
                    C_GENERAL_AGG_LIMIT_SIR ,
                    C_EACH_OCC_LIMIT_SIR ,
                    C_ECH_OCCLMT_PROD_PCO ,
                    C_GENRL_AGG_LMT_PROD_SIR ,
                    C_GENRL_AGG_LMT_PROD_PCO ,
                    C_EACH_OCC_LMT_PROD_SIR ,
                    DMG_PRMS_RNTD_LMT_AMT_NULL ,
                    C_DEF_COST ,
                    C_SIR_DEF_COST
            FROM    ca.STG_vw_mis_gl_premops_products
				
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