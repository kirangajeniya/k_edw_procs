-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_LloydsPart7Process


--EXEC  [lp7].[sp_LloydsPart7Process]@intReportingYear=2021,@intReportingMonth=1,@dtTransactionsFrom='2020-12-24', @dtTransactionsTo='2021-01-31',@dtGetDate='2021-02-01'

CREATE PROCEDURE [lp7].[sp_LloydsPart7Process]
	(
		@intReportingYear INT,
		@intReportingMonth INT,
		@dtTransactionsFrom DATETIME, 
		@dtTransactionsTo DATETIME,
		@dtGetDate DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EDW_Staging.lp7 schema
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2020-12-08	Max Hill			Adding to dbo.etl_controller
	******************************************************************************/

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
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = GETDATE()

BEGIN TRY 
	--------------------------------------------------------------------------------------------

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF
	
	--DECLARE @dtPeriod DATETIME = DATEFROMPARTS(@intReportingYear, @intReportingMonth, 1)
	DECLARE @dtBrusselsProcess DATETIME = '2019-04-13'
	DECLARE @dtTransfer DATETIME = '2020-12-20'
	
	EXECUTE [lp7].[sp_Premiums]							@dtBrusselsProcess = @dtBrusselsProcess, @dtTransfer=@dtTransfer, @dtGetDate = @dtGetDate
	EXECUTE [lp7].[sp_Claims]							@dtBrusselsProcess = @dtBrusselsProcess, @dtTransfer=@dtTransfer, @dtGetDate = @dtGetDate
	EXECUTE [lp7].[sp_Declaration_Premiums]				@dtGetDate = @dtGetDate
	EXECUTE [lp7].[sp_Declaration_Claims]				@dtGetDate = @dtGetDate
	
	EXECUTE [lp7].[sp_ActiveTriage]						@dtTransfer = @dtTransfer
	
	
	--EXECUTE [lp7].[sp_LloydsPart7InitialLoad] @dtPeriod = @dtTransactionsTo
	EXECUTE [lp7].[sp_InitialLoad_Master_Premiums]		@dtTransactionsTo=@dtTransactionsTo,	@dtTransfer=@dtTransfer,	@dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_InitialLoad_MasterSup_Premiums]	@dtTransactionsTo=@dtTransactionsTo,								@dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_InitialLoad_Master_Claims]		@dtTransactionsTo=@dtTransactionsTo,	@dtTransfer=@dtTransfer,	@dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_InitialLoad_MasterSup_Claims]		@dtTransactionsTo=@dtTransactionsTo,								@dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_InitialLoad_Declaration_Premiums] @dtTransactionsTo=@dtTransactionsTo,	@dtTransfer=@dtTransfer,	@dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_InitialLoad_Declaration_Claims]	@dtTransactionsTo=@dtTransactionsTo,	@dtTransfer=@dtTransfer,	@dtGetDate=@dtGetDate
	
	--EXECUTE [lp7].[sp_LloydsPart7MonthlyLoad] @intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom = @dtTransactionsFrom, @dtTransactionsTo = @dtTransactionsTo, @dtGetDate = @dtGetDate
	EXECUTE [lp7].[sp_Monthly_Master_Premiums]			@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_Monthly_Master_Claims]			@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_Monthly_MasterSup_Premiums]		@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_Monthly_MasterSup_Claims]			@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_Monthly_Declaration_Premiums]		@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
	EXECUTE [lp7].[sp_Monthly_Declaration_Claims]		@intReportingYear = @intReportingYear, @intReportingMonth = @intReportingMonth, @dtTransactionsFrom=@dtTransactionsFrom, @dtTransactionsTo=@dtTransactionsTo, @dtGetDate=@dtGetDate
		
			
	--------------------------------------------------------------------------------------------
		
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
	SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

	/*Update etl_controller:*/
                       
	EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error, @ps_comment = NULL,
		@pn_max_processed_event_id = @vn_max_event_id,
		@pn_max_external_event_id  = @vn_max_event_id
						
END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

