-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ssis_drop_task_queue_tracking_table


CREATE PROCEDURE dbo.usp_ssis_drop_task_queue_tracking_table
	@ps_group_name VARCHAR(250)

    AS
        SET NOCOUNT ON;

BEGIN

	DECLARE @vs_group_name VARCHAR(100),
			@vs_SQL AS nvarchar(4000),
			@vs_print_message NVARCHAR(2000)=''


	BEGIN TRY

	
	SELECT @vs_group_name = @ps_group_name --'premium_staging_load'
	
	SET @vs_SQL=
		'
		 IF EXISTS (select * from etl.dbo.sysobjects where name = ''PKG_ETL_CTL_TaskQueue_@vs_group_name'')      
			DROP TABLE etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name

		' 

	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append package name to table name

	SET @vs_print_message='Dropping Tracking table...'

	--SELECT @vs_SQL
	EXEC edw_staging.dbo.sp_executesql @vs_SQL 
	
	END TRY
	
	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH

	SET NOCOUNT OFF;

END
