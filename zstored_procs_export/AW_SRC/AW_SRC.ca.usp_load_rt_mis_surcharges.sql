-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_rt_mis_surcharges


CREATE PROCEDURE ca.usp_load_rt_mis_surcharges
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
        FROM    ca.rt_mis_surcharges t
                INNER JOIN ca.STG_rt_mis_surcharges s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.rt_mis_surcharges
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
                  OPTION_NO ,
                  IS_OPTION_SELECTED ,
                  DATE_DELETED ,
                  AUDIT_FLAG ,
                  NAME ,
                  TYPE ,
                  PRODUCT_CODE ,
                  LOB ,
                  STATE_CODE ,
                  CITY_CODE ,
                  ANNUAL_FEE ,
                  TRANSACTION_FEE ,
                  DEPOSIT_FEE ,
                  PREMIUM_BASIS ,
                  SURCHARGE_AMOUNT ,
                  IS_AMOUNT_IN_PERCENT ,
                  STAT_CODE ,
                  DES ,
                  FULL_TERM_FEE ,
                  TOTAL_FEE ,
                  TRANS_FEE_NOT_SUB_TO_AUDIT ,
                  NAME_UK ,
                  ANNUAL_STATEMENT_LINE ,
                  CITY_NAME ,
                  UNIT_COVERAGE ,
                  UNIT_NUMBER ,
                  UNIT_ID ,
                  WAIVED_FEE ,
                  WAIVE_INDICATOR ,
                  HANDLING_METHOD ,
                  WAIVED_SURCHARGE ,
                  WAIVED_TAX ,
                  WAIVED_COL_FEE ,
                  PRIOR_SURCHARGE_ADJUSTMENT ,
                  POLICY_WAIVED_SURCHARGE ,
                  LOB_CA_SURCHARGE ,
                  LOB_GL_SURCHARGE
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
                        OPTION_NO ,
                        IS_OPTION_SELECTED ,
                        DATE_DELETED ,
                        AUDIT_FLAG ,
                        NAME ,
                        TYPE ,
                        PRODUCT_CODE ,
                        LOB ,
                        STATE_CODE ,
                        CITY_CODE ,
                        ANNUAL_FEE ,
                        TRANSACTION_FEE ,
                        DEPOSIT_FEE ,
                        PREMIUM_BASIS ,
                        SURCHARGE_AMOUNT ,
                        IS_AMOUNT_IN_PERCENT ,
                        STAT_CODE ,
                        DES ,
                        FULL_TERM_FEE ,
                        TOTAL_FEE ,
                        TRANS_FEE_NOT_SUB_TO_AUDIT ,
                        NAME_UK ,
                        ANNUAL_STATEMENT_LINE ,
                        CITY_NAME ,
                        UNIT_COVERAGE ,
                        UNIT_NUMBER ,
                        UNIT_ID ,
                        WAIVED_FEE ,
                        WAIVE_INDICATOR ,
                        HANDLING_METHOD ,
                        WAIVED_SURCHARGE ,
                        WAIVED_TAX ,
                        WAIVED_COL_FEE ,
                        PRIOR_SURCHARGE_ADJUSTMENT ,
                        POLICY_WAIVED_SURCHARGE ,
                        LOB_CA_SURCHARGE ,
                        LOB_GL_SURCHARGE
                FROM    ca.STG_rt_mis_surcharges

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
