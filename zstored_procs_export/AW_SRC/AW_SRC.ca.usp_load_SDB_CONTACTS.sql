-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_SDB_CONTACTS


CREATE PROCEDURE ca.[usp_load_SDB_CONTACTS]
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
    FROM    ca.SDB_CONTACTS t
            INNER JOIN ca.STG_SDB_CONTACTS s ON s.SCO_ID = t.SCO_ID

    INSERT  INTO ca.SDB_CONTACTS
            ( SCO_ACTIVE ,
              SCO_ANNUAL_REVENUE ,
              SCO_BUSINESS_SINCE ,
              SCO_BUSINESS_TYPE ,
              SCO_CODE ,
              SCO_COMPANY ,
              SCO_CON_EFF_DATE ,
              SCO_CON_TERMINATION_DATE ,
              SCO_DATE_CREATED ,
              SCO_DATE_MODIFIED ,
              SCO_DATE_OF_BIRTH ,
              SCO_DB_RATING ,
              SCO_DISABLED_REASON ,
              SCO_DOING_BUSINESS_AS ,
              SCO_DRAGON_PRODUCER_CONTACT_ID ,
              SCO_EMAIL ,
              SCO_FAX ,
              SCO_FIRST_NAME ,
              SCO_GENDER ,
              SCO_ID ,
              SCO_LANGUAGE ,
              SCO_LAST_NAME ,
              SCO_MARITAL_STATUS ,
              SCO_MIDDLE_NAME ,
              SCO_NAME_TYPE ,
              SCO_NPN ,
              SCO_NUMBER_DEPENDANTS ,
              SCO_NUMBER_EMPLOYEES ,
              SCO_OCCUPATION ,
              SCO_PHONE_1 ,
              SCO_PHONE_1_EXT ,
              SCO_PHONE_2 ,
              SCO_PHONE_2_EXT ,
              SCO_ROLE ,
              SCO_SSN ,
              SCO_STOCK_MARKET ,
              SCO_STOCK_TRADING_SYMBOL ,
              SCO_SUFFIX ,
              SCO_TAX_ID ,
              SCO_TITLE ,
              SCO_URL ,
              SCO_USER_CREATED ,
              SCO_USER_MODIFIED
            )
            SELECT  SCO_ACTIVE ,
                    SCO_ANNUAL_REVENUE ,
                    SCO_BUSINESS_SINCE ,
                    SCO_BUSINESS_TYPE ,
                    SCO_CODE ,
                    SCO_COMPANY ,
                    SCO_CON_EFF_DATE ,
                    SCO_CON_TERMINATION_DATE ,
                    SCO_DATE_CREATED ,
                    SCO_DATE_MODIFIED ,
                    SCO_DATE_OF_BIRTH ,
                    SCO_DB_RATING ,
                    SCO_DISABLED_REASON ,
                    SCO_DOING_BUSINESS_AS ,
                    SCO_DRAGON_PRODUCER_CONTACT_ID ,
                    SCO_EMAIL ,
                    SCO_FAX ,
                    SCO_FIRST_NAME ,
                    SCO_GENDER ,
                    SCO_ID ,
                    SCO_LANGUAGE ,
                    SCO_LAST_NAME ,
                    SCO_MARITAL_STATUS ,
                    SCO_MIDDLE_NAME ,
                    SCO_NAME_TYPE ,
                    SCO_NPN ,
                    SCO_NUMBER_DEPENDANTS ,
                    SCO_NUMBER_EMPLOYEES ,
                    SCO_OCCUPATION ,
                    SCO_PHONE_1 ,
                    SCO_PHONE_1_EXT ,
                    SCO_PHONE_2 ,
                    SCO_PHONE_2_EXT ,
                    SCO_ROLE ,
                    SCO_SSN ,
                    SCO_STOCK_MARKET ,
                    SCO_STOCK_TRADING_SYMBOL ,
                    SCO_SUFFIX ,
                    SCO_TAX_ID ,
                    SCO_TITLE ,
                    SCO_URL ,
                    SCO_USER_CREATED ,
                    SCO_USER_MODIFIED
            FROM    ca.STG_SDB_CONTACTS	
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