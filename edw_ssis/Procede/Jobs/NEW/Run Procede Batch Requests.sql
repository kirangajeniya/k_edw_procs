USE [msdb]
GO

DECLARE @SANDBOX_SRV VARCHAR(MAX) = 'AWNJTEDWETL02'
DECLARE @SANDBOX_PROXY_NAME VARCHAR(MAX) = 'New_SSIS_Proxy'
DECLARE @SANDBOX_OWNER VARCHAR(MAX) = 'AWACGBL\srv-sql-etl-uat'

DECLARE @UAT_SRV VARCHAR(MAX) = 'AWNJTCEDESQL21'
DECLARE @UAT_PROXY_NAME VARCHAR(MAX) = 'SSIS_Procede'
DECLARE @UAT_OWNER VARCHAR(MAX) = 'AWACGBL\srv-sql-cede-test'

DECLARE @QA_SRV VARCHAR(MAX) = 'AWNJQCEDESQL21'
DECLARE @QA_PROXY_NAME VARCHAR(MAX) = 'SSIS_Procede'
DECLARE @QA_OWNER VARCHAR(MAX) = 'AWACGBL\srv-sql-cede-qa'

DECLARE @PRD_SRV VARCHAR(MAX) = 'AWNJPCEDESQL21'
DECLARE @PRD_PROXY_NAME VARCHAR(MAX) = 'SSIS_Procede'
DECLARE @PRD_OWNER VARCHAR(MAX) = 'AWACGBL\srv-sql-cede'

DECLARE @PROXY_NAME VARCHAR(MAX)
DECLARE @OWNER VARCHAR(MAX)

SET @PROXY_NAME =	CASE 
						WHEN @@SERVERNAME = @SANDBOX_SRV THEN @SANDBOX_PROXY_NAME
						WHEN @@SERVERNAME = @UAT_SRV THEN @UAT_PROXY_NAME
						WHEN @@SERVERNAME = @QA_SRV THEN @QA_PROXY_NAME
						WHEN @@SERVERNAME = @PRD_SRV THEN @PRD_PROXY_NAME
					END

SET @OWNER		=	CASE 
						WHEN @@SERVERNAME = @SANDBOX_SRV THEN @SANDBOX_OWNER
						WHEN @@SERVERNAME = @UAT_SRV THEN @UAT_OWNER
						WHEN @@SERVERNAME = @QA_SRV THEN @QA_OWNER
						WHEN @@SERVERNAME = @PRD_SRV THEN @PRD_OWNER
					END

DECLARE @EnvRefId INT
SELECT @EnvRefId = reference_id FROM SSISDB.internal.environment_references
WHERE environment_name = 'PROCEDE_BATCH'

DECLARE @cmd NVARCHAR(MAX) = N'/ISSERVER "\"\SSISDB\Procede\ProcedeBatch\PKG_ETL_Procede_UI_Batch_Programs.dtsx\"" /SERVER "\"' + @@SERVERNAME + '\"" /ENVREFERENCE ' + CONVERT(VARCHAR,@EnvRefId)
			+ N' /Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1 /Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True /CALLERINFO SQLAGENT /REPORTING E';

/****** Object:  Job [Run Procede Batch Requests]    Script Date: 3/4/2024 5:32:24 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [ProCede]    Script Date: 3/4/2024 5:32:24 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'ProCede' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'ProCede'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId uniqueidentifier;
DECLARE @jobName VARCHAR(MAX) = 'Run Procede Batch Requests';

SELECT @jobId = job_id FROM msdb.dbo.sysjobs WHERE name = @jobName

IF @jobId IS NOT NULL
BEGIN
	EXEC msdb.dbo.sp_delete_job @job_id=@jobId, @delete_unused_schedule=1
	SET @jobId = NULL
END

EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=@jobName,
		@enabled=0, 
		@notify_level_eventlog=2, 
		@notify_level_email=2, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Runs the Procede Batch Requests such as Batch Calc or Batch Billing. - Job should never be killed', 
		@category_name=N'ProCede', 
		@owner_login_name= @OWNER, 
		@notify_email_operator_name=N'Procede Group', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Run Procede Batch Request]    Script Date: 3/4/2024 5:32:24 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Run Procede Batch Request', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'SSIS', 
		@command=@cmd,
		@database_name=N'msdb', 
		@flags=0, 
		@proxy_name=@PROXY_NAME
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:
GO


