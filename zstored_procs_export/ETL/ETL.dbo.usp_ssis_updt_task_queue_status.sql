-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ssis_updt_task_queue_status


CREATE PROCEDURE dbo.usp_ssis_updt_task_queue_status
	(@ps_group_name VARCHAR(250)
	 ,@TaskQueueID int 
	)
    AS
        SET NOCOUNT ON;

BEGIN

	DECLARE @vs_group_name VARCHAR(250),
			@vs_SQL AS nvarchar(4000),
			@vs_print_message NVARCHAR(2000)='',
			@ParmDefinition nvarchar(500)

	BEGIN TRY

	SELECT @vs_group_name = @ps_group_name --'premium_staging_load'
	
	SET @vs_SQL=
		'
		 IF EXISTS (select * from etl.dbo.sysobjects where name = ''pkg_etl_ctl_taskqueue_@vs_group_name'') 
			UPDATE a
			   SET is_running = 0,
			       process_end_datetime = getdate()
	          FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name a
		     WHERE is_running = 1 and process_sequence_number = @TaskQueueID_in
		' 

	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append package name to table name

	--SELECT @vs_SQL

	SET @vs_print_message='Updating is_running flag...'

	SET @ParmDefinition = N' @TaskQueueID_in int'; 

	EXEC sp_executesql @vs_SQL, @ParmDefinition,@TaskQueueID_in = @TaskQueueID 
			
	END TRY
	
	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH

	SET NOCOUNT OFF;

END
