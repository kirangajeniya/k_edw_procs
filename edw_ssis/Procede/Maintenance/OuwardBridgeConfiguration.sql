DECLARE @DW_UAT_SRV VARCHAR(MAX) = 'AWNJTSSISSQL01'
DECLARE @DW_SRV VARCHAR(MAX) = 'AWNJPEDWSQL02'

SELECT @@SERVERNAME
SELECT * FROM ETL.admin.EtlSsisProcess WHERE ProcessName = 'LG_Procede_Outward'

DECLARE @cmd VARCHAR(MAX)

IF @@SERVERNAME = @DW_UAT_SRV
BEGIN
	SET @cmd = 'EXEC [ssis-uat].msdb.dbo.sp_start_job_wait @job_name = ''ProCede.outward_bridge'', @step_name = ''Run Procede Outward Bridge'''
END

IF @@SERVERNAME = @DW_SRV
BEGIN
	SET @cmd = 'EXEC [ssis-prd].msdb.dbo.sp_start_job_wait @job_name = ''ProCede.outward_bridge'', @step_name = ''Run Procede Outward Bridge'''
END

IF @cmd IS NOT NULL
BEGIN
	UPDATE ETL.admin.EtlSsisProcess
		SET ProcessTypeID = 2, ProcessExecutable = 'Staging', ProcessArguments = @cmd
	WHERE ProcessName = 'LG_Procede_Outward'
END