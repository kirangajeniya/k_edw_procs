-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_CA_VEHICLE_COVERAGES


CREATE PROCEDURE ca.[usp_load_RT_MIS_CA_VEHICLE_COVERAGES]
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
        FROM    ca.RT_MIS_CA_VEHICLE_COVERAGES t
                INNER JOIN ca.STG_RT_MIS_CA_VEHICLE_COVERAGES s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_CA_VEHICLE_COVERAGES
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
                  VEHICLE_COVERAGE_INFO ,
                  HEADING_NON_PHY_DAM_COV ,
                  LIABILITY ,
                  LIABILITY_PD ,
                  TYPE_OF_COVERAGE ,
                  MIGRANT_WORK_LIAB ,
                  EXTRA_MED_BENFITS ,
                  PERS_INJURY_PROT_NON ,
                  PERS_INJURY_PROT ,
                  WAGE_LOSS ,
                  FUNERAL_EXPENSES ,
                  MEDICAL_BENEFIT ,
                  DEATH_BENEFITS ,
                  MED_EXP_BENEFITS_COV ,
                  CHIROPRACTOR ,
                  OBEL ,
                  EXTENDED_PIP ,
                  ADD_PERS_INJURY_PROT ,
                  VEH_PROP_PROT_INSUR ,
                  VEH_INELIGIBLE_FOR_PIP ,
                  LMT_PROP_DAMAGE_LIAB ,
                  MEDICAL_PAYMENTS ,
                  POLICY_HIRED_NONOWN ,
                  UNINSURED_MOTORIST ,
                  VEH_FAULT_LIAB_LIMIT_TYPE ,
                  UNINSURED_MOTORIST_PD ,
                  UNDERINSURED_MOTORIST ,
                  TOWING_AND_LABOR ,
                  HEADING_PHY_DAM_COV ,
                  FULL_GLASS_COVERAGE ,
                  OTC ,
                  COLLISION ,
                  AUTO_LOAN_LEASE_GAP ,
                  RENTAL_REIMBURSEMENT ,
                  AV_DATA_EQUIPMENT ,
                  TAPES_RECORDS ,
                  EXCLUDE_PUBLIC_AUTO ,
                  COMPOSITE_RATE ,
                  COMPOSITE_GROUP ,
                  INCLUDE_CONV_EMB_SEC ,
                  INCLUDE_VOLUNTEERS_LIAB ,
                  VALUE_BASED_CONTENTS ,
                  CA_VEHICLE_COVERAGES ,
                  RISK_TAX_CODE ,
                  RISK_COUNTY_CODE ,
                  COV_DISP_NAME ,
                  FULL_GLASS ,
                  VALUATION_METHOD ,
                  REBUILT_STRUCT_ALT_AUTO ,
                  STATED_AMOUNT ,
                  CHASSIS_AGE ,
                  ORG_COST_NEW_UNKNOWN ,
                  ORG_COST_NEW_CHASSIS ,
                  UN_COST_NEW_FACTOR ,
                  ORG_COST_NEW ,
                  BUSINESS_INCOME ,
                  WAIVED_PREMIUM ,
                  WAIVE_INDICATOR ,
                  PREM_COM_RED_FACTOR ,
                  COMMISSIONABLE_PREMIUM ,
                  ORG_COST_NEW_VIN_VERIFIED ,
                  HEADING_COMP_VEH_RAT ,
                  LIAB_MISC_FACTOR ,
                  PHY_DMG_MISC_FACTOR ,
                  ORG_COST_NEW_VIN_DUMMY ,
                  MEDPAY_COPIED ,
                  BUS_INC_COPIED ,
                  MOUNTED_ELEVATG_ROTING ,
                  MOUNT_INDICATOR ,
                  PRIOR_WAIVED_ADJUSTMENT ,
                  PERS_INJURY_PEDESTRIAN ,
                  VALUATION_METHOD_MA ,
                  HEADING_MANUAL_FTR ,
                  OVERRIDE_MANUAL_FTR ,
                  LIABILITY_MANUAL_FTR ,
                  PHYSICAL_DMGE_MANUAL_FTR ,
                  IS_COV_MANUALLY_RATED ,
                  COMM_ANNUAL_PREMIUM ,
                  COMM_FULL_TERM_PREM ,
                  CHASSIS_YEAR ,
                  IS_COV_PRORATED ,
                  OVERRIDE_OTC ,
                  OVERRIDE_COLLISION ,
                  PERS_INJURY_PROT_DUMMY ,
                  EXTENDTTCA12 ,
                  EXTENDTTCA12_TL ,
                  OCN_BASE_LIST_PRICE ,
                  OCN_MOUNT_EQUIP ,
                  OCN_MOUNT_EQUIP_DES ,
                  VEHICLE_TYPE_RATING_CLASS ,
                  MEDICAL_EXPENSES ,
                  C_OVER_LIAB ,
                  PED_PIP_CHKBX ,
				  FR_FACTOR_END ,
				  SPL_VEH_REGISTR ,
				  EXCESS_ATTENDANT_CARE ,
				  VEH_EAC_HEADING ,
				  ADJ_RNDNG_DIFF ,
				  REPLACEMENT_COST ,
				  REPL_COST_ELIGIBLE ,
				  REPL_COST_INDICATOR ,
				  SCL_VALIDATION_MESSAGE ,
				  LOAN_OR_LEASE ,
				  TRANS_PREM_RNDNG_DIFF ,
				  ANN_PREM_RNDNG_DIFF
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
                        VEHICLE_COVERAGE_INFO ,
                        HEADING_NON_PHY_DAM_COV ,
                        LIABILITY ,
                        LIABILITY_PD ,
                        TYPE_OF_COVERAGE ,
                        MIGRANT_WORK_LIAB ,
                        EXTRA_MED_BENFITS ,
                        PERS_INJURY_PROT_NON ,
                        PERS_INJURY_PROT ,
                        WAGE_LOSS ,
                        FUNERAL_EXPENSES ,
                        MEDICAL_BENEFIT ,
                        DEATH_BENEFITS ,
                        MED_EXP_BENEFITS_COV ,
                        CHIROPRACTOR ,
                        OBEL ,
                        EXTENDED_PIP ,
                        ADD_PERS_INJURY_PROT ,
                        VEH_PROP_PROT_INSUR ,
                        VEH_INELIGIBLE_FOR_PIP ,
                        LMT_PROP_DAMAGE_LIAB ,
                        MEDICAL_PAYMENTS ,
                        POLICY_HIRED_NONOWN ,
                        UNINSURED_MOTORIST ,
                        VEH_FAULT_LIAB_LIMIT_TYPE ,
                        UNINSURED_MOTORIST_PD ,
                        UNDERINSURED_MOTORIST ,
                        TOWING_AND_LABOR ,
                        HEADING_PHY_DAM_COV ,
                        FULL_GLASS_COVERAGE ,
                        OTC ,
                        COLLISION ,
                        AUTO_LOAN_LEASE_GAP ,
                        RENTAL_REIMBURSEMENT ,
                        AV_DATA_EQUIPMENT ,
                        TAPES_RECORDS ,
                        EXCLUDE_PUBLIC_AUTO ,
                        COMPOSITE_RATE ,
                        COMPOSITE_GROUP ,
                        INCLUDE_CONV_EMB_SEC ,
                        INCLUDE_VOLUNTEERS_LIAB ,
                        VALUE_BASED_CONTENTS ,
                        CA_VEHICLE_COVERAGES ,
                        RISK_TAX_CODE ,
                        RISK_COUNTY_CODE ,
                        COV_DISP_NAME ,
                        FULL_GLASS ,
                        VALUATION_METHOD ,
                        REBUILT_STRUCT_ALT_AUTO ,
                        STATED_AMOUNT ,
                        CHASSIS_AGE ,
                        ORG_COST_NEW_UNKNOWN ,
                        ORG_COST_NEW_CHASSIS ,
                        UN_COST_NEW_FACTOR ,
                        ORG_COST_NEW ,
                        BUSINESS_INCOME ,
                        WAIVED_PREMIUM ,
                        WAIVE_INDICATOR ,
                        PREM_COM_RED_FACTOR ,
                        COMMISSIONABLE_PREMIUM ,
                        ORG_COST_NEW_VIN_VERIFIED ,
                        HEADING_COMP_VEH_RAT ,
                        LIAB_MISC_FACTOR ,
                        PHY_DMG_MISC_FACTOR ,
                        ORG_COST_NEW_VIN_DUMMY ,
                        MEDPAY_COPIED ,
                        BUS_INC_COPIED ,
                        MOUNTED_ELEVATG_ROTING ,
                        MOUNT_INDICATOR ,
                        PRIOR_WAIVED_ADJUSTMENT ,
                        PERS_INJURY_PEDESTRIAN ,
                        VALUATION_METHOD_MA ,
                        HEADING_MANUAL_FTR ,
                        OVERRIDE_MANUAL_FTR ,
                        LIABILITY_MANUAL_FTR ,
                        PHYSICAL_DMGE_MANUAL_FTR ,
                        IS_COV_MANUALLY_RATED ,
                        COMM_ANNUAL_PREMIUM ,
                        COMM_FULL_TERM_PREM ,
                        CHASSIS_YEAR ,
                        IS_COV_PRORATED ,
                        OVERRIDE_OTC ,
                        OVERRIDE_COLLISION ,
                        PERS_INJURY_PROT_DUMMY ,
                        EXTENDTTCA12 ,
                        EXTENDTTCA12_TL ,
                        OCN_BASE_LIST_PRICE ,
                        OCN_MOUNT_EQUIP ,
                        OCN_MOUNT_EQUIP_DES ,
                        VEHICLE_TYPE_RATING_CLASS ,
                        MEDICAL_EXPENSES ,
                        C_OVER_LIAB ,
                        PED_PIP_CHKBX ,
					    FR_FACTOR_END ,
					    SPL_VEH_REGISTR ,
					    EXCESS_ATTENDANT_CARE ,
					    VEH_EAC_HEADING ,
					    ADJ_RNDNG_DIFF ,
					    REPLACEMENT_COST ,
					    REPL_COST_ELIGIBLE ,
					    REPL_COST_INDICATOR ,
					    SCL_VALIDATION_MESSAGE ,
					    LOAN_OR_LEASE ,
					    TRANS_PREM_RNDNG_DIFF ,
					    ANN_PREM_RNDNG_DIFF
                FROM    ca.STG_RT_MIS_CA_VEHICLE_COVERAGES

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
