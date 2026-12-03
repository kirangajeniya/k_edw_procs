-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_FDR_Sequence


CREATE   PROCEDURE [dbo].[usp_update_FDR_Sequence]
AS
/*************************************************************************************************
** Purpose:The every day maintaince of sequencies for FDR_AuditNumber
** Every day running via job
** 2024/10/15 Iryna Deina, Vladimir Savchuk
*************************************************************************************************/

SET NOCOUNT ON
SET XACT_ABORT ON

-- variable declarations for ETL Controller logging
DECLARE @vs_process_name			VARCHAR(100) ,
		@vn_last_processed_event_id BIGINT ,
		@vn_max_event_id			BIGINT ,
		@vdt_process_start_datetime DATETIME ,
		@vdt_process_end_datetime	DATETIME ,
		@vn_rows_processed			BIGINT ,
		@vdt_data_datetime			DATETIME ,
		@vs_user_message			VARCHAR(8000) ,
		@vn_error					INT ,
		@vn_error_severity			INT ,
		@vn_error_state				INT ,
		@vs_object_name				VARCHAR(50)

SET @vn_error					= 0
SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.'+ OBJECT_NAME(@@PROCID)
SET @vn_rows_processed			= 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

IF NOT EXISTS ( SELECT etl_controller_key
                  FROM ETL.dbo.etl_controller
                 WHERE process_name = @vs_process_name ) 
BEGIN              
    SET @vs_user_message = CONCAT('Error: Initial logging failed ', @vs_process_name, '.  Process was halted.')
                            
    /*Log error in error_log table */
    EXEC etl.dbo.insert_error_log 
		@process_name	= @vs_process_name,
        @object_name	= @vs_object_name,
        @user_message	= @vs_user_message, @status = 0,
        @remedy			= 'Contact EDW team'

    /*Raise error to SQL Agent*/    
    SET @vn_error_severity	= 1 ;
    SET @vn_error_state		= 10 ;
    RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

BEGIN TRY
	---------------------------------------------------------------------------
	-- main processing logic
	---------------------------------------------------------------------------
	DECLARE @BuildDate			DATE = GETDATE()
	DECLARE @BuildDate_StartNumber BIGINT
	DECLARE @SeqName			NVARCHAR(50)
	DECLARE @TableID			INT
	DECLARE @NewSeqStartNumber	BIGINT
	DECLARE @NewSeqFinishNumber	BIGINT
	DECLARE @SQL_Text			NVARCHAR(500)
	DECLARE @SQL_Text_All		NVARCHAR(500)
	---------------------------------------------------------------------------
	--RSDA
	---------------------------------------------------------------------------
	SET @SeqName = 'WHSUSR.SeqRSDA'
	SET @TableID = 1
	SET @NewSeqStartNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(1,'0000000000'))
	SET @NewSeqFinishNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(9999999999,'0000000000'))
	SET @BuildDate_StartNumber	= (SELECT ISNULL(MAX(FDR_AuditNumber) , CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(0,'0000000000')))
									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
								   WHERE FDR_AuditNumber BETWEEN @NewSeqStartNumber AND @NewSeqFinishNumber )
	SET @BuildDate_StartNumber	= @BuildDate_StartNumber + 1
	SET @SQL_Text				= (SELECT CONCAT('ALTER SEQUENCE ', @SeqName, ' RESTART WITH ', @BuildDate_StartNumber))

	SET @SQL_Text_All = CONCAT(@SQL_Text,CHAR(13),CHAR(10))
	PRINT @SQL_Text
	EXEC(@SQL_Text)
	---------------------------------------------------------------------------
	--RSDC
	---------------------------------------------------------------------------
	SET @SeqName = 'WHSUSR.SeqRSDC'
	SET @TableID = 2
	SET @NewSeqStartNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(1,'0000000000'))
	SET @NewSeqFinishNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(9999999999,'0000000000'))
	SET @BuildDate_StartNumber	= (SELECT ISNULL(MAX(FDR_AuditNumber) , CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(0,'0000000000')))
									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
								   WHERE FDR_AuditNumber BETWEEN @NewSeqStartNumber AND @NewSeqFinishNumber )
	SET @BuildDate_StartNumber	= @BuildDate_StartNumber + 1
	SET @SQL_Text				= (SELECT CONCAT('ALTER SEQUENCE ', @SeqName, ' RESTART WITH ', @BuildDate_StartNumber))

	SET @SQL_Text_All = CONCAT(@SQL_Text_All, CHAR(13),CHAR(10), @SQL_Text)
	PRINT @SQL_Text
	EXEC(@SQL_Text)
	---------------------------------------------------------------------------
	--RSDU
	---------------------------------------------------------------------------
	SET @SeqName = 'WHSUSR.SeqRSDU'
	SET @TableID = 3
	SET @NewSeqStartNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(1,'0000000000'))
	SET @NewSeqFinishNumber		= CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(9999999999,'0000000000'))
	SET @BuildDate_StartNumber	= (SELECT ISNULL(MAX(FDR_AuditNumber) , CONCAT(FORMAT(@BuildDate,'yyyyMMdd'), @TableID, FORMAT(0,'0000000000')))
									FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
								   WHERE FDR_AuditNumber BETWEEN @NewSeqStartNumber AND @NewSeqFinishNumber )
	SET @BuildDate_StartNumber	= @BuildDate_StartNumber + 1
	SET @SQL_Text				= (SELECT CONCAT('ALTER SEQUENCE ', @SeqName, ' RESTART WITH ', @BuildDate_StartNumber))

	SET @SQL_Text_All = CONCAT(@SQL_Text_All, CHAR(13),CHAR(10), @SQL_Text)
	PRINT @SQL_Text
	EXEC(@SQL_Text)
	---------------------------------------------------------------------------
	-- end main processing
	---------------------------------------------------------------------------

	-- Gather info for etl_controller logging
	SET @vn_rows_processed			= @@ROWCOUNT
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SET @vdt_process_end_datetime   = CURRENT_TIMESTAMP
	SET @vn_max_event_id            = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
	SELECT @vdt_data_datetime		= (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);

	-- Update etl_controller, flag SUCCESS
	EXEC etl.dbo.update_etl_controller 
		@ps_process_name			= @vs_process_name,
		@pn_rows_processed          = @vn_rows_processed,
		@pdt_data_datetime          = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime   = @vdt_process_end_datetime,
		@pn_error_number            = @vn_error,
		@ps_comment                 = @SQL_Text_All,
		@pn_max_processed_event_id  = @vn_max_event_id
END TRY

BEGIN CATCH
	-- Gather info for etl_controller logging
	SET @vn_error                 = ERROR_NUMBER()
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message          = ERROR_MESSAGE()

	-- Update etl_controller, flag FAILURE
	EXEC etl.dbo.update_etl_controller 
		@ps_process_name            = @vs_process_name,
		@pn_rows_processed          = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime          = @vdt_data_datetime,
		@pdt_process_end_datetime   = @vdt_process_end_datetime,
		@pn_error_number            = @vn_error,
		@ps_comment                 = @vs_user_message,
		@pn_max_processed_event_id  = @vn_max_event_id

	-- Log FAILURE in error_log table
	EXEC etl.dbo.insert_error_log 
		@process_name = @vs_process_name,
		@object_name  = @vs_object_name,
		@user_message = @vs_user_message,
		@status       = 0,
		@remedy       = 'Contact EDW2 team'

	-- Raise error to SQL Agent
	SET @vn_error_severity = ERROR_SEVERITY()
	SET @vn_error_state = ERROR_STATE()
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END CATCH
