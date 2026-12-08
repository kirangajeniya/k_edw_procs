DECLARE @ProjectFolderName VARCHAR(MAX) = 'Procede'
DECLARE @ProjectFolderId INT
DECLARE @ProjectName VARCHAR(MAX) = 'Procede'
DECLARE @ProjectId INT
DECLARE @EnvName VARCHAR(MAX) = 'PROCEDE'
DECLARE @EnvId INT
DECLARE @EnvRefId INT

DECLARE @ErrMsg VARCHAR(2048)

DECLARE @SANDBOX_SRV VARCHAR(MAX) = 'AWNJTEDWETL02'
DECLARE @SSIS_UAT_SRV VARCHAR(MAX) = 'AWNJTSSISSQL01'
DECLARE @SSIS_SRV VARCHAR(MAX) = 'AWNJPSSISSQL01'

-- Check if solution is deployed
SELECT @ProjectFolderId = folder_id FROM SSISDB.internal.folders WHERE [name] = @ProjectFolderName

IF @ProjectFolderId IS NULL OR @ProjectFolderId = 0
BEGIN 
	SELECT @ErrMsg = @ProjectFolderName + N' - no project folder. A solution probably is not deployed or folder name is incorrect.';
	THROW 99001,  @ErrMsg, 1
END

-- Check if project is deployed
SELECT @ProjectId = project_id FROM SSISDB.internal.projects WHERE [name] = @ProjectName AND folder_id = @ProjectFolderId

IF @ProjectId IS NULL OR @ProjectId = 0
BEGIN 
	SELECT @ErrMsg = @ProjectFolderName + N' - no project found. A solution probably is not deployed or folder name is incorrect.';
	THROW 99001,  @ErrMsg, 1
END

-- Check if environment is exist
SELECT @EnvId = environment_id FROM SSISDB.internal.environments WHERE folder_id = @ProjectFolderId AND environment_name = @EnvName

IF @EnvId IS NULL
BEGIN 
	-- Create PROCEDE Environment
	EXEC [SSISDB].[catalog].[create_environment] @environment_name = @EnvName, @environment_description=N'', @folder_name=@ProjectFolderName
	SELECT @EnvId = folder_id FROM SSISDB.internal.environments WHERE folder_id = @ProjectFolderId AND environment_name = @EnvName
END

DECLARE @var_table AS TABLE
    (
      var_name VARCHAR(MAX),
      var_description VARCHAR(MAX),
      var_type VARCHAR(MAX),
      var_value VARCHAR(MAX)
    );

IF (@@SERVERNAME = @SANDBOX_SRV) -- SANDBOX
BEGIN
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgBusinessUserEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgSupportEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertCashMessageEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailFrom', '', 'String', 'AWACGBL_EDW@awac.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsCheckpointFileLocation', 'The project checkpoint file location', 'String', 'D:\ETL\Checkpoint')
	--INSERT INTO @var_table VALUES ( 'vsEarningsDB', 'Earnings database', 'String', 'EARNINGS')
	--INSERT INTO @var_table VALUES ( 'vsEarningsSrv', 'Earnings server', 'String', 'AWNJTEDWETL02')
	--INSERT INTO @var_table VALUES ( 'vsEnvironment', 'Enviroment name', 'String', 'QA2021')
	--INSERT INTO @var_table VALUES ( 'vsETL', 'Envorinment DW SQL Server (DW, DW-UAT, etc)', 'String', 'AWNJTEDWETL02')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeDb', '', 'String', 'PROCEDE_UAT')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeSqlSrv', '', 'String', 'AWNTCEDESQL21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeAppSrv', 'ProCede app server name', 'String', 'AWNJTCEDEAPP21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDB', 'ProCede source DB name', 'String', 'PROCEDE_UAT')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDbSrv', 'ProCede source SQL Server name', 'String', 'AWNJTCEDESQL21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeEarningsDB', 'RI extract DB name', 'String', 'CededEarnings')
	--INSERT INTO @var_table VALUES ( 'vsProcedeExtractPath', 'Folder for ProCede extracted files', 'String', 'D:\ProcedeExtracts\')
	--INSERT INTO @var_table VALUES ( 'vsProcedeLocalExePath', 'Local (on Procede App server) folder for batch file', 'String', 'C:\PROCEDE\Batch\Exe')
	--INSERT INTO @var_table VALUES ( 'vsPSTOOLSExecPath', 'Path to remote execution tool on enviroment SQL server', 'String', 'D:\ProcedeExtracts\PsTools\psexec64.exe')
	--INSERT INTO @var_table VALUES ( 'vsProcedeNetworkShare', 'Shared folder name on Procede server', 'String', 'ProcedeUATExe')
	INSERT INTO @var_table VALUES ( 'vsBatchDataLocation', 'Location for data files', 'String', '\\AWNJTCEDEAPP21\PROCEDE_UAT\BATCH\DATA')
	INSERT INTO @var_table VALUES ( 'vsBatchDataBackupLocation', 'Backup location for data files', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJTCEDESQL21\AWNJTCEDEAPP21\Backups')
	INSERT INTO @var_table VALUES ( 'vsDatabaseBackupLocation', 'Backup location for database', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJTCEDESQL21\AWNJTCEDESQL21\PROCEDE_UAT\FULL\Daily')
END

IF (@@SERVERNAME = @SSIS_UAT_SRV)
BEGIN
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgBusinessUserEmailTo', 'Alerts BAP Prog business receivers', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgSupportEmailTo', 'Alerts BAP Prog support receivers', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertCashMessageEmailTo', 'Cash specific alerts receivers', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailFrom', 'Aerts messages to send from', 'String', 'AWACGBL_EDW@awac.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailTo', 'Alerts messages receivers', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsCheckpointFileLocation', 'The project checkpoint file location', 'String', 'D:\ETL\Checkpoint')
	--INSERT INTO @var_table VALUES ( 'vsEarningsDB', 'Earnings database', 'String', 'EARNINGS')
	--INSERT INTO @var_table VALUES ( 'vsEarningsSrv', 'CededEarnings server', 'String', 'AWPCEDE')
	--INSERT INTO @var_table VALUES ( 'vsEnvironment', 'Enviroment name', 'String', 'UAT2021')
	--INSERT INTO @var_table VALUES ( 'vsETL', 'Envorinment DW SQL Server (DW, DW-UAT, etc)', 'String', 'DW-UAT')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeDb', 'Outward bridge PROCEDE database name', 'String', 'PROCEDE_PROD')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeSqlSrv', 'Outward bridge PROCEDE server name', 'String', 'AWPCEDE')
	--INSERT INTO @var_table VALUES ( 'vsProcedeAppSrv', 'ProCede app server name', 'String', 'AWNJTCEDEAPP21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDB', 'ProCede source DB name', 'String', 'PROCEDE_UAT')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDbSrv', 'ProCede source SQL Server name', 'String', 'AWNJTCEDESQL21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeEarningsDB', 'RI extract DB name', 'String', 'CededEarnings')
	--INSERT INTO @var_table VALUES ( 'vsProcedeExtractPath', 'Folder for ProCede extracted files', 'String', 'D:\ProcedeExtracts\')
	--INSERT INTO @var_table VALUES ( 'vsProcedeLocalExePath', 'Local (on Procede App server) folder for batch file', 'String', 'C:\PROCEDE\Batch\Exe')
	--INSERT INTO @var_table VALUES ( 'vsProcedeNetworkShare', 'Shared folder name on Procede server', 'String', 'ProcedeUATExe')
	--INSERT INTO @var_table VALUES ( 'vsPSTOOLSExecPath', 'Path to remote execution tool on enviroment SQL server', 'String', 'D:\ProcedeExtracts\PsTools\psexec64.exe')
	INSERT INTO @var_table VALUES ( 'vsBatchDataLocation', 'Location for data files', 'String', '\\AWNJTCEDEAPP21\PROCEDE_UAT\BATCH\DATA')
	INSERT INTO @var_table VALUES ( 'vsBatchDataBackupLocation', 'Backup location for data files', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJTCEDESQL21\AWNJTCEDEAPP21\Backups')
	INSERT INTO @var_table VALUES ( 'vsDatabaseBackupLocation', 'Backup location for database', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJTCEDESQL21\AWNJTCEDESQL21\PROCEDE_UAT\FULL\Daily')
END

IF (@@SERVERNAME = @SSIS_SRV)
BEGIN
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgBusinessUserEmailTo', 'Alerts BAP Prog business receivers', 'String', 'Masha.Shtaveman@awacservices.com,jim.paulhus@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,Laurie.Angelicchio@awac.com,heather.resto@awac.com,Chris.Allabaugh@awacservices.com,Subodh.Kulkarni@awacservices.com,vladimir.savchuk@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertBATProgSupportEmailTo', 'Alerts BAP Prog support receivers', 'String', 'Masha.Shtaveman@awacservices.com,jim.paulhus@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,Laurie.Angelicchio@awac.com,heather.resto@awac.com,Chris.Allabaugh@awacservices.com,Subodh.Kulkarni@awacservices.com,vladimir.savchuk@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertCashMessageEmailTo', 'Cash specific alerts receivers', 'String', 'Masha.Shtaveman@awacservices.com,jim.paulhus@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,Laurie.Angelicchio@awac.com,heather.resto@awac.com,Chris.Allabaugh@awacservices.com,Subodh.Kulkarni@awacservices.com,vladimir.savchuk@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailFrom', 'Aerts messages to send from', 'String', 'AWACGBL_EDW@awac.com')
	--INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailTo', 'Alerts messages receivers', 'String', 'Masha.Shtaveman@awacservices.com,jim.paulhus@awac.com,Kim.Venti@awac.com,Vadim.Shapiro@awac.com,Laurie.Angelicchio@awac.com,heather.resto@awac.com,Chris.Allabaugh@awacservices.com,Subodh.Kulkarni@awacservices.com,vladimir.savchuk@awacexternal.com')
	--INSERT INTO @var_table VALUES ( 'vsCheckpointFileLocation', 'The project checkpoint file location', 'String', 'D:\ETL\Checkpoint')
	--INSERT INTO @var_table VALUES ( 'vsEarningsDB', 'Earnings database', 'String', 'EARNINGS')
	--INSERT INTO @var_table VALUES ( 'vsEarningsSrv', 'CededEarnings server', 'String', 'AWPCEDE')
	--INSERT INTO @var_table VALUES ( 'vsEnvironment', 'Enviroment name', 'String', 'PROD')
	--INSERT INTO @var_table VALUES ( 'vsETL', 'Envorinment DW SQL Server (DW, DW-UAT, etc)', 'String', 'DW')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeDb', 'Outward bridge PROCEDE database name', 'String', 'PROCEDE_PROD')
	--INSERT INTO @var_table VALUES ( 'vsOutwardProcedeSqlSrv', 'Outward bridge PROCEDE server name', 'String', 'AWNJPCEDESQL21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeAppSrv', 'ProCede app server name', 'String', 'AWNJPCEDEAPP21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDB', 'ProCede source DB name', 'String', 'PROCEDE_PROD')
	--INSERT INTO @var_table VALUES ( 'vsProcedeDbSrv', 'ProCede source SQL Server name', 'String', 'AWNJPCEDESQL21')
	--INSERT INTO @var_table VALUES ( 'vsProcedeEarningsDB', 'RI extract DB name', 'String', 'CededEarnings')
	--INSERT INTO @var_table VALUES ( 'vsProcedeExtractPath', 'Folder for ProCede extracted files', 'String', 'D:\ProcedeExtracts\')
	--INSERT INTO @var_table VALUES ( 'vsProcedeLocalExePath', 'Local (on Procede App server) folder for batch file', 'String', 'C:\PROCEDE\Batch\Exe')
	--INSERT INTO @var_table VALUES ( 'vsProcedeNetworkShare', 'Shared folder name on Procede server', 'String', 'ProcedePRODExe')
	--INSERT INTO @var_table VALUES ( 'vsPSTOOLSExecPath', 'Path to remote execution tool on enviroment SQL server', 'String', 'D:\ProcedeExtracts\PsTools\psexec64.exe')
	INSERT INTO @var_table VALUES ( 'vsBatchDataLocation', 'Location for data files', 'String', '\\AWNJPCEDEAPP21\PROCEDE_PROD\BATCH\DATA')
	INSERT INTO @var_table VALUES ( 'vsBatchDataBackupLocation', 'Backup location for data files', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJPCEDESQL21\AWNJPCEDEAPP21\Backups')
	INSERT INTO @var_table VALUES ( 'vsDatabaseBackupLocation', 'Backup location for database', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJPCEDESQL21\AWNJPCEDESQL21\PROCEDE_PROD\FULL\Daily')
END

DECLARE @var_list CURSOR 

DECLARE @vName NVARCHAR(2048)
DECLARE @vDescription NVARCHAR(2048)
DECLARE @vType NVARCHAR(2048)
DECLARE @vValue NVARCHAR(2048)

SET @var_list = CURSOR FOR SELECT var_name, var_description, var_type, var_value FROM @var_table
OPEN @var_list FETCH NEXT FROM @var_list INTO @vName, @vDescription, @vType, @vValue

WHILE @@FETCH_STATUS = 0 
	BEGIN
		DECLARE @varId INT = NULL
		SELECT @varId = variable_id FROM [SSISDB].[internal].[environment_variables] WHERE [name] = @vName AND environment_id = @EnvId

		IF( @varId IS NULL )
			BEGIN
				EXEC [SSISDB].[catalog].[create_environment_variable] @variable_name=@vName, @sensitive=False, @description=@vDescription, @environment_name=@EnvName, @folder_name=@ProjectFolderName, @value=@vValue, @data_type=@vType
			END
		ELSE
			BEGIN
				UPDATE [SSISDB].[internal].[environment_variables]
					SET [value] = @vValue, [description] = @vDescription
				WHERE variable_id = @varId				
			END

		--EXEC [SSISDB].[catalog].[set_object_parameter_value] @object_type=20, @parameter_name=@vName, @object_name=@ProjectName, @folder_name=@ProjectFolderName, @project_name=@ProjectName, @value_type=R, @parameter_value=@vValue
		-- USE REFERENCED VALUE FROM ENVIRONMENT
		EXEC [SSISDB].[catalog].[set_object_parameter_value] @object_type=20, @parameter_name=@vName, @object_name=@ProjectName, @folder_name=@ProjectFolderName, @project_name=@ProjectName, @value_type=R, @parameter_value=@vName

		FETCH NEXT FROM @var_list INTO @vName, @vDescription, @vType, @vValue
	END

CLOSE @var_list
DEALLOCATE @var_list

IF NOT EXISTS (SELECT TOP(1) * FROM SSISDB.catalog.environment_references WHERE environment_name = @EnvName)
BEGIN
	EXEC SSISDB.catalog.create_environment_reference 
		@environment_name = @EnvName, 
		@reference_id = @EnvRefId OUTPUT,
		@project_name = @ProjectName,
		@folder_name = @ProjectFolderName,
		@reference_type = 'R' 
END
