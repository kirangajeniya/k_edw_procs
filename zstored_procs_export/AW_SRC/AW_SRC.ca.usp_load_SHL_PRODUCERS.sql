-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_SHL_PRODUCERS


CREATE PROCEDURE ca.[usp_load_SHL_PRODUCERS]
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
    FROM    ca.SHL_PRODUCERS t
            INNER JOIN ca.STG_SHL_PRODUCERS s ON s.SPR_PRODUCER_CODE = t.SPR_PRODUCER_CODE

    INSERT  INTO ca.SHL_PRODUCERS
            ( SPR_ADDRESS_1 ,
              SPR_ADDRESS_2 ,
              SPR_ADDRESS_3 ,
              SPR_ADDRESS_4 ,
              SPR_AGREEMENT_PARENT ,
              SPR_BROK_AGRMNT ,
              SPR_CITY ,
              SPR_COUNTRY ,
              SPR_COUNTY ,
              SPR_DATE_CREATED ,
              SPR_DATE_MODIFIED ,
              SPR_DFU ,
              SPR_DIRECT_BILL_INDICATOR ,
              SPR_DISABLED_REASON ,
              SPR_DISTRI_DESIG ,
              SPR_DRAGON_ID ,
              SPR_EMAIL_ID ,
              SPR_ENO_PARENT ,
              SPR_ESTIMATED_DWP ,
              SPR_FAX ,
              SPR_FEIN_NUMBER ,
              SPR_INTERNAL_NAME ,
              SPR_INVOICE_FLAG ,
              SPR_IS_CONTACT_MANDATORY ,
              SPR_LEXISNEXIS_ACCOUNT ,
              SPR_LICENSE_ID ,
              SPR_LICENSE_PARENT ,
              SPR_MARKET_MANAGER ,
              SPR_NPN ,
              SPR_PARENT_PRODUCER ,
              SPR_PARTNER_COUNTY ,
              SPR_PARTNER_TYPE ,
              SPR_POSTAL_CODE ,
              SPR_PRINT_PREFERENCE_INDICATOR ,
              SPR_PRODUCER_CATEGORY ,
              SPR_PRODUCER_CLASS ,
              SPR_PRODUCER_CODE ,
              SPR_PRODUCER_EFF_DATE ,
              SPR_PRODUCER_GROUP ,
              SPR_PRODUCER_GROUP_ID ,
              SPR_PRODUCER_ID ,
              SPR_PRODUCER_NAME ,
              SPR_PRODUCER_NAME_1 ,
              SPR_PRODUCER_STATUS ,
              SPR_PRODUCER_TERM_DATE ,
              SPR_PRODUCER_TYPE ,
              SPR_STATE_PROVINCE ,
              SPR_SUB_AGENT ,
              SPR_SWEEP_INDICATOR ,
              SPR_TAX_STATE_PROVINCE ,
              SPR_TELEPHONE ,
              SPR_TERRITORY ,
              SPR_USER_CREATED ,
              SPR_USER_MODIFIED ,
              SPR_WEBSITE
            )
            SELECT  SPR_ADDRESS_1 ,
                    SPR_ADDRESS_2 ,
                    SPR_ADDRESS_3 ,
                    SPR_ADDRESS_4 ,
                    SPR_AGREEMENT_PARENT ,
                    SPR_BROK_AGRMNT ,
                    SPR_CITY ,
                    SPR_COUNTRY ,
                    SPR_COUNTY ,
                    SPR_DATE_CREATED ,
                    SPR_DATE_MODIFIED ,
                    SPR_DFU ,
                    SPR_DIRECT_BILL_INDICATOR ,
                    SPR_DISABLED_REASON ,
                    SPR_DISTRI_DESIG ,
                    SPR_DRAGON_ID ,
                    SPR_EMAIL_ID ,
                    SPR_ENO_PARENT ,
                    SPR_ESTIMATED_DWP ,
                    SPR_FAX ,
                    SPR_FEIN_NUMBER ,
                    SPR_INTERNAL_NAME ,
                    SPR_INVOICE_FLAG ,
                    SPR_IS_CONTACT_MANDATORY ,
                    SPR_LEXISNEXIS_ACCOUNT ,
                    SPR_LICENSE_ID ,
                    SPR_LICENSE_PARENT ,
                    SPR_MARKET_MANAGER ,
                    SPR_NPN ,
                    SPR_PARENT_PRODUCER ,
                    SPR_PARTNER_COUNTY ,
                    SPR_PARTNER_TYPE ,
                    SPR_POSTAL_CODE ,
                    SPR_PRINT_PREFERENCE_INDICATOR ,
                    SPR_PRODUCER_CATEGORY ,
                    SPR_PRODUCER_CLASS ,
                    SPR_PRODUCER_CODE ,
                    SPR_PRODUCER_EFF_DATE ,
                    SPR_PRODUCER_GROUP ,
                    SPR_PRODUCER_GROUP_ID ,
                    SPR_PRODUCER_ID ,
                    SPR_PRODUCER_NAME ,
                    SPR_PRODUCER_NAME_1 ,
                    SPR_PRODUCER_STATUS ,
                    SPR_PRODUCER_TERM_DATE ,
                    SPR_PRODUCER_TYPE ,
                    SPR_STATE_PROVINCE ,
                    SPR_SUB_AGENT ,
                    SPR_SWEEP_INDICATOR ,
                    SPR_TAX_STATE_PROVINCE ,
                    SPR_TELEPHONE ,
                    SPR_TERRITORY ,
                    SPR_USER_CREATED ,
                    SPR_USER_MODIFIED ,
                    SPR_WEBSITE
            FROM    ca.STG_SHL_PRODUCERS	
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