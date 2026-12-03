-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ssis_check_task_queue_status


CREATE PROCEDURE dbo.usp_ssis_check_task_queue_status
	(@ps_group_name VARCHAR(250)
	 ,@TaskQueueID_run int OUTPUT
     ,@TaskQueueID_err int output
	)
    AS
        SET NOCOUNT ON;

BEGIN

	DECLARE @vs_group_name VARCHAR(100),
			@vs_SQL AS nvarchar(4000),
			@vs_print_message NVARCHAR(2000)='',
			@ParmDefinition nvarchar(500)
			

	BEGIN TRY

	SELECT @vs_group_name = @ps_group_name --'premium_staging_load'
	
	SET @vs_SQL=
		'
		 IF EXISTS (select * from etl.dbo.sysobjects where name = ''pkg_etl_ctl_taskqueue_@vs_group_name'') 
		 BEGIN

			SELECT top 1  @TaskQueueID_in_err = process_sequence_number
	          FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name with (nolock)
		     WHERE is_running = -1 
			 ORDER BY process_sequence_number

			 IF @TaskQueueID_in_err IS NOT NULL
				BEGIN
					SELECT top 1  @TaskQueueID_in = process_sequence_number
					  FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name with (nolock)
					 WHERE is_running = 1 
				     ORDER BY process_sequence_number
				END ELSE
				BEGIN
					SELECT top 1  @TaskQueueID_in = process_sequence_number
					  FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name with (nolock)
					 WHERE is_running = 1 or is_running is null
				     ORDER BY process_sequence_number
				END

			IF ( @TaskQueueID_in IS NULL and @TaskQueueID_in_err is null) 
				BEGIN
					SET @TaskQueueID_in = -1
					SET @TaskQueueID_in_err = 0
				END ELSE IF ( @TaskQueueID_in IS NULL and @TaskQueueID_in_err is not null) 
				BEGIN
					SET @TaskQueueID_in = -1
					SET @TaskQueueID_in_err = 1
				END
		END ELSE
		BEGIN
			SET @TaskQueueID_in = -1
			SET @TaskQueueID_in_err = 1
		END

		' 

	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append package name to table name

	--SELECT @vs_SQL

	SET @vs_print_message='Checking Tracking table...'

	SET @ParmDefinition = N' @TaskQueueID_in int OUTPUT, @TaskQueueID_in_err int OUTPUT'; 

	EXEC sp_executesql @vs_SQL, @ParmDefinition,@TaskQueueID_in = @TaskQueueID_run OUTPUT, @TaskQueueID_in_err = @TaskQueueID_err OUTPUT
			
	END TRY
	
	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH

	SET NOCOUNT OFF;

END
