-- Database: dbmonitor
-- Schema: refresh
-- Procedure: AortaFill

/*
EXEC DBMonitor.refresh.AortaFill 'EDW_PREPROD', 'aorta', 'GravityClaims'
EXEC DBMonitor.refresh.AortaFill 'EDW_PREPROD', 'aorta', 'GravityPolicyPremium'
EXEC DBMonitor.refresh.AortaFill 'EDW_PREPROD', 'aorta', 'GravityTerrorismPremium'
EXEC DBMonitor.refresh.AortaFill 'EDW_PREPROD', 'aorta', 'UsRiskAuto'
EXEC DBMonitor.refresh.AortaFill 'EDW_PREPROD', 'aorta', 'UsRiskProperty'
*/

CREATE PROC [refresh].[AortaFill]
	@db nvarchar(100),
	@schema nvarchar(100),
	@table nvarchar(100)
	
AS

SET NOCOUNT ON

DECLARE @insert nvarchar(max),
	@create nvarchar(max),
	@exists nvarchar(max),
	@identityON NVARCHAR(MAX),
	@identityOFF NVARCHAR(MAX)

SET @create = 'SELECT TOP 0 * INTO [' + @db + '].[' + @schema + '].[' + @table + '] FROM [DBMonitor].[' + @schema + '].[' + @table + '_TEMP] '
SET @insert = 'INSERT INTO [' + @db + '].[' + @schema + '].[' + @table + '] ' + 'SELECT '
SET @exists = 'IF EXISTS (SELECT * FROM ' + @db + '.sys.objects WHERE object_id = OBJECT_ID(N''[' + @db + '].[' + @schema + '].[' + @table + ']'') AND type in (N''U'')) DROP TABLE ['+ @db + '].[' + @schema + '].[' + @table + ']'
SET @insert = @insert + '* FROM [DBMonitor].[' + @schema + '].[' + @table + '_TEMP]'
SET @identityON = 'IF (SELECT COUNT(*) from [' + @db + '].sys.objects o inner join [' + @db + '].sys.columns c on o.object_id = c.object_id where c.is_identity = 1 AND o.name = ''' + @table + ''') > 0 EXEC (''SET IDENTTITY INSERT [' +  + @db + '].[' + @schema + '].[' + @table + '] ON'')'
SET @identityOFF = 'IF (SELECT COUNT(*) from [' + @db + '].sys.objects o inner join [' + @db + '].sys.columns c on o.object_id = c.object_id where c.is_identity = 1 AND o.name = ''' + @table + ''') > 0 EXEC (''SET IDENTTITY INSERT [' +  + @db + '].[' + @schema + '].[' + @table + '] OFF'')'


BEGIN TRY
	EXEC (@exists)
	EXEC (@create)
	EXEC (@identityON)
	EXEC (@insert)
	EXEC (@identityOFF)
	PRINT @table + ' FILL SUCCESSFUL'
END TRY
BEGIN CATCH
	PRINT @table + 'FILL FAILED: ' + ERROR_MESSAGE()
END CATCH


--PRINT @exists
--PRINT @create
--PRINT @identityON
--PRINT @insert
--PRINT @identityOFF
--PRINT ''
