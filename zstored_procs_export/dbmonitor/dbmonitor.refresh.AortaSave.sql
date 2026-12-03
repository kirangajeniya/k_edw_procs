-- Database: dbmonitor
-- Schema: refresh
-- Procedure: AortaSave

/*
EXEC DBMonitor.refresh.AortaSave 'EDW_PREPROD', 'aorta', 'GravityClaims'
EXEC DBMonitor.refresh.AortaSave 'EDW_PREPROD', 'aorta', 'GravityPolicyPremium'
EXEC DBMonitor.refresh.AortaSave 'EDW_PREPROD', 'aorta', 'GravityTerrorismPremium'
EXEC DBMonitor.refresh.AortaSave 'EDW_PREPROD', 'aorta', 'UsRiskAuto'
EXEC DBMonitor.refresh.AortaSave 'EDW_PREPROD', 'aorta', 'UsRiskProperty'
*/

CREATE PROC [refresh].[AortaSave]
	@db nvarchar(100),
	@schema nvarchar(100),
	@table nvarchar(100)
	
AS

SET NOCOUNT ON

DECLARE @insert nvarchar(max),
	@exists nvarchar(max),
	@identityON NVARCHAR(MAX),
	@identityOFF NVARCHAR(MAX)
	
SET @exists = 'IF EXISTS (SELECT * FROM DBMonitor.sys.objects WHERE object_id = OBJECT_ID(N''[DBMonitor].[' + @schema + '].[' + @table + '_TEMP]'') AND type in (N''U'')) TRUNCATE TABLE [DBMonitor].[' + @schema + '].[' + @table + '_TEMP]'
SET @insert = 'INSERT INTO [DBMonitor].[' + @schema + '].[' + @table + '_TEMP] SELECT * FROM [' + @db + '].['+ @schema + '].[' + @table + ']' 
SET @identityON = 'IF (SELECT COUNT(*) from [DBMonitor].sys.objects o inner join [DBMonitor].sys.columns c on o.object_id = c.object_id where c.is_identity = 1 AND o.name = ''' + @table + '_TEMP'') > 0 EXEC (''SET IDENTTITY INSERT [DBMonitor].[' + @schema + '].[' + @table + '_TEMP] ON'')'
SET @identityOFF = 'IF (SELECT COUNT(*) from [DBMonitor].sys.objects o inner join [DBMonitor].sys.columns c on o.object_id = c.object_id where c.is_identity = 1 AND o.name = ''' + @table + '_TEMP'') > 0 EXEC (''SET IDENTTITY INSERT [DBMonitor].[' + @schema + '].[' + @table + '_TEMP] OFF'')'

--PRINT @exists
--PRINT @identityON
--PRINT @insert
--PRINT @identityOFF
--PRINT ''

BEGIN TRY
	EXEC (@exists)
	EXEC (@identityON)
	EXEC (@insert)
	EXEC (@identityOFF)
	PRINT @table + ' INSERT SUCCESSFUL'
END TRY
BEGIN CATCH
	PRINT @table + ' INSERT FAILED: ' + ERROR_MESSAGE()
END CATCH
