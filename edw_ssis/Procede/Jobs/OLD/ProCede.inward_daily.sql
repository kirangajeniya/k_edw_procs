USE [msdb]
GO

/****** Object:  Job [ProCede.inward_daily]    Script Date: 3/4/2024 5:28:15 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [OldProCede]    Script Date: 3/4/2024 5:28:15 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'OldProCede' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'OldProCede'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'OldProCede.inward_daily', 
		@enabled=0, 
		@notify_level_eventlog=2, 
		@notify_level_email=2, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Runs the Procede Daily Inward Bridge.', 
		@category_name=N'OldProCede', 
		@owner_login_name=N'AWACGBL\srv-edw', 
		@notify_email_operator_name=N'Procede Group', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Run Procede Daily Inward Bridge]    Script Date: 3/4/2024 5:28:15 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Run Procede Daily Inward Bridge', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'SSIS', 
		@command=N'/FILE "\"D:\ETL\Packages\Procede\LG_Procede_Schedule.dtsx\"" /CHECKPOINTING OFF /SET "\"\package.variables[vdtToday].Value\"";"\"3/22/2012\"" /SET "\"\package.variables[vsLoadScheduleType].Value\"";"\"\"\"Daily\"\"\"" /SET "\"\package.variables[vsEnvironment].Value\"";"\"\"\"UAT\"\"\"" /SET "\"\package.variables[vsSourceSystem].Value\"";"\"\"\"DRAGON\"\"\"" /SET "\"\package.variables[vsUseCurrent].Value\"";"\"\"\"Yes\"\"\"" /SET "\"\package.variables[vsAlertMessageEmailTo].Value\"";"\"Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com\"" /REPORTING E', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'ProCede.inward_daily', 
		@enabled=1, 
		@freq_type=8, 
		@freq_interval=60, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20240307, 
		@active_end_date=99991231, 
		@active_start_time=173000, 
		@active_end_time=235959, 
		@schedule_uid=N'642e4c49-c483-4f62-a9bf-7cbb0916d59d'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:
GO


