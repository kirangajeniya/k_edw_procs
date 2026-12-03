-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_C_SUBMISSION


CREATE PROCEDURE ca.[usp_load_RT_MIS_C_SUBMISSION]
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
        FROM    ca.RT_MIS_C_SUBMISSION t
                INNER JOIN ca.STG_RT_MIS_C_SUBMISSION s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_C_SUBMISSION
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
                  AUDIT_FLAG ,
                  DATE_DELETED ,
                  C_COMPANY_NAME ,
                  C_EXPIRATION_DATE ,
                  C_EFFECTIVE_DATE ,
                  C_AUDIT_FREQUENCY ,
                  C_DEPOSIT_PERCENTAGE ,
                  C_CONTROL_DATE ,
                  C_OVERRIDE_DEPOSIT_PCT ,
                  C_UNDERWRITER_NAME ,
                  C_UNDERWRITER_CODE ,
                  C_PROD_INFO_LABEL ,
                  C_DATE_RECVED ,
                  C_TIME_RECVED ,
                  C_COMPANY_CODE ,
                  C_PRODUCT_CODE ,
                  C_PRODUCT_NAME ,
                  C_SUBMISSION_NAME ,
                  C_HEADING_AGENCY ,
                  C_HEAD_ACC_INFO ,
                  C_SUBMISSION_TYPE ,
                  C_SUBMISSION_STATUS ,
                  C_QUOTE_NUMBER ,
                  C_BUSINESS_TYPE ,
                  C_TRANS_TYPE ,
                  C_ACC_COORDINATOR ,
                  C_BRANCH_NAME ,
                  C_SUB_PROGRAM ,
                  C_DEFNS_INSD_OUTSD ,
                  C_PRODUCT_SEG ,
                  C_DECL_REASON ,
                  C_SUBMISSION_NO ,
                  C_PLAN_GROUP ,
                  C_GOAL_GROUP ,
                  C_COGNOS_PLAN_GROUP ,
                  C_REVISION_NUMBER ,
                  C_OLD_ENTITY_REFERENCE ,
                  C_RENEWAL_COUNTER ,
                  C_NEW_ENTITY_TYPE ,
                  C_OLD_ENTITY_TYPE ,
                  C_NEW_ENTITY_REFERENCE ,
                  C_ORG_ENTITY_REFERENCE ,
                  C_SUBMISSION_ID ,
                  C_MARKET_GROUP_DES ,
                  C_MARKET_SEGMENT_CODE ,
                  C_BRANCH_ADDRESS ,
                  C_BRANCH_CONTACT ,
                  C_HEAD_STATUS_SECTION ,
                  C_PRODUCT_VERSION ,
                  C_CUSTOM_PACK_VERSION ,
                  C_SUBMISSION_NOTES ,
                  MIC_VERSION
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
                        AUDIT_FLAG ,
                        DATE_DELETED ,
                        C_COMPANY_NAME ,
                        C_EXPIRATION_DATE ,
                        C_EFFECTIVE_DATE ,
                        C_AUDIT_FREQUENCY ,
                        C_DEPOSIT_PERCENTAGE ,
                        C_CONTROL_DATE ,
                        C_OVERRIDE_DEPOSIT_PCT ,
                        C_UNDERWRITER_NAME ,
                        C_UNDERWRITER_CODE ,
                        C_PROD_INFO_LABEL ,
                        C_DATE_RECVED ,
                        C_TIME_RECVED ,
                        C_COMPANY_CODE ,
                        C_PRODUCT_CODE ,
                        C_PRODUCT_NAME ,
                        C_SUBMISSION_NAME ,
                        C_HEADING_AGENCY ,
                        C_HEAD_ACC_INFO ,
                        C_SUBMISSION_TYPE ,
                        C_SUBMISSION_STATUS ,
                        C_QUOTE_NUMBER ,
                        C_BUSINESS_TYPE ,
                        C_TRANS_TYPE ,
                        C_ACC_COORDINATOR ,
                        C_BRANCH_NAME ,
                        C_SUB_PROGRAM ,
                        C_DEFNS_INSD_OUTSD ,
                        C_PRODUCT_SEG ,
                        C_DECL_REASON ,
                        C_SUBMISSION_NO ,
                        C_PLAN_GROUP ,
                        C_GOAL_GROUP ,
                        C_COGNOS_PLAN_GROUP ,
                        C_REVISION_NUMBER ,
                        C_OLD_ENTITY_REFERENCE ,
                        C_RENEWAL_COUNTER ,
                        C_NEW_ENTITY_TYPE ,
                        C_OLD_ENTITY_TYPE ,
                        C_NEW_ENTITY_REFERENCE ,
                        C_ORG_ENTITY_REFERENCE ,
                        C_SUBMISSION_ID ,
                        C_MARKET_GROUP_DES ,
                        C_MARKET_SEGMENT_CODE ,
                        C_BRANCH_ADDRESS ,
                        C_BRANCH_CONTACT ,
                        C_HEAD_STATUS_SECTION ,
                        C_PRODUCT_VERSION ,
                        C_CUSTOM_PACK_VERSION ,
                        C_SUBMISSION_NOTES ,
                        MIC_VERSION
                FROM    ca.STG_RT_MIS_C_SUBMISSION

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
