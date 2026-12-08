USE [msdb]
GO

-- =====================  GLOBAL SETTINGS ===================== --
DECLARE @EnvRefId INT
SELECT @EnvRefId = reference_id FROM SSISDB.internal.environment_references
WHERE environment_name = 'PROCEDE'

DECLARE @SANDBOX_SRV VARCHAR(MAX) = 'AWNJTEDWETL02'
DECLARE @SANDBOX_PROXY_NAME VARCHAR(MAX) = 'New_SSIS_Proxy'
DECLARE @SANDBOX_OWNER VARCHAR(MAX) = 'AWACGBL\srv-sql-etl-uat'

DECLARE @SSIS_UAT_SRV VARCHAR(MAX) = 'AWNJTSSISSQL01'
DECLARE @SSIS_UAT_PROXY_NAME VARCHAR(MAX) = 'ETL_UAT'
DECLARE @SSIS_UAT_OWNER VARCHAR(MAX) = 'AWACGBL\srv-edw-uat'

DECLARE @SSIS_PRD_SRV VARCHAR(MAX) = 'AWNJPSSISSQL01'
DECLARE @SSIS_PRD_PROXY_NAME VARCHAR(MAX) = 'New_SSIS_Proxy'
DECLARE @SSIS_PRD_OWNER VARCHAR(MAX) = 'AWACGBL\srv-edw'

DECLARE @PROXY_NAME VARCHAR(MAX)
DECLARE @OWNER VARCHAR(MAX)

SET @PROXY_NAME =	CASE 
						WHEN @@SERVERNAME = @SANDBOX_SRV THEN @SANDBOX_PROXY_NAME
						WHEN @@SERVERNAME = @SSIS_UAT_SRV THEN @SSIS_UAT_PROXY_NAME
						WHEN @@SERVERNAME = @SSIS_PRD_SRV THEN @SSIS_PRD_PROXY_NAME
					END

SET @OWNER		=	CASE 
						WHEN @@SERVERNAME = @SANDBOX_SRV THEN @SANDBOX_OWNER
						WHEN @@SERVERNAME = @SSIS_UAT_SRV THEN @SSIS_UAT_OWNER
						WHEN @@SERVERNAME = @SSIS_PRD_SRV THEN @SSIS_PRD_OWNER
					END

DECLARE @emailCmd NVARCHAR(MAX) = N'' 

IF @@SERVERNAME = @SSIS_PRD_SRV
	BEGIN
		SET @emailCmd = N'EXEC msdb.dbo.sp_send_dbmail
@profile_name = ''EDW_ALERTS'',
@recipients=''EDW-SQL@awacgbl.com;Vadim.Shapiro@awac.com;jim.paulhus@awac.com;kim.venti@awac.com;Sekhar.Mandava@awacservices.com;Masha.Shtaveman@awacservices.com'',
@subject=''ProCede.inward_monthly_catchup job is starting'',
@importance = ''high''';
	END
ELSE
	BEGIN
		SET @emailCmd = N'EXEC msdb.dbo.sp_send_dbmail
@profile_name = ''AWACGBL_EDW@awac.com'',
@recipients=''Vladimir.Savchuk@awacexternal.com;Vsevolod.Posviatenko@awacexternal.com;Brent.Dej@awacservices.com;Masha.Shtaveman@awacservices.com;laurie.angelicchio@awacexternal.com'',
@subject=''UAT - ProCede.inward_monthly_catchup job is starting'',
@importance = ''high''';
	END
-- =====================  END: GLOBAL SETTINGS ===================== --

BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0

IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'ProCede' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'ProCede'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

-- =====================  DELETE CURRENT JOB ===================== --
DECLARE @jobId uniqueidentifier;
DECLARE @jobName VARCHAR(MAX) = 'ProCede.inward_monthly_catchup';

SELECT @jobId = job_id FROM msdb.dbo.sysjobs WHERE name = @jobName

IF @jobId IS NOT NULL
BEGIN
	EXEC msdb.dbo.sp_delete_job @job_id=@jobId, @delete_unused_schedule=1
	SET @jobId = NULL
END
-- =====================  END: DELETE CURRENT JOB ===================== --

EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=@jobName, 
		@enabled=0, 
		@notify_level_eventlog=2, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Runs the Procede Monthly CatchUp Inward Bridge.', 
		@category_name=N'ProCede', 
		@owner_login_name=@OWNER,
		@job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [job start]    Script Date: 3/4/2024 5:28:57 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'job start', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=@emailCmd, 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

DECLARE @cmd NVARCHAR(MAX) = N'/ISSERVER "\"\SSISDB\Procede\Procede\PKG_ETL_Procede_Backup_Environment.dtsx\"" /SERVER "\"' + @@SERVERNAME + '\"" /ENVREFERENCE ' + CONVERT(VARCHAR,@EnvRefId)
			+ N' /Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1 /Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True /CALLERINFO SQLAGENT /CHECKPOINTING OFF /REPORTING E';

EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'DB backup and PKG_ETL_Procede_Backup_Environment', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=3, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'SSIS', 
		@command=@cmd, 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

SET @cmd = N'/ISSERVER "\"\SSISDB\Procede\Procede\LG_Procede_Schedule.dtsx\"" /SERVER "\"' + @@SERVERNAME + '\"" /ENVREFERENCE ' + CONVERT(VARCHAR,@EnvRefId)
			+ N' /Par VsLoadScheduleType;CatchUp'
			+ N' /Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1 /Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True /CALLERINFO SQLAGENT /REPORTING E';

EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Run Procede Monthly CatchUp Inward Bridge', 
		@step_id=3, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'SSIS', 
		@command=@cmd, 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

SET @cmd = N'/ISSERVER "\"\SSISDB\Procede\Procede\PKG_ETL_Procede_Monitor_RD.dtsx\"" /SERVER "\"' + @@SERVERNAME + '\"" /ENVREFERENCE ' + CONVERT(VARCHAR,@EnvRefId)
			+ N' /Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1 /Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True /CALLERINFO SQLAGENT /CHECKPOINTING OFF /REPORTING E';

EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Run RD Monitoring', 
		@step_id=4, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'SSIS', 
		@command=@cmd, 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'monthly 2nd', 
		@enabled=0, 
		@freq_type=16, 
		@freq_interval=2, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20180930, 
		@active_end_date=99991231, 
		@active_start_time=123000, 
		@active_end_time=235959
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:
GO


