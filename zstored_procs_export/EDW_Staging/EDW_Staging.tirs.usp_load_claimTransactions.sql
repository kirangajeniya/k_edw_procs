-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_claimTransactions


--exec [tirs].[usp_load_claimTransactions]
--SELECT top 1000 * FROM [EDW_Staging].[tirs].[claimTransactions]

CREATE PROCEDURE [tirs].[usp_load_claimTransactions]
AS

SET NOCOUNT ON;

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
	
    TRUNCATE TABLE [tirs].[claimTransactions]

    INSERT INTO [tirs].[claimTransactions]
               ([CLM_TXN_CD]
               ,[CLM_TXN_NAME]
               ,[TIRS_CLM_CD]
               --,TIRS_LOB_CD
               ,[RECON_KEY]
               ,[OFFST_TRANS_NBR]
               ,[US_EXCH_RATE]
               ,[LMT_EXCH_RATE]
               ,[CEDED_TRTY]
               ,[CRTD_ID]
               ,[TOUCH_ID]
               ,[SUN_EXPRT_FLG]
               ,[SYS_SRC_TXT]
               ,[ASSM_CEDED_FLG]
               ,STT_CD
               ,[TRTY]
               ,[ALAE_CD])
	SELECT		[CLM_TXN_CD]
               ,[CLM_TXN_NAME]
               ,[TIRS_CLM_CD]
               --,TIRS_LOB_CD
               ,[RECON_KEY]
               ,[OFFST_TRANS_NBR]
               ,[US_EXCH_RATE]
               ,[LMT_EXCH_RATE]
               ,[CEDED_TRTY]
               ,[CRTD_ID]
               ,[TOUCH_ID]
               ,[SUN_EXPRT_FLG]
               ,[SYS_SRC_TXT]
               ,[ASSM_CEDED_FLG]
               ,STT_CD
               ,[TRTY]
               ,[ALAE_CD]
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_Claim_CBE_ClaimTransaction 
	WHERE TIRS_CLM_CD IN (SELECT TIRS_CLM_CD FROM tirs.claims) -- stage same records as claim level where cdc logic is applied


    --rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.claimTransactions


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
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

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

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

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
