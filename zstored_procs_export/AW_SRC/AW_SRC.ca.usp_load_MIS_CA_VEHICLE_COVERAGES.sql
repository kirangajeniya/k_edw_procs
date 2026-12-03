-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_CA_VEHICLE_COVERAGES


CREATE PROCEDURE ca.usp_load_MIS_CA_VEHICLE_COVERAGES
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
    FROM    ca.MIS_CA_VEHICLE_COVERAGES t
            INNER JOIN ca.STG_MIS_CA_VEHICLE_COVERAGES s ON s.MAH_ENTITY_REFERENCE = t.MAH_ENTITY_REFERENCE

    INSERT  INTO ca.MIS_CA_VEHICLE_COVERAGES
            ( MAH_GID ,
              MAH_CA_VEHICLE_COVERAGES ,
              MAH_VEHICLE_COVERAGE_INFO ,
              MAH_ENTITY_TYPE ,
              MAH_ADD_ENTITY_TYPE ,
              MAH_MOD_ENTITY_TYPE ,
              MAH_DEL_ENTITY_TYPE ,
              MAH_ENTITY_REFERENCE ,
              MAH_FK_COLUMN_NAME ,
              MAH_FK_COLUMN_VALUE ,
              MAH_ADD_ENTITY_REFERENCE ,
              MAH_MOD_ENTITY_REFERENCE ,
              MAH_DEL_ENTITY_REFERENCE ,
              MAH_ENTITY_STATUS ,
              MAH_ENTITY_IS_LOCKED ,
              MAH_ID ,
              MAH_DATE_CREATED ,
              MAH_USER_CREATED ,
              MAH_DATE_MODIFIED ,
              MAH_USER_MODIFIED ,
              MAH_DATE_DELETED ,
              MAH_AUDIT_FLAG ,
              MAH_RISK_STATE ,
              MAH_RISK_STATE_STAT_CODE ,
              MAH_RISK_CITY_CODE ,
              MAH_PRODUCT_CODE ,
              MAH_LOB_CODE ,
              MAH_ANNUAL_PREMIUM ,
              MAH_TRANSACTION_PREMIUM ,
              MAH_WRITTEN_PREMIUM ,
              MAH_BALANCE_TO_MINIMUM ,
              MAH_DEPOSIT_PREMIUM ,
              MAH_FULL_TERM_PREMIUM ,
              MAH_TRANS_PREM_NOT_SUB_TO_AUD ,
              MAH_HEADING_NON_PHY_DAM_COV ,
              MAH_LIABILITY ,
              MAH_LIABILITY_PD ,
              MAH_TYPE_OF_COVERAGE ,
              MAH_MIGRANT_WORK_LIAB ,
              MAH_EXTRA_MED_BENFITS ,
              MAH_PERS_INJURY_PROT_NON ,
              MAH_PERS_INJURY_PROT ,
              MAH_WAGE_LOSS ,
              MAH_FUNERAL_EXPENSES ,
              MAH_MEDICAL_BENEFIT ,
              MAH_DEATH_BENEFITS ,
              MAH_MED_EXP_BENEFITS_COV ,
              MAH_CHIROPRACTOR ,
              MAH_OBEL ,
              MAH_EXTENDED_PIP ,
              MAH_ADD_PERS_INJURY_PROT ,
              MAH_VEH_PROP_PROT_INSUR ,
              MAH_VEH_INELIGIBLE_FOR_PIP ,
              MAH_LMT_PROP_DAMAGE_LIAB ,
              MAH_MEDICAL_PAYMENTS ,
              MAH_POLICY_HIRED_NONOWN ,
              MAH_UNINSURED_MOTORIST ,
              MAH_VEH_FAULT_LIAB_LIMIT_TYPE ,
              MAH_UNINSURED_MOTORIST_PD ,
              MAH_UNDERINSURED_MOTORIST ,
              MAH_TOWING_AND_LABOR ,
              MAH_HEADING_PHY_DAM_COV ,
              MAH_FULL_GLASS_COVERAGE ,
              MAH_OTC ,
              MAH_COLLISION ,
              MAH_AUTO_LOAN_LEASE_GAP ,
              MAH_RENTAL_REIMBURSEMENT ,
              MAH_AV_DATA_EQUIPMENT ,
              MAH_TAPES_RECORDS ,
              MAH_EXCLUDE_PUBLIC_AUTO ,
              MAH_COMPOSITE_RATE ,
              MAH_COMPOSITE_GROUP ,
              MAH_INCLUDE_CONV_EMB_SEC ,
              MAH_INCLUDE_VOLUNTEERS_LIAB ,
              MAH_VALUE_BASED_CONTENTS ,
              MAH_RISK_TAX_CODE ,
              MAH_RISK_COUNTY_CODE ,
              MAH_COV_DISP_NAME ,
              MAH_FULL_GLASS ,
              MAH_VALUATION_METHOD ,
              MAH_REBUILT_STRUCT_ALT_AUTO ,
              MAH_STATED_AMOUNT ,
              MAH_CHASSIS_AGE ,
              MAH_ORG_COST_NEW_UNKNOWN ,
              MAH_ORG_COST_NEW_CHASSIS ,
              MAH_UN_COST_NEW_FACTOR ,
              MAH_ORG_COST_NEW ,
              MAH_BUSINESS_INCOME ,
              MAH_WAIVED_PREMIUM ,
              MAH_WAIVE_INDICATOR ,
              MAH_PREM_COM_RED_FACTOR ,
              MAH_COMMISSIONABLE_PREMIUM ,
              MAH_ORG_COST_NEW_VIN_VERIFIED ,
              MAH_HEADING_COMP_VEH_RAT ,
              MAH_LIAB_MISC_FACTOR ,
              MAH_PHY_DMG_MISC_FACTOR ,
              MAH_ORG_COST_NEW_VIN_DUMMY ,
              MAH_MEDPAY_COPIED ,
              MAH_BUS_INC_COPIED ,
              MAH_MOUNTED_ELEVATG_ROTING ,
              MAH_MOUNT_INDICATOR ,
              MAH_PRIOR_WAIVED_ADJUSTMENT ,
              MAH_PERS_INJURY_PEDESTRIAN ,
              MAH_VALUATION_METHOD_MA ,
              MAH_HEADING_MANUAL_FTR ,
              MAH_OVERRIDE_MANUAL_FTR ,
              MAH_LIABILITY_MANUAL_FTR ,
              MAH_PHYSICAL_DMGE_MANUAL_FTR ,
              MAH_IS_COV_MANUALLY_RATED ,
              MAH_COMM_ANNUAL_PREMIUM ,
              MAH_COMM_FULL_TERM_PREM ,
              MAH_CHASSIS_YEAR ,
              MAH_IS_COV_PRORATED ,
              MAH_OVERRIDE_OTC ,
              MAH_OVERRIDE_COLLISION ,
              MAH_PERS_INJURY_PROT_DUMMY ,
              MAH_EXTENDTTCA12 ,
              MAH_EXTENDTTCA12_TL ,
              MAH_OCN_BASE_LIST_PRICE ,
              MAH_OCN_MOUNT_EQUIP ,
              MAH_OCN_MOUNT_EQUIP_DES ,
              MAH_VEHICLE_TYPE_RATING_CLASS ,
              MAH_MEDICAL_EXPENSES ,
              MAH_C_OVER_LIAB ,
              MAH_PED_PIP_CHKBX
            )
            SELECT  MAH_GID ,
                    MAH_CA_VEHICLE_COVERAGES ,
                    MAH_VEHICLE_COVERAGE_INFO ,
                    MAH_ENTITY_TYPE ,
                    MAH_ADD_ENTITY_TYPE ,
                    MAH_MOD_ENTITY_TYPE ,
                    MAH_DEL_ENTITY_TYPE ,
                    MAH_ENTITY_REFERENCE ,
                    MAH_FK_COLUMN_NAME ,
                    MAH_FK_COLUMN_VALUE ,
                    MAH_ADD_ENTITY_REFERENCE ,
                    MAH_MOD_ENTITY_REFERENCE ,
                    MAH_DEL_ENTITY_REFERENCE ,
                    MAH_ENTITY_STATUS ,
                    MAH_ENTITY_IS_LOCKED ,
                    MAH_ID ,
                    MAH_DATE_CREATED ,
                    MAH_USER_CREATED ,
                    MAH_DATE_MODIFIED ,
                    MAH_USER_MODIFIED ,
                    MAH_DATE_DELETED ,
                    MAH_AUDIT_FLAG ,
                    MAH_RISK_STATE ,
                    MAH_RISK_STATE_STAT_CODE ,
                    MAH_RISK_CITY_CODE ,
                    MAH_PRODUCT_CODE ,
                    MAH_LOB_CODE ,
                    MAH_ANNUAL_PREMIUM ,
                    MAH_TRANSACTION_PREMIUM ,
                    MAH_WRITTEN_PREMIUM ,
                    MAH_BALANCE_TO_MINIMUM ,
                    MAH_DEPOSIT_PREMIUM ,
                    MAH_FULL_TERM_PREMIUM ,
                    MAH_TRANS_PREM_NOT_SUB_TO_AUD ,
                    MAH_HEADING_NON_PHY_DAM_COV ,
                    MAH_LIABILITY ,
                    MAH_LIABILITY_PD ,
                    MAH_TYPE_OF_COVERAGE ,
                    MAH_MIGRANT_WORK_LIAB ,
                    MAH_EXTRA_MED_BENFITS ,
                    MAH_PERS_INJURY_PROT_NON ,
                    MAH_PERS_INJURY_PROT ,
                    MAH_WAGE_LOSS ,
                    MAH_FUNERAL_EXPENSES ,
                    MAH_MEDICAL_BENEFIT ,
                    MAH_DEATH_BENEFITS ,
                    MAH_MED_EXP_BENEFITS_COV ,
                    MAH_CHIROPRACTOR ,
                    MAH_OBEL ,
                    MAH_EXTENDED_PIP ,
                    MAH_ADD_PERS_INJURY_PROT ,
                    MAH_VEH_PROP_PROT_INSUR ,
                    MAH_VEH_INELIGIBLE_FOR_PIP ,
                    MAH_LMT_PROP_DAMAGE_LIAB ,
                    MAH_MEDICAL_PAYMENTS ,
                    MAH_POLICY_HIRED_NONOWN ,
                    MAH_UNINSURED_MOTORIST ,
                    MAH_VEH_FAULT_LIAB_LIMIT_TYPE ,
                    MAH_UNINSURED_MOTORIST_PD ,
                    MAH_UNDERINSURED_MOTORIST ,
                    MAH_TOWING_AND_LABOR ,
                    MAH_HEADING_PHY_DAM_COV ,
                    MAH_FULL_GLASS_COVERAGE ,
                    MAH_OTC ,
                    MAH_COLLISION ,
                    MAH_AUTO_LOAN_LEASE_GAP ,
                    MAH_RENTAL_REIMBURSEMENT ,
                    MAH_AV_DATA_EQUIPMENT ,
                    MAH_TAPES_RECORDS ,
                    MAH_EXCLUDE_PUBLIC_AUTO ,
                    MAH_COMPOSITE_RATE ,
                    MAH_COMPOSITE_GROUP ,
                    MAH_INCLUDE_CONV_EMB_SEC ,
                    MAH_INCLUDE_VOLUNTEERS_LIAB ,
                    MAH_VALUE_BASED_CONTENTS ,
                    MAH_RISK_TAX_CODE ,
                    MAH_RISK_COUNTY_CODE ,
                    MAH_COV_DISP_NAME ,
                    MAH_FULL_GLASS ,
                    MAH_VALUATION_METHOD ,
                    MAH_REBUILT_STRUCT_ALT_AUTO ,
                    MAH_STATED_AMOUNT ,
                    MAH_CHASSIS_AGE ,
                    MAH_ORG_COST_NEW_UNKNOWN ,
                    MAH_ORG_COST_NEW_CHASSIS ,
                    MAH_UN_COST_NEW_FACTOR ,
                    MAH_ORG_COST_NEW ,
                    MAH_BUSINESS_INCOME ,
                    MAH_WAIVED_PREMIUM ,
                    MAH_WAIVE_INDICATOR ,
                    MAH_PREM_COM_RED_FACTOR ,
                    MAH_COMMISSIONABLE_PREMIUM ,
                    MAH_ORG_COST_NEW_VIN_VERIFIED ,
                    MAH_HEADING_COMP_VEH_RAT ,
                    MAH_LIAB_MISC_FACTOR ,
                    MAH_PHY_DMG_MISC_FACTOR ,
                    MAH_ORG_COST_NEW_VIN_DUMMY ,
                    MAH_MEDPAY_COPIED ,
                    MAH_BUS_INC_COPIED ,
                    MAH_MOUNTED_ELEVATG_ROTING ,
                    MAH_MOUNT_INDICATOR ,
                    MAH_PRIOR_WAIVED_ADJUSTMENT ,
                    MAH_PERS_INJURY_PEDESTRIAN ,
                    MAH_VALUATION_METHOD_MA ,
                    MAH_HEADING_MANUAL_FTR ,
                    MAH_OVERRIDE_MANUAL_FTR ,
                    MAH_LIABILITY_MANUAL_FTR ,
                    MAH_PHYSICAL_DMGE_MANUAL_FTR ,
                    MAH_IS_COV_MANUALLY_RATED ,
                    MAH_COMM_ANNUAL_PREMIUM ,
                    MAH_COMM_FULL_TERM_PREM ,
                    MAH_CHASSIS_YEAR ,
                    MAH_IS_COV_PRORATED ,
                    MAH_OVERRIDE_OTC ,
                    MAH_OVERRIDE_COLLISION ,
                    MAH_PERS_INJURY_PROT_DUMMY ,
                    MAH_EXTENDTTCA12 ,
                    MAH_EXTENDTTCA12_TL ,
                    MAH_OCN_BASE_LIST_PRICE ,
                    MAH_OCN_MOUNT_EQUIP ,
                    MAH_OCN_MOUNT_EQUIP_DES ,
                    MAH_VEHICLE_TYPE_RATING_CLASS ,
                    MAH_MEDICAL_EXPENSES ,
                    MAH_C_OVER_LIAB ,
                    MAH_PED_PIP_CHKBX
            FROM    ca.STG_MIS_CA_VEHICLE_COVERAGES
	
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