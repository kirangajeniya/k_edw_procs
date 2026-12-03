-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_COMP_RATING_SUMMARY


CREATE PROCEDURE ca.usp_load_MIS_COMP_RATING_SUMMARY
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
        FROM    ca.MIS_COMP_RATING_SUMMARY t
                INNER JOIN ca.STG_MIS_COMP_RATING_SUMMARY s ON s.MMY_ENTITY_REFERENCE= t.MMY_ENTITY_REFERENCE

        INSERT  INTO ca.MIS_COMP_RATING_SUMMARY
                ( MMY_GID ,
                  MMY_ENTITY_TYPE ,
                  MMY_ADD_ENTITY_TYPE ,
                  MMY_MOD_ENTITY_TYPE ,
                  MMY_DEL_ENTITY_TYPE ,
                  MMY_ENTITY_REFERENCE ,
                  MMY_FK_COLUMN_NAME ,
                  MMY_FK_COLUMN_VALUE ,
                  MMY_ADD_ENTITY_REFERENCE ,
                  MMY_MOD_ENTITY_REFERENCE ,
                  MMY_DEL_ENTITY_REFERENCE ,
                  MMY_ENTITY_STATUS ,
                  MMY_ENTITY_IS_LOCKED ,
                  MMY_ID ,
                  MMY_DATE_CREATED ,
                  MMY_USER_CREATED ,
                  MMY_DATE_MODIFIED ,
                  MMY_USER_MODIFIED ,
                  MMY_DATE_DELETED ,
                  MMY_AUDIT_FLAG ,
                  MMY_COVERAGE_TYPE ,
                  MMY_EXPOSURE_BASE ,
                  MMY_EXPOSURE_UNIT ,
                  MMY_EXPOSURE ,
                  MMY_AUDITED_EXPOSURE ,
                  MMY_COMPOSITE_RATE ,
                  MMY_OVERRIDE_COMPOSITE_RATE ,
                  MMY_OVERRIDE_REASON ,
                  MMY_COMP_RATE_FORMULA ,
                  MMY_EXPOSURE_BASE_INDICATOR ,
                  MMY_SYS_START_DATE ,
                  MMY_SYS_END_DATE ,
                  MMY_SYS_EXPOSURE_IS_UNITS ,
                  MMY_SYS_PRORATA ,
                  MMY_SYS_IS_AUDITABLE ,
                  MMY_SYS_IS_SPLIT_ON_AUDIT ,
                  MMY_EXPOSURE_COMMENT ,
                  MMY_IS_EXPOSURE_DOLLAR ,
                  MMY_COMP_RATING_COV_SUMMARY ,
                  MMY_COMP_RISK_CLASS_CODE
                )
                SELECT  MMY_GID ,
                        MMY_ENTITY_TYPE ,
                        MMY_ADD_ENTITY_TYPE ,
                        MMY_MOD_ENTITY_TYPE ,
                        MMY_DEL_ENTITY_TYPE ,
                        MMY_ENTITY_REFERENCE ,
                        MMY_FK_COLUMN_NAME ,
                        MMY_FK_COLUMN_VALUE ,
                        MMY_ADD_ENTITY_REFERENCE ,
                        MMY_MOD_ENTITY_REFERENCE ,
                        MMY_DEL_ENTITY_REFERENCE ,
                        MMY_ENTITY_STATUS ,
                        MMY_ENTITY_IS_LOCKED ,
                        MMY_ID ,
                        MMY_DATE_CREATED ,
                        MMY_USER_CREATED ,
                        MMY_DATE_MODIFIED ,
                        MMY_USER_MODIFIED ,
                        MMY_DATE_DELETED ,
                        MMY_AUDIT_FLAG ,
                        MMY_COVERAGE_TYPE ,
                        MMY_EXPOSURE_BASE ,
                        MMY_EXPOSURE_UNIT ,
                        MMY_EXPOSURE ,
                        MMY_AUDITED_EXPOSURE ,
                        MMY_COMPOSITE_RATE ,
                        MMY_OVERRIDE_COMPOSITE_RATE ,
                        MMY_OVERRIDE_REASON ,
                        MMY_COMP_RATE_FORMULA ,
                        MMY_EXPOSURE_BASE_INDICATOR ,
                        MMY_SYS_START_DATE ,
                        MMY_SYS_END_DATE ,
                        MMY_SYS_EXPOSURE_IS_UNITS ,
                        MMY_SYS_PRORATA ,
                        MMY_SYS_IS_AUDITABLE ,
                        MMY_SYS_IS_SPLIT_ON_AUDIT ,
                        MMY_EXPOSURE_COMMENT ,
                        MMY_IS_EXPOSURE_DOLLAR ,
                        MMY_COMP_RATING_COV_SUMMARY ,
                        MMY_COMP_RISK_CLASS_CODE
                FROM    ca.STG_MIS_COMP_RATING_SUMMARY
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
