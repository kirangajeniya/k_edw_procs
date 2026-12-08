USE SSISDB
GO

DECLARE @lConfigXML XML = '
<EnvironmentConfig>
	<Environment name="B4B3P" folder="B4B3PPayment">
		<Server>
			<ServerName>SSIS-UAT</ServerName>
			<ServerName>AWNJTSSISSQL01</ServerName>
			<ServerName>KAL-Test</ServerName>
			<ServerName>AWNJTKALI01</ServerName>
			<Variable name="B4B_3P_PAYMENT_DATABASE" type="String" description="Database for the B4B Third Party Transform Logic" value="B4B_3P_PYMTS" />
			<Variable name="B4B_3P_PAYMENT_SERVER" type="String" description="Server for the B4B Third Party Transform Logic" value="AWNJQSNSQL01" />
			<Variable name="DW_DATABASE" type="String" description="EDW Database, where the payment information is sourced" value="EDW_PREPROD" />
			<Variable name="DW_SERVER" type="String" description="EDW Database Server, where the payment information is sourced" value="DW" />
			<Variable name="PaymentFileTempDirectory" type="String" description="Directory where the JSON payment files will be prepared" value="\\awacgbl.com\awac\NewJersey\SUNGL\Sun6\Imports\B4B\Genius_JSON\Temp" />
			<Variable name="PaymentFileWatchedDirectory" type="String" description="Directory where the JSON payment files will be moved to after preparation for loading into B4B" value="\\awacgbl.com\awac\NewJersey\SUNGL\Sun6\Imports\B4B\Genius_JSON\Import_PAY" />
			<Variable name="WaitForGeniusDataMinutes" type="Int32" description="The time in minutes that the process will wait Genius payment data to become available if it isn''t already available when the process starts" value="120" />
			<Variable name="BeneficiaryIssuesDirectory" type="String" description="Directory where the Beneficiary Issues Report will be generated" value="\\awacgbl.com\awac\NewJersey\SUNGL\B4B\Audit Reports\UAT" />
			<Variable name="AlertEmailSMTPServer" type="String" description="The SMTP Server that will be used to send alert emails" value="smtprelay.awacgbl.com" />
			<Variable name="AlertEmailFrom" type="String" description="The email address that will appear in the from field for alert emails" value="edw.alerts@awacgbl.com" />
			<Variable name="AlertEmailTo" type="String" description="The email address(es) that email alerts will be sent to" value="Ben.Renshaw@awacexternal.com" />
			<Variable name="AlertEmailSubject" type="String" description="The text that will appear in the subject of email alerts" value="Genius Claims to B4B payment automation process has failed in UAT" />
			<Variable name="AlertEmailBody" type="String" description="The text that will appear in the body of email alerts" value="The Genius Claims to B4B payment automation process has failed in the UAT environment. Please refer to the following Confluence resource for information on how to identify the error that has occurred: https://alliedworld.atlassian.net/l/cp/4Vxy1JAH" />
		</Server>
		<Server>
			<ServerName>KAL-Prod</ServerName>
			<ServerName>AWNJPKALI01</ServerName>
			<ServerName>AWNJPSSISSQL01</ServerName>
			<Variable name="B4B_3P_PAYMENT_DATABASE" type="String" description="Database for the B4B Third Party Transform Logic" value="B4B_3P_PYMTS" />
			<Variable name="B4B_3P_PAYMENT_SERVER" type="String" description="Server for the B4B Third Party Transform Logic" value="AWNJPSNSQL01" />
			<Variable name="DW_DATABASE" type="String" description="EDW Database, where the payment information is sourced" value="EDW_PREPROD" />
			<Variable name="DW_SERVER" type="String" description="EDW Database Server, where the payment information is sourced" value="DW" />
			<Variable name="PaymentFileTempDirectory" type="String" description="Directory where the JSON payment files will be prepared" value="\\AWNJPSNAPP01\ImportPAYTemp" />
			<Variable name="PaymentFileWatchedDirectory" type="String" description="Directory where the JSON payment files will be moved to after preparation for loading into B4B" value="\\AWNJPSNAPP01\ImportPAY" />
			<Variable name="WaitForGeniusDataMinutes" type="Int32" description="The time in minutes that the process will wait Genius payment data to become available if it isn''t already available when the process starts" value="120" />
			<Variable name="BeneficiaryIssuesDirectory" type="String" description="Directory where the Beneficiary Issues Report will be generated" value="\\awacgbl.com\awac\NewJersey\SUNGL\B4B\Audit Reports" />
			<Variable name="AlertEmailSMTPServer" type="String" description="The SMTP Server that will be used to send alert emails" value="smtprelay.awacgbl.com" />
			<Variable name="AlertEmailFrom" type="String" description="The email address that will appear in the from field for alert emails" value="edw.alerts@awacgbl.com" />
			<Variable name="AlertEmailTo" type="String" description="The email address(es) that email alerts will be sent to" value="AWDatawarehousealerts@awacgbl.com" />
			<Variable name="AlertEmailSubject" type="String" description="The text that will appear in the subject of email alerts" value="Genius Claims to B4B payment automation process has failed in Production" />
			<Variable name="AlertEmailBody" type="String" description="The text that will appear in the body of email alerts" value="The Genius Claims to B4B payment automation process has failed in the Production environment. Please refer to the following Confluence resource for information on how to identify the error that has occurred: https://alliedworld.atlassian.net/l/cp/4Vxy1JAH" />
		</Server>
	</Environment>
</EnvironmentConfig>
'

DROP TABLE IF EXISTS #TypeMap

SELECT x.SSISType
	,x.DatabaseType
INTO #TypeMap
FROM (VALUES('String', 'nvarchar')
	,('Int32', 'int')
	) x (SSISType, DatabaseType)

DROP TABLE IF EXISTS #Environment

SELECT EnvironmentName = e.value('@name', 'VARCHAR(30)')
	,EnvironmentFolder = e.value('@folder', 'VARCHAR(30)')
INTO #Environment
FROM @lConfigXML.nodes('/EnvironmentConfig/Environment') x (e)

DROP TABLE IF EXISTS #EnvironmentVariables

SELECT EnvironmentName = e.value('@name', 'VARCHAR(30)')
	,EnvironmentFolder = e.value('@folder', 'VARCHAR(30)')
	,VariableName = v.value('@name', 'VARCHAR(256)')
	,VariableType = v.value('@type', 'VARCHAR(256)')
	,VariableDescription = v.value('@description', 'VARCHAR(256)')
	,VariableValue = v.value('@value', 'VARCHAR(256)')
	,VariantVariableValue = CAST(null as sql_variant)
INTO #EnvironmentVariables
FROM @lConfigXML.nodes('/EnvironmentConfig/Environment') w (e)
CROSS APPLY e.nodes('Server') x (s)
CROSS APPLY s.nodes('ServerName') y (sn)
CROSS APPLY s.nodes('Variable') z (v)
WHERE sn.value('text()[1]', 'VARCHAR(128)') = @@ServerName

DROP TABLE IF EXISTS #MissingTypeMapping

SELECT DISTINCT MissingMappingType = ev.VariableType
INTO #MissingTypeMapping
FROM #EnvironmentVariables ev
LEFT JOIN #TypeMap tm
	ON tm.SSISType = ev.VariableType
WHERE tm.SSISType IS NULL

IF EXISTS (SELECT 1 FROM #MissingTypeMapping)
BEGIN
	SELECT MissingMappingType
	FROM #MissingTypeMapping

	;THROW 50001, 'Types missing from the mapping table', 10
END

UPDATE ev
SET VariantVariableValue = CAST(CAST(ev.VariableValue AS NVARCHAR(4000)) AS sql_variant)
FROM #EnvironmentVariables ev
WHERE ev.VariableType = 'String'

UPDATE ev
SET VariantVariableValue = CAST(CAST(ev.VariableValue AS INT) AS sql_variant)
FROM #EnvironmentVariables ev
WHERE ev.VariableType = 'Int32'

DROP TABLE IF EXISTS #MissingVariantConversion

SELECT DISTINCT MissingVariantConversion = ev.VariableType
INTO #MissingVariantConversion
FROM #EnvironmentVariables ev
WHERE ev.VariableValue IS NOT NULL
	AND ev.VariantVariableValue IS NULL

IF EXISTS (SELECT 1 FROM #MissingTypeMapping)
BEGIN
	SELECT MissingVariantConversion
	FROM #MissingVariantConversion

	;THROW 50001, 'Types missing from the variant conversion logic', 10
END

-- create folders
DECLARE CFolder CURSOR FOR
SELECT e.EnvironmentFolder
FROM #Environment e
LEFT JOIN catalog.folders f
	ON f.name = e.EnvironmentFolder
WHERE f.name is null

DECLARE @EnvironmentFolder NVARCHAR(128)

OPEN CFolder
FETCH CFolder INTO @EnvironmentFolder

WHILE @@FETCH_STATUS = 0
BEGIN
	EXEC catalog.create_folder @folder_name = @EnvironmentFolder

	FETCH CFolder INTO @EnvironmentFolder
END

CLOSE CFolder
DEALLOCATE CFolder

-- create environments
DECLARE CEnvironment CURSOR FOR
SELECT e.EnvironmentName
	,e.EnvironmentFolder
FROM #Environment e
INNER JOIN catalog.folders f
	ON f.name = e.EnvironmentFolder
LEFT JOIN catalog.environments ce
	ON ce.folder_id = f.folder_id
	AND ce.name = e.EnvironmentName
WHERE ce.name is null

DECLARE @EnvironmentName NVARCHAR(128)

OPEN CEnvironment
FETCH CEnvironment INTO @EnvironmentName, @EnvironmentFolder

WHILE @@FETCH_STATUS = 0
BEGIN
	EXEC catalog.create_environment @folder_name = @EnvironmentFolder, @environment_name = @EnvironmentName

	FETCH CEnvironment INTO @EnvironmentName, @EnvironmentFolder
END

CLOSE CEnvironment
DEALLOCATE CEnvironment

-- create variables
DECLARE CVariable CURSOR FOR
SELECT EnvironmentName = COALESCE(ev.EnvironmentName, tev.EnvironmentName)
	,EnvironmentFolder = COALESCE(ev.EnvironmentFolder, tev.EnvironmentFolder)
	,VariableName = COALESCE(ev.VariableName, tev.VariableName)
	,ev.VariableType
	,VariableValue = ev.VariantVariableValue
	,ev.VariableDescription
	,ApplyType = CASE WHEN tev.EnvironmentName IS NULL THEN 'I' WHEN ev.EnvironmentName IS NULL THEN 'D' ELSE 'U' END
FROM (
	#EnvironmentVariables ev
	INNER JOIN catalog.folders f
		ON f.name = ev.EnvironmentFolder
	INNER JOIN catalog.environments e
		ON e.folder_id = f.folder_id
		AND e.name = ev.EnvironmentName
	INNER JOIN #TypeMap tm
		ON tm.SSISType = ev.VariableType
	)
FULL JOIN (
	catalog.environment_variables tiev
	INNER JOIN catalog.environments te
		ON te.environment_id = tiev.environment_id
	INNER JOIN catalog.folders tf
		ON tf.folder_id = te.folder_id
	INNER JOIN #EnvironmentVariables tev
		ON tev.EnvironmentFolder = tf.name
		AND tev.EnvironmentName = te.name
		AND tev.VariableName = tiev.name
	)
	ON tev.EnvironmentFolder = ev.EnvironmentFolder
	AND tev.EnvironmentName = ev.EnvironmentName
	AND tev.VariableName = ev.VariableName
	AND tiev.type = ev.VariableType
WHERE ev.EnvironmentName IS NULL
	OR tev.EnvironmentName IS NULL
	OR ev.VariableType != tiev.type
	OR (ev.VariableType = tiev.type AND ev.VariantVariableValue != tiev.value)

DECLARE @VariableName NVARCHAR(128)
DECLARE @VariableType NVARCHAR(128)
DECLARE @VariableValue SQL_VARIANT
DECLARE @VariableDescription NVARCHAR(1024)
DECLARE @ApplyType CHAR(1)

OPEN CVariable
FETCH CVariable INTO @EnvironmentName, @EnvironmentFolder, @VariableName, @VariableType, @VariableValue, @VariableDescription, @ApplyType

WHILE @@FETCH_STATUS = 0
BEGIN
	IF @ApplyType = 'D'
	BEGIN
		EXEC catalog.delete_environment_variable @folder_name = @EnvironmentFolder, @environment_name = @EnvironmentName, @variable_name = @VariableName
	END

	IF @ApplyType = 'U'
	BEGIN
		EXEC catalog.set_environment_variable_value @folder_name = @EnvironmentFolder, @environment_name = @EnvironmentName, @variable_name = @VariableName, @value = @VariableValue
	END

	IF @ApplyType = 'I'
	BEGIN
		EXEC catalog.create_environment_variable @folder_name = @EnvironmentFolder, @environment_name = @EnvironmentName, @variable_name = @VariableName, @data_type = @VariableType, @sensitive = 0, @Value = @VariableValue, @description = @VariableDescription
	END

	FETCH CVariable INTO @EnvironmentName, @EnvironmentFolder, @VariableName, @VariableType, @VariableValue, @VariableDescription, @ApplyType
END

CLOSE CVariable
DEALLOCATE CVariable

DECLARE CEnvironmentReference CURSOR FOR
SELECT e.EnvironmentFolder
	,e.EnvironmentName
	,ProjectName = p.name
FROM #Environment e
INNER JOIN catalog.folders f
	ON f.name = e.EnvironmentFolder
INNER JOIN catalog.projects p
	ON p.folder_id = f.folder_id
LEFT JOIN catalog.environment_references er
	ON er.project_id = p.project_id
WHERE er.project_id IS NULL

DECLARE @ProjectName NVARCHAR(128)
DECLARE @ReferenceID BIGINT

OPEN CEnvironmentReference
FETCH CEnvironmentReference INTO @EnvironmentFolder, @EnvironmentName, @ProjectName

WHILE @@FETCH_STATUS = 0
BEGIN
	EXEC catalog.create_environment_reference @folder_name = @EnvironmentFolder, @project_name = @ProjectName, @environment_name = @EnvironmentName, @reference_type = 'R', @reference_id = @ReferenceID OUTPUT

	FETCH CEnvironmentReference INTO @EnvironmentFolder, @EnvironmentName, @ProjectName
END

CLOSE CEnvironmentReference
DEALLOCATE CEnvironmentReference

DECLARE CObjectParameterReference CURSOR FOR
SELECT ev.EnvironmentFolder
	,ev.VariableName
	,ProjectName = p.name
FROM catalog.object_parameters op
INNER JOIN catalog.projects p
	ON p.project_id = op.project_id
INNER JOIN catalog.folders f
	ON f.folder_id = p.folder_id
INNER JOIN #EnvironmentVariables ev
	ON ev.EnvironmentFolder = f.name
	AND ev.VariableName = op.parameter_name
	AND ev.VariableType = op.data_type
INNER JOIN catalog.environment_references er
	ON er.environment_name = ev.EnvironmentName
	AND er.project_id = op.project_id
WHERE op.required = 1
	AND op.object_type = 20
	AND op.referenced_variable_name IS NULL

OPEN CObjectParameterReference
FETCH CObjectParameterReference INTO @EnvironmentFolder, @VariableName, @ProjectName

WHILE @@FETCH_STATUS = 0
BEGIN
	EXEC catalog.set_object_parameter_value  @object_type = 20, @folder_name = @EnvironmentFolder, @project_name = @ProjectName, @parameter_name = @VariableName, @parameter_value = @VariableName, @value_type = 'R'

	FETCH CObjectParameterReference INTO @EnvironmentFolder, @VariableName, @ProjectName
END

CLOSE CObjectParameterReference
DEALLOCATE CObjectParameterReference

--UPDATE op
--SET value_type = 'R'
--	,value_set = 1
--	,referenced_variable_name = ev.VariableName
--FROM internal.object_parameters op
--INNER JOIN internal.projects p
--	ON p.project_id = op.project_id
--INNER JOIN internal.folders f
--	ON f.folder_id = p.folder_id
--INNER JOIN #EnvironmentVariables ev
--	ON ev.EnvironmentFolder = f.name
--	AND ev.VariableName = op.parameter_name
--	AND ev.VariableType = op.parameter_data_type
--INNER JOIN internal.environment_references er
--	ON er.environment_name = ev.EnvironmentName
--	AND er.project_id = op.project_id
--WHERE op.required = 1




