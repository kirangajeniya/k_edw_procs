-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_GL_CLASSIFICATIONS


CREATE PROCEDURE [ca].[usp_load_VW_MIS_GL_CLASSIFICATIONS]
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
    FROM    ca.VW_MIS_GL_CLASSIFICATIONS t
            INNER JOIN ca.STG_VW_MIS_GL_CLASSIFICATIONS s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

    INSERT  INTO ca.VW_MIS_GL_CLASSIFICATIONS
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
      ,[LOCATION_ID]
      ,[CLASS_CODE]
      ,[CLASS_STAT_CODE]
      ,[SIC_CODE]
      ,[CLS_DESC_TANK_CONTENTS]
      ,[CLS_DESC_TANK_CONSTRCT]
      ,[CLS_DESC_TANK_AGE]
      ,[CLS_DESC_TANK_PROTECT_DEV]
      ,[CLASS_DESCRIPTION]
      ,[STATUS]
      ,[PER_PERS_BOD_INJ_LIM]
      ,[DISP_PER_PERS_BOD_INJ_LIM]
      ,[EAC_COMM_BOD_INJ_LIM]
      ,[DISP_EAC_COMM_BOD_INJ_LIM]
      ,[EAC_PER_LOSS_SUP_LIM]
      ,[DISP_EAC_PER_LOSS_SUP_LIM]
      ,[EA_COM_CA_LOS_SUP_LMT]
      ,[DISP_EA_COM_CA_LOS_SUP_LMT]
      ,[EA_PER_BOD_INJ_LIM]
      ,[DISP_EA_PER_BOD_INJ_LIM]
      ,[EA_PER_PROP_DAM_LIM]
      ,[DISP_EA_PER_PROP_DAM_LIM]
      ,[LOS_SUP_OR_LOS_SOC_LIM]
      ,[DIS_LOS_SUP_OR_LOS_SOC_LIM]
      ,[EACH_PERSON_LIMIT]
      ,[EACH_COMM_CAU_LIMIT]
      ,[DISP_EACH_COMM_CAU_LIMIT]
      ,[AGGREGATE_LIMIT]
      ,[DISP_AGGREGATE_LIMIT]
      ,[OTHER_WK_LOSS_COST]
      ,[CLASSIFICATION_GROUP]
      ,[TERRITORY]
      ,[OVR_IMD_RELF_INC_LMT_FTR]
      ,[MIN_IMD_RELF_FACTOR]
      ,[MAX_IMD_RELF_FACTOR]
      ,[IMD_RELF_FACT_OVR_RSN]
      ,[INC_LMT_TBL_ASSIGNMENT]
      ,[OVR_MED_EXP_INC_LMT_FACT]
      ,[MIN_MED_EXP_FACTOR]
      ,[MAX_MED_EXP_FACTOR]
      ,[MED_EXP_FACT_OVR_REASON]
      ,[IMD_RELF_INC_LMT_FACT]
      ,[PROJ_OPERS_TYPE]
      ,[EXT_COV_INJ_EMP_AT_JOB]
      ,[NO_OF_PASS_AND_FREIGHT_P_D]
      ,[AUTH_CONT_RATION_OR_W50_TR]
      ,[COST_OF_TRAIN_EQ_ASS]
      ,[PREMIUM_BASIS]
      ,[ANNUAL_NO_SPORTS_CNTST]
      ,[NO_ACTV_PRT_SPRTS_CNTST]
      ,[MED_EXPENSE_INC_LMT_FACT]
      ,[CONDOMINIUMS_RESI]
      ,[CONDOMINIUMS_RESI_CT]
      ,[CONDO_TOWNHSE_ASOC]
      ,[GL_RISK_LICENCE]
      ,[REQ_DEDUCT_DUE_TO_CLS_CD]
      ,[CONSTRUCTION_DATE]
      ,[LEAD_IND_INCL_EXCLU]
      ,[NJ_LEAD_CODE]
      ,[CONDO]
      ,[PESTICIDES_COMPLIANCE]
      ,[COMM_INT_COMMU_ASSO]
      ,[DRUG_BROAD_COV_PROV]
      ,[RISK_LICENS_CERT_PEST]
      ,[RETAIL_SUPPLIER_LPG]
      ,[CONDO_ASSOC_MO]
      ,[REFRESH_FACTORS]
      ,[DISPLAY_CLASS_TAG]
      ,[GL_CLASSIFICATION]
      ,[GL_LIQUOR_CLASSIFICATION]
      ,[GL_LPWE_CLASSIFICATION]
      ,[GL_EMP_BEN_CLASSIFICATION]
      ,[GL_EDL_CLASSIFICATION]
      ,[GL_PWC_CLASSIFICATION]
      ,[GL_POLL_CLASSIFICATION]
      ,[GL_OCP_CLASSIFICATION]
      ,[GL_SPORTS_CLASSIFICATIONS]
      ,[GL_RR_CLASSIFICATIONS]
      ,[GL_UST_CLASSIFICATIONS]
      ,[GL_NY_HWY_CLASSIFICATION]
      ,[EXPOSURE]
      ,[RISK_TAX_CODE]
      ,[GL_OH_PEST_REG_FORM]
      ,[CONDO_CREAT_JAN_1983]
      ,[LEAD_POISON_COV_APP]
      ,[UNIT_COMPLIANT_LETTER]
      ,[UNIT_INTERIM_CNTRL_LETTER]
      ,[UNIT_NON_COMPLIANT]
      ,[LEAD_COV_NON_COMPLIANT]
      ,[LEAD_POIS_CODE]
      ,[CONDO_ACC_CON_ACT]
      ,[CONDO_ASS_CRE_JUL_1981]
      ,[CONDO_ASS_CRE_JUL_1982]
      ,[CONDO_CREAT_JAN_1980]
      ,[WA_CONDO_ACT_JUL_1990]
      ,[CONDO_ASS_CRE_OCT_1986]
      ,[CONFORMS_TX_CONDO_ACT]
      ,[CONSENT_EXCESS_RATE]
      ,[EXCESS_RATE_PREMOPS]
      ,[EXCESS_RATE_PROD]
      ,[ADEQUATELY_DESC_RISK]
      ,[RISK_COUNTY_CODE]
      ,[COMP_CLASS_CODE]
      ,[COMP_CLASS_DESC]
      ,[COMPOSITE_RATING_GROUP_NO]
      ,[COMPOSITE_RATING_HEADING]
      ,[AUDITED_EXPOSURE]
      ,[IS_PRORATED]
      ,[PER_PERS_LS_MN_SP_LMT]
      ,[DISP_PER_PERS_LS_MN_SP_LMT]
      ,[PROP_DAM_COM_CA_LMT]
      ,[DISP_PROP_DAM_COM_CA_LMT]
      ,[OTHER_PECU_LOSS_CC_LIMIT]
      ,[DISP_OTHR_PECU_LOSS_CC_LMT]
      ,[PER_PERS_OT_PE_LS_LMT]
      ,[DISP_PER_PERS_OT_PE_LS_LMT]
      ,[EAC_OCC_BI_ELV_CN_LMT]
      ,[DISP_EAC_OCC_BI_ELV_CN_LMT]
      ,[EA_OCC_PD_ELV_CN_LMT]
      ,[DISP_EA_OCC_PD_ELV_CN_LMT]
      ,[AGGREGATE_LIMIT_EL_CN]
      ,[DISP_AGGREGATE_LIMIT_EL_CN]
      ,[TOWN_ASOC_AFT_JUNE_1994]
      ,[RES_TANK_COMPLIANT]
      ,[RES_TANK_COV_BASIS_CODE]
      ,[RES_TANK_STAT_CLASS_CODE]
      ,[GL_POLICY_TYPE]
      ,[WAIVED_PREMIUM]
      ,[WAIVE_INDICATOR]
      ,[PREM_COM_RED_FACTOR]
      ,[COMMISSIONABLE_PREMIUM]
      ,[COMP_RATING_GROUP_NAME]
      ,[IS_COMPOSITE_APPLY]
      ,[GL_CLASS_SORT_ORDER]
      ,[SUGG_A_RATE_APPLIED_NOTE]
      ,[OVERRIDE_LC_ELP]
      ,[OVERRIDE_REASON]
      ,[PRIOR_WAIVED_ADJUSTMENT]
      ,[STATE_FED_HW_PROJ_INS_ASSN]
      ,[IS_COV_MANUALLY_RATED]
      ,[COMM_ANNUAL_PREMIUM]
      ,[COMM_FULL_TERM_PREM]
      ,[SUGG_A_RATE_APPLIED_VAL]
      ,[AMEND_LIQ_LIAB_EXCL_APP]
      ,[AMEND_LIQ_LIAB_EXC_FACTOR]
      ,[CLASS_KEY_WORD]
      ,[IS_COV_PRORATED]
      ,[HEADING_DEDUCTIBLES]
      ,[OVERRIDE_DEDUCT]
      ,[PRMOPS_DED]
      ,[PRMOPS_BI_DED]
      ,[PRMOPS_BI_DED_CD]
      ,[PRMOPS_PRPTY_DMG_DED]
      ,[PRMOPS_PRPTY_DMG_DED_CD]
      ,[PREM_OPS_BI_PD_COMB_DED]
      ,[PROD_DEDUCT]
      ,[PROD_BI_DEDUCT]
      ,[PROD_BI_DEDUCT_CODE]
      ,[PROD_PD_DEDUCT]
      ,[PROD_PD_DEDUCT_CODE]
      ,[PROD_BI_PD_COMB_DEDUCT]
      ,[RESTAURANT_ARATE]
      ,[POL_MANU_HOME_INSTALLER]
      ,[GL_CLASS_SEQ_NO]
      ,[LANDOWNR_LEASE_ST]
      ,[TOT_CNTR_CSTS_CLASS]
      ,[CHALLENGE_CRSE_ZIP_CHK]
      ,[C_ANNUAL_EXPOSURE]
      ,[SPONSORED_EVENT]
      ,[LTD_PROD_COV]
      ,[HEAR_AID_OPT_PROF_SER]
      ,[PHARMACIST_PROF_SERV]
      ,[IS_AUDITABLE]
      ,[TYPE_OF_RISK_SG]
      ,[SEP_EXP_Y]
      ,[SEP_PRD_EXPOSURE]
      ,[ADJ_RNDNG_DIFF]
      ,[TRANS_PREM_RNDNG_DIFF]
      ,[ANN_PREM_RNDNG_DIFF]
      ,[OVER_DEF_WI_LMT_MULT]
      ,[DEF_WITHIN_LIMITS_REASON]
      ,[OH_MF_FIRE_CHK]
      ,[OVERRIDE_SOR_REL]
      ,[DMY_OB_TG_FLAG]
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
				  ,[LOCATION_ID]
				  ,[CLASS_CODE]
				  ,[CLASS_STAT_CODE]
				  ,[SIC_CODE]
				  ,[CLS_DESC_TANK_CONTENTS]
				  ,[CLS_DESC_TANK_CONSTRCT]
				  ,[CLS_DESC_TANK_AGE]
				  ,[CLS_DESC_TANK_PROTECT_DEV]
				  ,[CLASS_DESCRIPTION]
				  ,[STATUS]
				  ,[PER_PERS_BOD_INJ_LIM]
				  ,[DISP_PER_PERS_BOD_INJ_LIM]
				  ,[EAC_COMM_BOD_INJ_LIM]
				  ,[DISP_EAC_COMM_BOD_INJ_LIM]
				  ,[EAC_PER_LOSS_SUP_LIM]
				  ,[DISP_EAC_PER_LOSS_SUP_LIM]
				  ,[EA_COM_CA_LOS_SUP_LMT]
				  ,[DISP_EA_COM_CA_LOS_SUP_LMT]
				  ,[EA_PER_BOD_INJ_LIM]
				  ,[DISP_EA_PER_BOD_INJ_LIM]
				  ,[EA_PER_PROP_DAM_LIM]
				  ,[DISP_EA_PER_PROP_DAM_LIM]
				  ,[LOS_SUP_OR_LOS_SOC_LIM]
				  ,[DIS_LOS_SUP_OR_LOS_SOC_LIM]
				  ,[EACH_PERSON_LIMIT]
				  ,[EACH_COMM_CAU_LIMIT]
				  ,[DISP_EACH_COMM_CAU_LIMIT]
				  ,[AGGREGATE_LIMIT]
				  ,[DISP_AGGREGATE_LIMIT]
				  ,[OTHER_WK_LOSS_COST]
				  ,[CLASSIFICATION_GROUP]
				  ,[TERRITORY]
				  ,[OVR_IMD_RELF_INC_LMT_FTR]
				  ,[MIN_IMD_RELF_FACTOR]
				  ,[MAX_IMD_RELF_FACTOR]
				  ,[IMD_RELF_FACT_OVR_RSN]
				  ,[INC_LMT_TBL_ASSIGNMENT]
				  ,[OVR_MED_EXP_INC_LMT_FACT]
				  ,[MIN_MED_EXP_FACTOR]
				  ,[MAX_MED_EXP_FACTOR]
				  ,[MED_EXP_FACT_OVR_REASON]
				  ,[IMD_RELF_INC_LMT_FACT]
				  ,[PROJ_OPERS_TYPE]
				  ,[EXT_COV_INJ_EMP_AT_JOB]
				  ,[NO_OF_PASS_AND_FREIGHT_P_D]
				  ,[AUTH_CONT_RATION_OR_W50_TR]
				  ,[COST_OF_TRAIN_EQ_ASS]
				  ,[PREMIUM_BASIS]
				  ,[ANNUAL_NO_SPORTS_CNTST]
				  ,[NO_ACTV_PRT_SPRTS_CNTST]
				  ,[MED_EXPENSE_INC_LMT_FACT]
				  ,[CONDOMINIUMS_RESI]
				  ,[CONDOMINIUMS_RESI_CT]
				  ,[CONDO_TOWNHSE_ASOC]
				  ,[GL_RISK_LICENCE]
				  ,[REQ_DEDUCT_DUE_TO_CLS_CD]
				  ,[CONSTRUCTION_DATE]
				  ,[LEAD_IND_INCL_EXCLU]
				  ,[NJ_LEAD_CODE]
				  ,[CONDO]
				  ,[PESTICIDES_COMPLIANCE]
				  ,[COMM_INT_COMMU_ASSO]
				  ,[DRUG_BROAD_COV_PROV]
				  ,[RISK_LICENS_CERT_PEST]
				  ,[RETAIL_SUPPLIER_LPG]
				  ,[CONDO_ASSOC_MO]
				  ,[REFRESH_FACTORS]
				  ,[DISPLAY_CLASS_TAG]
				  ,[GL_CLASSIFICATION]
				  ,[GL_LIQUOR_CLASSIFICATION]
				  ,[GL_LPWE_CLASSIFICATION]
				  ,[GL_EMP_BEN_CLASSIFICATION]
				  ,[GL_EDL_CLASSIFICATION]
				  ,[GL_PWC_CLASSIFICATION]
				  ,[GL_POLL_CLASSIFICATION]
				  ,[GL_OCP_CLASSIFICATION]
				  ,[GL_SPORTS_CLASSIFICATIONS]
				  ,[GL_RR_CLASSIFICATIONS]
				  ,[GL_UST_CLASSIFICATIONS]
				  ,[GL_NY_HWY_CLASSIFICATION]
				  ,[EXPOSURE]
				  ,[RISK_TAX_CODE]
				  ,[GL_OH_PEST_REG_FORM]
				  ,[CONDO_CREAT_JAN_1983]
				  ,[LEAD_POISON_COV_APP]
				  ,[UNIT_COMPLIANT_LETTER]
				  ,[UNIT_INTERIM_CNTRL_LETTER]
				  ,[UNIT_NON_COMPLIANT]
				  ,[LEAD_COV_NON_COMPLIANT]
				  ,[LEAD_POIS_CODE]
				  ,[CONDO_ACC_CON_ACT]
				  ,[CONDO_ASS_CRE_JUL_1981]
				  ,[CONDO_ASS_CRE_JUL_1982]
				  ,[CONDO_CREAT_JAN_1980]
				  ,[WA_CONDO_ACT_JUL_1990]
				  ,[CONDO_ASS_CRE_OCT_1986]
				  ,[CONFORMS_TX_CONDO_ACT]
				  ,[CONSENT_EXCESS_RATE]
				  ,[EXCESS_RATE_PREMOPS]
				  ,[EXCESS_RATE_PROD]
				  ,[ADEQUATELY_DESC_RISK]
				  ,[RISK_COUNTY_CODE]
				  ,[COMP_CLASS_CODE]
				  ,[COMP_CLASS_DESC]
				  ,[COMPOSITE_RATING_GROUP_NO]
				  ,[COMPOSITE_RATING_HEADING]
				  ,[AUDITED_EXPOSURE]
				  ,[IS_PRORATED]
				  ,[PER_PERS_LS_MN_SP_LMT]
				  ,[DISP_PER_PERS_LS_MN_SP_LMT]
				  ,[PROP_DAM_COM_CA_LMT]
				  ,[DISP_PROP_DAM_COM_CA_LMT]
				  ,[OTHER_PECU_LOSS_CC_LIMIT]
				  ,[DISP_OTHR_PECU_LOSS_CC_LMT]
				  ,[PER_PERS_OT_PE_LS_LMT]
				  ,[DISP_PER_PERS_OT_PE_LS_LMT]
				  ,[EAC_OCC_BI_ELV_CN_LMT]
				  ,[DISP_EAC_OCC_BI_ELV_CN_LMT]
				  ,[EA_OCC_PD_ELV_CN_LMT]
				  ,[DISP_EA_OCC_PD_ELV_CN_LMT]
				  ,[AGGREGATE_LIMIT_EL_CN]
				  ,[DISP_AGGREGATE_LIMIT_EL_CN]
				  ,[TOWN_ASOC_AFT_JUNE_1994]
				  ,[RES_TANK_COMPLIANT]
				  ,[RES_TANK_COV_BASIS_CODE]
				  ,[RES_TANK_STAT_CLASS_CODE]
				  ,[GL_POLICY_TYPE]
				  ,[WAIVED_PREMIUM]
				  ,[WAIVE_INDICATOR]
				  ,[PREM_COM_RED_FACTOR]
				  ,[COMMISSIONABLE_PREMIUM]
				  ,[COMP_RATING_GROUP_NAME]
				  ,[IS_COMPOSITE_APPLY]
				  ,[GL_CLASS_SORT_ORDER]
				  ,[SUGG_A_RATE_APPLIED_NOTE]
				  ,[OVERRIDE_LC_ELP]
				  ,[OVERRIDE_REASON]
				  ,[PRIOR_WAIVED_ADJUSTMENT]
				  ,[STATE_FED_HW_PROJ_INS_ASSN]
				  ,[IS_COV_MANUALLY_RATED]
				  ,[COMM_ANNUAL_PREMIUM]
				  ,[COMM_FULL_TERM_PREM]
				  ,[SUGG_A_RATE_APPLIED_VAL]
				  ,[AMEND_LIQ_LIAB_EXCL_APP]
				  ,[AMEND_LIQ_LIAB_EXC_FACTOR]
				  ,[CLASS_KEY_WORD]
				  ,[IS_COV_PRORATED]
				  ,[HEADING_DEDUCTIBLES]
				  ,[OVERRIDE_DEDUCT]
				  ,[PRMOPS_DED]
				  ,[PRMOPS_BI_DED]
				  ,[PRMOPS_BI_DED_CD]
				  ,[PRMOPS_PRPTY_DMG_DED]
				  ,[PRMOPS_PRPTY_DMG_DED_CD]
				  ,[PREM_OPS_BI_PD_COMB_DED]
				  ,[PROD_DEDUCT]
				  ,[PROD_BI_DEDUCT]
				  ,[PROD_BI_DEDUCT_CODE]
				  ,[PROD_PD_DEDUCT]
				  ,[PROD_PD_DEDUCT_CODE]
				  ,[PROD_BI_PD_COMB_DEDUCT]
				  ,[RESTAURANT_ARATE]
				  ,[POL_MANU_HOME_INSTALLER]
				  ,[GL_CLASS_SEQ_NO]
				  ,[LANDOWNR_LEASE_ST]
				  ,[TOT_CNTR_CSTS_CLASS]
				  ,[CHALLENGE_CRSE_ZIP_CHK]
				  ,[C_ANNUAL_EXPOSURE]
				  ,[SPONSORED_EVENT]
				  ,[LTD_PROD_COV]
				  ,[HEAR_AID_OPT_PROF_SER]
				  ,[PHARMACIST_PROF_SERV]
				  ,[IS_AUDITABLE]
				  ,[TYPE_OF_RISK_SG]
				  ,[SEP_EXP_Y]
				  ,[SEP_PRD_EXPOSURE]
				  ,[ADJ_RNDNG_DIFF]
				  ,[TRANS_PREM_RNDNG_DIFF]
				  ,[ANN_PREM_RNDNG_DIFF]
				  ,[OVER_DEF_WI_LMT_MULT]
				  ,[DEF_WITHIN_LIMITS_REASON]
				  ,[OH_MF_FIRE_CHK]
				  ,[OVERRIDE_SOR_REL]
				  ,[DMY_OB_TG_FLAG]
				  ,[BASE_ANNUAL_PREMIUM]
				  ,[SYS_CUR_ANN_PREM]
				  ,[SYS_CUR_TRANS_PREM]
				  ,[SYS_CUR_WRIT_PREM]
				  ,[SYS_CUR_TP_NOT_SUB_TO_AUD]
				  ,[SYS_CUR_RATE_OF_EX]
				  ,[CURRENCY_CODE]
            FROM    ca.STG_VW_MIS_GL_CLASSIFICATIONS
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
