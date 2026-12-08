DECLARE @ProjectFolderName VARCHAR(MAX) = 'Procede'
DECLARE @ProjectFolderId INT
DECLARE @ProjectName VARCHAR(MAX) = 'ProcedeBatch'
DECLARE @ProjectId INT
DECLARE @EnvName VARCHAR(MAX) = 'PROCEDE_BATCH'
DECLARE @EnvId INT
DECLARE @EnvRefId INT

DECLARE @ErrMsg VARCHAR(2048)

--DECLARE @SRV VARCHAR(MAX) = 'AWNJQCEDESQL21'
--SELECT * FROM SSISDB.catalog.environment_references WHERE environment_name = 'PROCEDE_BATCH' 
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

INSERT INTO @var_table VALUES ( 'vsAlertBATProgBusinessUserEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
INSERT INTO @var_table VALUES ( 'vsAlertBATProgSupportEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
INSERT INTO @var_table VALUES ( 'vsAlertCashMessageEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailFrom', '', 'String', 'AWACGBL_EDW@awac.com')
INSERT INTO @var_table VALUES ( 'vsAlertMessageEmailTo', '', 'String', 'Vladimir.Savchuk@awacexternal.com,Vsevolod.Posviatenko@awacexternal.com,Brent.Dej@awacservices.com,masha.shtaveman@awacservices.com,laurie.angelicchio@awacexternal.com')
INSERT INTO @var_table VALUES ( 'vsBatchDataBackupLocation', '', 'String', '\\awacgbl.com\dfs\sqlbackups$\AWNJTCEDESQL21\AWNJTCEDEAPP21\Backups')
INSERT INTO @var_table VALUES ( 'vsCheckpointFileLocation', 'The project checkpoint file location', 'String', 'C:')
INSERT INTO @var_table VALUES ( 'vsETL', 'Envorinment DW SQL Server (DW, DW-UAT, etc)', 'String', 'DW-UAT')
INSERT INTO @var_table VALUES ( 'vsPSTOOLSExecPath', 'Path to remote execution tool on enviroment SQL server', 'String', 'D:\ProcedeExtracts\PsTools\psexec64.exe')

DECLARE @var_list CURSOR 

DECLARE @vName NVARCHAR(2048)
DECLARE @vDescription NVARCHAR(2048)
DECLARE @vType NVARCHAR(2048)
DECLARE @vValue NVARCHAR(2048)

SET @var_list = CURSOR FOR SELECT var_name, var_description, var_type, var_value FROM @var_table
OPEN @var_list FETCH NEXT FROM @var_list INTO @vName, @vDescription, @vType, @vValue

WHILE @@FETCH_STATUS = 0 
	BEGIN
		DECLARE @varId INT
		SELECT @varId = variable_id FROM [SSISDB].[internal].[environment_variables] WHERE [name] = @vName AND environment_id = @EnvId

		IF( @varId IS NULL )
			BEGIN
				EXEC [SSISDB].[catalog].[create_environment_variable] @variable_name=@vName, @sensitive=False, @description=@vDescription, @environment_name=@EnvName, @folder_name=@ProjectFolderName, @value=@vValue, @data_type=@vType
			END
		ELSE
			BEGIN
				UPDATE [SSISDB].[internal].[environment_variables]
					SET [value] = @vValue
				WHERE variable_id = @varId				
			END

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