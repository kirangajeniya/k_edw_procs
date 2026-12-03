-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ssis_ctl_task_queue


CREATE PROCEDURE [dbo].[usp_ssis_ctl_task_queue]
 (
  @ps_group_name VARCHAR(100) ,
  @TaskQueueID int OUTPUT,
  @vs_execstr NVARCHAR(2000) OUTPUT)
as

DECLARE @vs_destination_database VARCHAR(50),
		@vs_process_name VARCHAR(100),
		@vs_group_name VARCHAR(100),
		@vs_SQL AS nvarchar(4000),
		@vs_print_message NVARCHAR(2000)='',
		@ParmDefinition nvarchar(500)

	BEGIN TRY

	SELECT @vs_group_name = @ps_group_name --'premium_staging_load'

	SET @vs_SQL=
		'
		 IF EXISTS (select * from etl.dbo.sysobjects where name = ''pkg_etl_ctl_taskqueue_@vs_group_name'') 
			 

			 SELECT TOP 1  
				   @TaskQueueID_in = process_sequence_number,
				   @vs_destination_database_in = destination_database,
				   @vs_process_name_in = process_name
				FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name	
			   WHERE is_running IS NULL
			   ORDER BY process_sequence_number;

			   IF @TaskQueueID_in IS NULL 
				BEGIN
			   		SET @TaskQueueID_in = -1
				END ELSE
				BEGIN
				UPDATE a
			       SET a.is_running = 1,
					   a.process_start_datetime = getdate()
				FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name	a
			   WHERE process_sequence_number = @TaskQueueID_in;
			   END 

						
		' 

	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append group name to table name

	SET @ParmDefinition = N' @TaskQueueID_in int OUTPUT, @vs_destination_database_in VARCHAR(50) OUTPUT, @vs_process_name_in VARCHAR(100) OUTPUT'; 	

	SET @vs_print_message='Fetching task for processing...'
	
	SELECT @vs_SQL

	EXEC sp_executesql @vs_SQL, @ParmDefinition,@TaskQueueID_in = @TaskQueueID OUTPUT,@vs_destination_database_in = @vs_destination_database OUTPUT, @vs_process_name_in = @vs_process_name OUTPUT

	SET @vs_execstr = @vs_destination_database + '.'+@vs_process_name

	SELECT @vs_execstr
	
	END TRY

	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH

