-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_CA_SCHEDULE_RATING


CREATE PROCEDURE ca.usp_load_MIS_CA_SCHEDULE_RATING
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
    FROM    ca.MIS_CA_SCHEDULE_RATING t
            INNER JOIN ca.STG_MIS_CA_SCHEDULE_RATING s ON s.SCR_GID = t.SCR_GID

    INSERT  INTO ca.MIS_CA_SCHEDULE_RATING
            ( SCR_GID ,
              SCR_SCHEDULE_RATING_COV ,
              SCR_ENTITY_TYPE ,
              SCR_ADD_ENTITY_TYPE ,
              SCR_MOD_ENTITY_TYPE ,
              SCR_DEL_ENTITY_TYPE ,
              SCR_ENTITY_REFERENCE ,
              SCR_FK_COLUMN_NAME ,
              SCR_FK_COLUMN_VALUE ,
              SCR_ADD_ENTITY_REFERENCE ,
              SCR_MOD_ENTITY_REFERENCE ,
              SCR_DEL_ENTITY_REFERENCE ,
              SCR_ENTITY_STATUS ,
              SCR_ENTITY_IS_LOCKED ,
              SCR_ID ,
              SCR_DATE_CREATED ,
              SCR_USER_CREATED ,
              SCR_DATE_MODIFIED ,
              SCR_USER_MODIFIED ,
              SCR_DATE_DELETED ,
              SCR_AUDIT_FLAG ,
              SCR_DISPLAY_ORDER ,
              SCR_FACTOR_TYPE ,
              SCR_MIN_VALUE ,
              SCR_MAX_VALUE ,
              SCR_DEFAULT_VALUE ,
              SCR_OVERRIDE_MODIFIER ,
              SCR_OVERRIDE_REASON ,
              SCR_EXPENCE_REDUCTION ,
              SCR_TOTAL_MODIFIER ,
              SCR_SCHDL_UK_NAME ,
              SCR_RISK_STATE ,
              SCR_CUST_MIN ,
              SCR_CUST_MAX ,
              SCR_PRI_OVERRIDE_MODIFIER ,
              SCR_ELIGIBILITY_MSG ,
              SCR_FACTOR_MSG ,
              SCR_SCH_RATE_FACTOR
            )
            SELECT  SCR_GID ,
                    SCR_SCHEDULE_RATING_COV ,
                    SCR_ENTITY_TYPE ,
                    SCR_ADD_ENTITY_TYPE ,
                    SCR_MOD_ENTITY_TYPE ,
                    SCR_DEL_ENTITY_TYPE ,
                    SCR_ENTITY_REFERENCE ,
                    SCR_FK_COLUMN_NAME ,
                    SCR_FK_COLUMN_VALUE ,
                    SCR_ADD_ENTITY_REFERENCE ,
                    SCR_MOD_ENTITY_REFERENCE ,
                    SCR_DEL_ENTITY_REFERENCE ,
                    SCR_ENTITY_STATUS ,
                    SCR_ENTITY_IS_LOCKED ,
                    SCR_ID ,
                    SCR_DATE_CREATED ,
                    SCR_USER_CREATED ,
                    SCR_DATE_MODIFIED ,
                    SCR_USER_MODIFIED ,
                    SCR_DATE_DELETED ,
                    SCR_AUDIT_FLAG ,
                    SCR_DISPLAY_ORDER ,
                    SCR_FACTOR_TYPE ,
                    SCR_MIN_VALUE ,
                    SCR_MAX_VALUE ,
                    SCR_DEFAULT_VALUE ,
                    SCR_OVERRIDE_MODIFIER ,
                    SCR_OVERRIDE_REASON ,
                    SCR_EXPENCE_REDUCTION ,
                    SCR_TOTAL_MODIFIER ,
                    SCR_SCHDL_UK_NAME ,
                    SCR_RISK_STATE ,
                    SCR_CUST_MIN ,
                    SCR_CUST_MAX ,
                    SCR_PRI_OVERRIDE_MODIFIER ,
                    SCR_ELIGIBILITY_MSG ,
                    SCR_FACTOR_MSG ,
                    SCR_SCH_RATE_FACTOR
            FROM    ca.STG_MIS_CA_SCHEDULE_RATING
	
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