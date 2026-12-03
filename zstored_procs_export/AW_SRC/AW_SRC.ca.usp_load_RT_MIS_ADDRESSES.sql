-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_ADDRESSES


CREATE PROCEDURE ca.[usp_load_RT_MIS_ADDRESSES]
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
        FROM    ca.RT_MIS_ADDRESSES t
                INNER JOIN ca.STG_RT_MIS_ADDRESSES s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_ADDRESSES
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
                  COUNTRY_CODE ,
                  COUNTRY ,
                  ADDRESS_TYPE ,
                  LINE_1 ,
                  LINE_2 ,
                  CITY ,
                  STATE_CODE ,
                  STATE_DESC ,
                  ZIP_CODE ,
                  PROVINCE ,
                  POSTAL_CODE ,
                  COUNTY ,
                  REGION_CODE ,
                  TOWNSHIP ,
                  LONGITUDE ,
                  LATITUDE ,
                  CITY_CODE ,
                  LOCATION_ADDRESS ,
                  PRODUCER_ADDRESS ,
                  INSURED_ADDRESS ,
                  LOSS_PAYEE_ADDRESS ,
                  BROKER_ADDRESS ,
                  BROKER_PRODUCER_ADDRESS ,
                  DRIVER_ADDRESS ,
                  ADDNL_ADDRESS ,
                  MASTER_RECORD_GID ,
                  GEO_REF_ID ,
                  SYS_START_DATE ,
                  SYS_END_DATE ,
                  SYS_IS_AUDITABLE ,
                  SYS_IS_SPLIT_ON_AUDIT ,
                  SYS_EXPOSURE_IS_UNITS ,
                  SYS_PRORATA ,
                  PIOR_AGENCY_ADDRESS ,
                  ZIP_EXTENSION ,
                  BILLING_ADDRESS ,
                  VEHICLE_ADDRESS ,
                  MOTOR_ADDRESS ,
                  CONTRACT_MAIL_ADD ,
                  RR_CONTRACT_MAIL_ADD ,
                  NY_CONTRACT_MAIL_ADD ,
                  INSURED_AW_MAIL_ADD ,
                  C_VEH_ADD_LOC_NO ,
                  C_SURPLUS_ADDRESS ,
                  ADD_INT_SITE_ADDRESS ,
                  POLICY_MAIL_ADDR_FK ,
                  STATUS_CODE ,
                  REQUEST_ID ,
                  RESPONSE_RECEIVED ,
                  SUGG_ADD ,
                  ACPT_NEWADD ,
                  DUMMY_STATE_DESC ,
                  DUMMY_STATUS_CODE ,
                  D_GEO_RANGE_IND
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
                        COUNTRY_CODE ,
                        COUNTRY ,
                        ADDRESS_TYPE ,
                        LINE_1 ,
                        LINE_2 ,
                        CITY ,
                        STATE_CODE ,
                        STATE_DESC ,
                        ZIP_CODE ,
                        PROVINCE ,
                        POSTAL_CODE ,
                        COUNTY ,
                        REGION_CODE ,
                        TOWNSHIP ,
                        LONGITUDE ,
                        LATITUDE ,
                        CITY_CODE ,
                        LOCATION_ADDRESS ,
                        PRODUCER_ADDRESS ,
                        INSURED_ADDRESS ,
                        LOSS_PAYEE_ADDRESS ,
                        BROKER_ADDRESS ,
                        BROKER_PRODUCER_ADDRESS ,
                        DRIVER_ADDRESS ,
                        ADDNL_ADDRESS ,
                        MASTER_RECORD_GID ,
                        GEO_REF_ID ,
                        SYS_START_DATE ,
                        SYS_END_DATE ,
                        SYS_IS_AUDITABLE ,
                        SYS_IS_SPLIT_ON_AUDIT ,
                        SYS_EXPOSURE_IS_UNITS ,
                        SYS_PRORATA ,
                        PIOR_AGENCY_ADDRESS ,
                        ZIP_EXTENSION ,
                        BILLING_ADDRESS ,
                        VEHICLE_ADDRESS ,
                        MOTOR_ADDRESS ,
                        CONTRACT_MAIL_ADD ,
                        RR_CONTRACT_MAIL_ADD ,
                        NY_CONTRACT_MAIL_ADD ,
                        INSURED_AW_MAIL_ADD ,
                        C_VEH_ADD_LOC_NO ,
                        C_SURPLUS_ADDRESS ,
                        ADD_INT_SITE_ADDRESS ,
                        POLICY_MAIL_ADDR_FK ,
                        STATUS_CODE ,
                        REQUEST_ID ,
                        RESPONSE_RECEIVED ,
                        SUGG_ADD ,
                        ACPT_NEWADD ,
                        DUMMY_STATE_DESC ,
                        DUMMY_STATUS_CODE ,
                        D_GEO_RANGE_IND
                FROM    ca.STG_RT_MIS_ADDRESSES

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
