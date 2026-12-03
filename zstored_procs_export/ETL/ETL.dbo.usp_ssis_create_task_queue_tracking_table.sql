-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ssis_create_task_queue_tracking_table


CREATE PROCEDURE dbo.usp_ssis_create_task_queue_tracking_table
	(@ps_group_name VARCHAR(250)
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
		 IF EXISTS (select * from etl.dbo.sysobjects where name = ''PKG_ETL_CTL_TaskQueue_@vs_group_name'')      
			DROP TABLE etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name


		SELECT process_name , destination_database,process_sequence_number,CAST(NULL AS datetime) AS process_start_datetime,CAST(NULL AS DATETIME) AS process_end_datetime, CAST (NULL AS INT) AS is_running, CAST (NULL AS INT) AS worker_pkg_no
		  INTO etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name  
	      FROM etl.dbo.etl_controller
		 WHERE  1=1 
           AND is_active = 1
           AND group_name = ''@vs_group_name''
		 union all
		 SELECT process_name , destination_database,0,CAST(NULL AS datetime) AS process_start_datetime,CAST(NULL AS DATETIME) AS process_end_datetime, CAST (NULL AS INT) AS is_running, CAST (NULL AS INT) AS worker_pkg_no
		 FROM etl.dbo.etl_controller
		 WHERE  1=1 
           AND is_active = 1
           AND group_name = ''dummy_group''
		ORDER BY process_sequence_number 

		SELECT @TaskQueueID_in_err = CASE WHEN COUNT(process_name) = 0 THEN 1 ELSE 0 END FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name

		IF (@TaskQueueID_in_err = 1)
			DROP TABLE etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name

		' 
	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append package name to table name

	SET @vs_print_message='Creating Tracking table...'

	SET @ParmDefinition = N'@TaskQueueID_in_err int OUTPUT'; 
		
	--SELECT @vs_SQL
	EXEC edw_staging.dbo.sp_executesql @vs_SQL, @ParmDefinition, @TaskQueueID_in_err = @TaskQueueID_err OUTPUT
	
	END TRY
	
	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH

	SET NOCOUNT OFF;

END
