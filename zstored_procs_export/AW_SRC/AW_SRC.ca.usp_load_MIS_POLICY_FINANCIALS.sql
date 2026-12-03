-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_POLICY_FINANCIALS


CREATE PROCEDURE ca.[usp_load_MIS_POLICY_FINANCIALS]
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
    FROM    ca.MIS_POLICY_FINANCIALS t
            INNER JOIN ca.STG_MIS_POLICY_FINANCIALS s ON s.MPF_POLICY_REFERENCE = t.MPF_POLICY_REFERENCE

    INSERT  INTO ca.MIS_POLICY_FINANCIALS
            ( MPF_ID ,
              MPF_POLICY_REFERENCE ,
              MPF_STATE_CODE ,
              MPF_BILL_TYPE ,
              MPF_VALID_PAY_OPTION_ID ,
              MPF_COLLECTION_METHOD_ID ,
              MPF_CHANGED_PREMIUM ,
              MPF_CHANGED_COMM_PREMIUM ,
              MPF_FULL_TERM_PREMIUM ,
              MPF_ACCOUNT_NUMBER ,
              MPF_PAYOR_TYPE ,
              MPF_PAYOR_ID ,
              MPF_PAYOR_NAME ,
              MPF_PAYOR_ADDRESS_1 ,
              MPF_PAYOR_ADDRESS_2 ,
              MPF_PAYOR_CITY ,
              MPF_PAYOR_STATE ,
              MPF_PAYOR_ZIP ,
              MPF_PAYOR_PHONE ,
              MPF_COMM_PLAN_ID ,
              MPF_COMM_PERCENTAGE ,
              MPF_COMM_AMOUNT ,
              MPF_DEPOSIT_AMOUNT ,
              MPF_DEPOSIT_PERCENTAGE ,
              MPF_BILLING_EFFECTIVE_DATE ,
              MPF_DATE_CREATED ,
              MPF_USER_CREATED ,
              MPF_DATE_MODIFIED ,
              MPF_USER_MODIFIED ,
              MPF_COLLECTOR_METHOD_CODE ,
              MPF_PAYOR_NAME_2 ,
              MPF_PAYOR_ZIP_EXT ,
              MPF_EFT_TOKEN ,
              MPF_INTERFACE_ACCOUNT_NUMBER
            )
            SELECT  MPF_ID ,
                    MPF_POLICY_REFERENCE ,
                    MPF_STATE_CODE ,
                    MPF_BILL_TYPE ,
                    MPF_VALID_PAY_OPTION_ID ,
                    MPF_COLLECTION_METHOD_ID ,
                    MPF_CHANGED_PREMIUM ,
                    MPF_CHANGED_COMM_PREMIUM ,
                    MPF_FULL_TERM_PREMIUM ,
                    MPF_ACCOUNT_NUMBER ,
                    MPF_PAYOR_TYPE ,
                    MPF_PAYOR_ID ,
                    MPF_PAYOR_NAME ,
                    MPF_PAYOR_ADDRESS_1 ,
                    MPF_PAYOR_ADDRESS_2 ,
                    MPF_PAYOR_CITY ,
                    MPF_PAYOR_STATE ,
                    MPF_PAYOR_ZIP ,
                    MPF_PAYOR_PHONE ,
                    MPF_COMM_PLAN_ID ,
                    MPF_COMM_PERCENTAGE ,
                    MPF_COMM_AMOUNT ,
                    MPF_DEPOSIT_AMOUNT ,
                    MPF_DEPOSIT_PERCENTAGE ,
                    MPF_BILLING_EFFECTIVE_DATE ,
                    MPF_DATE_CREATED ,
                    MPF_USER_CREATED ,
                    MPF_DATE_MODIFIED ,
                    MPF_USER_MODIFIED ,
                    MPF_COLLECTOR_METHOD_CODE ,
                    MPF_PAYOR_NAME_2 ,
                    MPF_PAYOR_ZIP_EXT ,
                    MPF_EFT_TOKEN ,
                    MPF_INTERFACE_ACCOUNT_NUMBER
            FROM    ca.STG_MIS_POLICY_FINANCIALS 	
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