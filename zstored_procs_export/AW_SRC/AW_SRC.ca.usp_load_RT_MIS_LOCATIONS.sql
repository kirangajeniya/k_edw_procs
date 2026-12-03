-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_LOCATIONS


CREATE PROCEDURE ca.[usp_load_RT_MIS_LOCATIONS]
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
        FROM    ca.RT_MIS_LOCATIONS t
                INNER JOIN ca.STG_RT_MIS_LOCATIONS s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_LOCATIONS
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
                  LOCATION_NO ,
                  NAME ,
                  DESCRIPTION ,
                  COUNTY ,
                  RISK_LOCATION_CODE ,
                  EARTHQUAKE_ZONE ,
                  TAX_TYPE_CODE ,
                  FIRE_DISTRICT ,
                  FIREDIST_CODE ,
                  FIRE_STATION ,
                  PHONE_INFO ,
                  EMAIL_INFO ,
                  WEBSITE_INFO ,
                  SUBLIMIT ,
                  INDOOR_VALUES ,
                  FLOOD_HAZARD ,
                  WIND_HAZARD ,
                  HAIL_HAZARD ,
                  UNSECURED_LOT_EXCLUSION ,
                  FLOOD_EXCLUSION ,
                  WEATHER_EXCLUSION ,
                  TERRITORY_CODE ,
                  TERRITORY_DESCRIPTION ,
                  THEFT_INDEX ,
                  INTEREST ,
                  DIST_FIRE_DEPT ,
                  DIST_FIRE_HYDRANT ,
                  COPY_MAILING_ADDRESS ,
                  POLICY_LOCATION ,
                  INSURED_LOCATION ,
                  FUNGUS_LABLE ,
                  SEPRATE_LMT_APPLIES ,
                  RISK_TAX_CODE ,
                  RISK_COUNTY_CODE ,
                  LIAB_HAZARD_LEAD ,
                  UNIT_BUILT_PRIOR_1979 ,
                  UNIT_BUILT_AFTER_1979 ,
                  LEAD_LAW ,
                  LEAD_COMPLIANT ,
                  LEAD_POISION_COV_PROV ,
                  LEAD_COMPLIANCE_LEVEL ,
                  LEAD_POISION_COV_CODE ,
                  COMPOSITE_RATING_GROUP_NO ,
                  FUNGUS_WR_DR_BACTERIA ,
                  MASTER_RECORD_GID ,
                  MAIN_LOCATION ,
                  COMP_RATING_GROUP_NAME ,
                  HEADING_COMPOSITE_RATING ,
                  SYS_START_DATE ,
                  SYS_END_DATE ,
                  SYS_IS_AUDITABLE ,
                  SYS_IS_SPLIT_ON_AUDIT ,
                  SYS_EXPOSURE_IS_UNITS ,
                  SYS_PRORATA ,
                  WAIVED_PREMIUM ,
                  WAIVE_INDICATOR ,
                  PREM_COM_RED_FACTOR ,
                  COMMISSIONABLE_PREMIUM ,
                  PRIOR_WAIVED_ADJUSTMENT ,
                  HEADING_MANUAL_FTR ,
                  OVERRIDE_MANUAL_FTR ,
                  LIABILITY_MANUAL_FTR ,
                  PHYSICAL_DMGE_MANUAL_FTR ,
                  MANUAL_FTR ,
                  BGI_MANUAL_FTR ,
                  BGII_MANUAL_FTR ,
                  SPECIAL_MANUAL_FTR ,
                  EARTHQUAKE_MAN_FTR ,
                  TERROR_MANUAL_FTR ,
                  IS_COV_MANUALLY_RATED ,
                  COMM_ANNUAL_PREMIUM ,
                  COMM_FULL_TERM_PREM ,
                  IS_COV_PRORATED ,
                  MUNICIPALITY_NAME ,
                  FIRE_CODE ,
                  POLICE_CODE ,
                  LOB_CA_LOCATIONS ,
                  LOB_GL_LOCATIONS ,
                  CONTRACT_OR_PROJECT ,
                  STATISTICAL_CODE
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
                        LOCATION_NO ,
                        NAME ,
                        DESCRIPTION ,
                        COUNTY ,
                        RISK_LOCATION_CODE ,
                        EARTHQUAKE_ZONE ,
                        TAX_TYPE_CODE ,
                        FIRE_DISTRICT ,
                        FIREDIST_CODE ,
                        FIRE_STATION ,
                        PHONE_INFO ,
                        EMAIL_INFO ,
                        WEBSITE_INFO ,
                        SUBLIMIT ,
                        INDOOR_VALUES ,
                        FLOOD_HAZARD ,
                        WIND_HAZARD ,
                        HAIL_HAZARD ,
                        UNSECURED_LOT_EXCLUSION ,
                        FLOOD_EXCLUSION ,
                        WEATHER_EXCLUSION ,
                        TERRITORY_CODE ,
                        TERRITORY_DESCRIPTION ,
                        THEFT_INDEX ,
                        INTEREST ,
                        DIST_FIRE_DEPT ,
                        DIST_FIRE_HYDRANT ,
                        COPY_MAILING_ADDRESS ,
                        POLICY_LOCATION ,
                        INSURED_LOCATION ,
                        FUNGUS_LABLE ,
                        SEPRATE_LMT_APPLIES ,
                        RISK_TAX_CODE ,
                        RISK_COUNTY_CODE ,
                        LIAB_HAZARD_LEAD ,
                        UNIT_BUILT_PRIOR_1979 ,
                        UNIT_BUILT_AFTER_1979 ,
                        LEAD_LAW ,
                        LEAD_COMPLIANT ,
                        LEAD_POISION_COV_PROV ,
                        LEAD_COMPLIANCE_LEVEL ,
                        LEAD_POISION_COV_CODE ,
                        COMPOSITE_RATING_GROUP_NO ,
                        FUNGUS_WR_DR_BACTERIA ,
                        MASTER_RECORD_GID ,
                        MAIN_LOCATION ,
                        COMP_RATING_GROUP_NAME ,
                        HEADING_COMPOSITE_RATING ,
                        SYS_START_DATE ,
                        SYS_END_DATE ,
                        SYS_IS_AUDITABLE ,
                        SYS_IS_SPLIT_ON_AUDIT ,
                        SYS_EXPOSURE_IS_UNITS ,
                        SYS_PRORATA ,
                        WAIVED_PREMIUM ,
                        WAIVE_INDICATOR ,
                        PREM_COM_RED_FACTOR ,
                        COMMISSIONABLE_PREMIUM ,
                        PRIOR_WAIVED_ADJUSTMENT ,
                        HEADING_MANUAL_FTR ,
                        OVERRIDE_MANUAL_FTR ,
                        LIABILITY_MANUAL_FTR ,
                        PHYSICAL_DMGE_MANUAL_FTR ,
                        MANUAL_FTR ,
                        BGI_MANUAL_FTR ,
                        BGII_MANUAL_FTR ,
                        SPECIAL_MANUAL_FTR ,
                        EARTHQUAKE_MAN_FTR ,
                        TERROR_MANUAL_FTR ,
                        IS_COV_MANUALLY_RATED ,
                        COMM_ANNUAL_PREMIUM ,
                        COMM_FULL_TERM_PREM ,
                        IS_COV_PRORATED ,
                        MUNICIPALITY_NAME ,
                        FIRE_CODE ,
                        POLICE_CODE ,
                        LOB_CA_LOCATIONS ,
                        LOB_GL_LOCATIONS ,
                        CONTRACT_OR_PROJECT ,
                        STATISTICAL_CODE
                FROM    ca.STG_RT_MIS_LOCATIONS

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

