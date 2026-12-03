-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_COMPOSITE_RATING_GROUP


CREATE PROCEDURE ca.usp_load_MIS_COMPOSITE_RATING_GROUP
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
        FROM    ca.MIS_COMPOSITE_RATING_GROUP t
                INNER JOIN ca.STG_MIS_COMPOSITE_RATING_GROUP s ON s.MMN_ENTITY_REFERENCE = t.MMN_ENTITY_REFERENCE

        INSERT  INTO ca.MIS_COMPOSITE_RATING_GROUP
                ( MMN_GID ,
                  MMN_POLICY_COMPOSITE_RATING ,
                  MMN_ENTITY_TYPE ,
                  MMN_ADD_ENTITY_TYPE ,
                  MMN_MOD_ENTITY_TYPE ,
                  MMN_DEL_ENTITY_TYPE ,
                  MMN_ENTITY_REFERENCE ,
                  MMN_FK_COLUMN_NAME ,
                  MMN_FK_COLUMN_VALUE ,
                  MMN_ADD_ENTITY_REFERENCE ,
                  MMN_MOD_ENTITY_REFERENCE ,
                  MMN_DEL_ENTITY_REFERENCE ,
                  MMN_ENTITY_STATUS ,
                  MMN_ENTITY_IS_LOCKED ,
                  MMN_ID ,
                  MMN_DATE_CREATED ,
                  MMN_USER_CREATED ,
                  MMN_DATE_MODIFIED ,
                  MMN_USER_MODIFIED ,
                  MMN_DATE_DELETED ,
                  MMN_AUDIT_FLAG ,
                  MMN_GROUP_NO ,
                  MMN_GROUP_NAME ,
                  MMN_RISK_TYPE ,
                  MMN_COMPOSITE_RATING_BY ,
                  MMN_COMP_SPECIAL_CLASS ,
                  MMN_COMP_SPECIAL_CLASS_DESC ,
                  MMN_LOB_CA_COMPOSITE_RATING ,
                  MMN_LOB_GL_COMPOSITE_RATING ,
                  MMN_C_MINIMUM_PREMIUM ,
                  MMN_C_DEPOSIT_PREMIUM ,
                  MMN_COMP_RISK_CLASS
                )
                SELECT  MMN_GID ,
                        MMN_POLICY_COMPOSITE_RATING ,
                        MMN_ENTITY_TYPE ,
                        MMN_ADD_ENTITY_TYPE ,
                        MMN_MOD_ENTITY_TYPE ,
                        MMN_DEL_ENTITY_TYPE ,
                        MMN_ENTITY_REFERENCE ,
                        MMN_FK_COLUMN_NAME ,
                        MMN_FK_COLUMN_VALUE ,
                        MMN_ADD_ENTITY_REFERENCE ,
                        MMN_MOD_ENTITY_REFERENCE ,
                        MMN_DEL_ENTITY_REFERENCE ,
                        MMN_ENTITY_STATUS ,
                        MMN_ENTITY_IS_LOCKED ,
                        MMN_ID ,
                        MMN_DATE_CREATED ,
                        MMN_USER_CREATED ,
                        MMN_DATE_MODIFIED ,
                        MMN_USER_MODIFIED ,
                        MMN_DATE_DELETED ,
                        MMN_AUDIT_FLAG ,
                        MMN_GROUP_NO ,
                        MMN_GROUP_NAME ,
                        MMN_RISK_TYPE ,
                        MMN_COMPOSITE_RATING_BY ,
                        MMN_COMP_SPECIAL_CLASS ,
                        MMN_COMP_SPECIAL_CLASS_DESC ,
                        MMN_LOB_CA_COMPOSITE_RATING ,
                        MMN_LOB_GL_COMPOSITE_RATING ,
                        MMN_C_MINIMUM_PREMIUM ,
                        MMN_C_DEPOSIT_PREMIUM ,
                        MMN_COMP_RISK_CLASS
                FROM    ca.STG_MIS_COMPOSITE_RATING_GROUP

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
