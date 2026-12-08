USE [msdb]
GO

/****** Object:  Job [Run Procede Batch Requests]    Script Date: 3/4/2024 5:32:24 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [OldProCede]    Script Date: 3/4/2024 5:32:24 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'OldProCede' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'OldProCede'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Run Procede Batch Requests', 
		@enabled=0, 
		@notify_level_eventlog=2, 
		@notify_level_email=2, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Runs the Procede Batch Requests such as Batch Calc or Batch Billing. - Job should never be killed', 
		@category_name=N'OldProCede', 
		@owner_login_name=N'AWACGBL\srv-edw', 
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
		@command=N'"/FILE "D:\ETL\Packages\PROCEDE\PKG_ETL_Procede_UI_Batch_Programs.dtsx"  /CHECKPOINTING OFF /SET "\package.variables[vsProcedeProgramType].Value";"""BATCHCALC""" /SET "\package.variables[vsProcedeEnvironmentName].Value";"""PROD""" /SET "\package.variables[vsBatchCalcRequester].Value";"""AWACGBL\vashapiro""" /REPORTING E', 
		@database_name=N'msdb', 
		@flags=0, 
		@proxy_name=N'SSIS_Proxy'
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


