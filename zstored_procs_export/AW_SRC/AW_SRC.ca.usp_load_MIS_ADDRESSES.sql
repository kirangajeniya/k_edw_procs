-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_ADDRESSES


CREATE PROCEDURE ca.usp_load_MIS_ADDRESSES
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
    FROM    ca.MIS_ADDRESSES t
            INNER JOIN ca.STG_MIS_ADDRESSES s ON s.MAD_ENTITY_REFERENCE = t.MAD_ENTITY_REFERENCE

    INSERT  INTO ca.MIS_ADDRESSES
            ( MAD_GID ,
              MAD_ENTITY_TYPE ,
              MAD_ADD_ENTITY_TYPE ,
              MAD_MOD_ENTITY_TYPE ,
              MAD_DEL_ENTITY_TYPE ,
              MAD_ENTITY_REFERENCE ,
              MAD_FK_COLUMN_NAME ,
              MAD_FK_COLUMN_VALUE ,
              MAD_ADD_ENTITY_REFERENCE ,
              MAD_MOD_ENTITY_REFERENCE ,
              MAD_DEL_ENTITY_REFERENCE ,
              MAD_ENTITY_STATUS ,
              MAD_ENTITY_IS_LOCKED ,
              MAD_ID ,
              MAD_DATE_CREATED ,
              MAD_USER_CREATED ,
              MAD_DATE_MODIFIED ,
              MAD_USER_MODIFIED ,
              MAD_DATE_DELETED ,
              MAD_AUDIT_FLAG ,
              MAD_COUNTRY_CODE ,
              MAD_COUNTRY ,
              MAD_ADDRESS_TYPE ,
              MAD_LINE_1 ,
              MAD_LINE_2 ,
              MAD_CITY ,
              MAD_STATE_CODE ,
              MAD_STATE_DESC ,
              MAD_ZIP_CODE ,
              MAD_PROVINCE ,
              MAD_POSTAL_CODE ,
              MAD_COUNTY ,
              MAD_REGION_CODE ,
              MAD_TOWNSHIP ,
              MAD_LONGITUDE ,
              MAD_LATITUDE ,
              MAD_CITY_CODE ,
              MAD_MASTER_RECORD_GID ,
              MAD_GEO_REF_ID ,
              MAD_SYS_START_DATE ,
              MAD_SYS_END_DATE ,
              MAD_SYS_IS_AUDITABLE ,
              MAD_SYS_IS_SPLIT_ON_AUDIT ,
              MAD_SYS_EXPOSURE_IS_UNITS ,
              MAD_SYS_PRORATA ,
              MAD_ZIP_EXTENSION ,
              MAD_LOCATION_ADDRESS ,
              MAD_INSURED_ADDRESS ,
              MAD_PRODUCER_ADDRESS ,
              MAD_LOSS_PAYEE_ADDRESS ,
              MAD_BROKER_ADDRESS ,
              MAD_BROKER_PRODUCER_ADDRESS ,
              MAD_DRIVER_ADDRESS ,
              MAD_ADDNL_ADDRESS ,
              MAD_BILLING_ADDRESS ,
              MAD_PIOR_AGENCY_ADDRESS ,
              MAD_VEHICLE_ADDRESS ,
              MAD_MOTOR_ADDRESS ,
              MAD_CONTRACT_MAIL_ADD ,
              MAD_RR_CONTRACT_MAIL_ADD ,
              MAD_NY_CONTRACT_MAIL_ADD ,
              MAD_INSURED_AW_MAIL_ADD ,
              MAD_C_VEH_ADD_LOC_NO ,
              MAD_C_SURPLUS_ADDRESS ,
              MAD_ADD_INT_SITE_ADDRESS ,
              MAD_POLICY_MAIL_ADDR_FK ,
              MAD_STATUS_CODE ,
              MAD_REQUEST_ID ,
              MAD_RESPONSE_RECEIVED ,
              MAD_SUGG_ADD ,
              MAD_ACPT_NEWADD ,
              MAD_DUMMY_STATE_DESC ,
              MAD_DUMMY_STATUS_CODE ,
              MAD_D_GEO_RANGE_IND
            )
            SELECT  MAD_GID ,
                    MAD_ENTITY_TYPE ,
                    MAD_ADD_ENTITY_TYPE ,
                    MAD_MOD_ENTITY_TYPE ,
                    MAD_DEL_ENTITY_TYPE ,
                    MAD_ENTITY_REFERENCE ,
                    MAD_FK_COLUMN_NAME ,
                    MAD_FK_COLUMN_VALUE ,
                    MAD_ADD_ENTITY_REFERENCE ,
                    MAD_MOD_ENTITY_REFERENCE ,
                    MAD_DEL_ENTITY_REFERENCE ,
                    MAD_ENTITY_STATUS ,
                    MAD_ENTITY_IS_LOCKED ,
                    MAD_ID ,
                    MAD_DATE_CREATED ,
                    MAD_USER_CREATED ,
                    MAD_DATE_MODIFIED ,
                    MAD_USER_MODIFIED ,
                    MAD_DATE_DELETED ,
                    MAD_AUDIT_FLAG ,
                    MAD_COUNTRY_CODE ,
                    MAD_COUNTRY ,
                    MAD_ADDRESS_TYPE ,
                    MAD_LINE_1 ,
                    MAD_LINE_2 ,
                    MAD_CITY ,
                    MAD_STATE_CODE ,
                    MAD_STATE_DESC ,
                    MAD_ZIP_CODE ,
                    MAD_PROVINCE ,
                    MAD_POSTAL_CODE ,
                    MAD_COUNTY ,
                    MAD_REGION_CODE ,
                    MAD_TOWNSHIP ,
                    MAD_LONGITUDE ,
                    MAD_LATITUDE ,
                    MAD_CITY_CODE ,
                    MAD_MASTER_RECORD_GID ,
                    MAD_GEO_REF_ID ,
                    MAD_SYS_START_DATE ,
                    MAD_SYS_END_DATE ,
                    MAD_SYS_IS_AUDITABLE ,
                    MAD_SYS_IS_SPLIT_ON_AUDIT ,
                    MAD_SYS_EXPOSURE_IS_UNITS ,
                    MAD_SYS_PRORATA ,
                    MAD_ZIP_EXTENSION ,
                    MAD_LOCATION_ADDRESS ,
                    MAD_INSURED_ADDRESS ,
                    MAD_PRODUCER_ADDRESS ,
                    MAD_LOSS_PAYEE_ADDRESS ,
                    MAD_BROKER_ADDRESS ,
                    MAD_BROKER_PRODUCER_ADDRESS ,
                    MAD_DRIVER_ADDRESS ,
                    MAD_ADDNL_ADDRESS ,
                    MAD_BILLING_ADDRESS ,
                    MAD_PIOR_AGENCY_ADDRESS ,
                    MAD_VEHICLE_ADDRESS ,
                    MAD_MOTOR_ADDRESS ,
                    MAD_CONTRACT_MAIL_ADD ,
                    MAD_RR_CONTRACT_MAIL_ADD ,
                    MAD_NY_CONTRACT_MAIL_ADD ,
                    MAD_INSURED_AW_MAIL_ADD ,
                    MAD_C_VEH_ADD_LOC_NO ,
                    MAD_C_SURPLUS_ADDRESS ,
                    MAD_ADD_INT_SITE_ADDRESS ,
                    MAD_POLICY_MAIL_ADDR_FK ,
                    MAD_STATUS_CODE ,
                    MAD_REQUEST_ID ,
                    MAD_RESPONSE_RECEIVED ,
                    MAD_SUGG_ADD ,
                    MAD_ACPT_NEWADD ,
                    MAD_DUMMY_STATE_DESC ,
                    MAD_DUMMY_STATUS_CODE ,
                    MAD_D_GEO_RANGE_IND
            FROM    ca.STG_MIS_ADDRESSES
	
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