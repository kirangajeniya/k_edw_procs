-- Database: dbmonitor
-- Schema: dbo
-- Procedure: datadog_GetDiskMetrics


-- Create a stored procedure with the name GetDiskMetrics

CREATE PROCEDURE [dbo].[datadog_GetDiskMetrics]
AS
BEGIN

  -- Remove row counts from result sets
  -- have to use a fixed table instead of temporary, because the SP is stepping through all databases
  SET NOCOUNT ON;
  TRUNCATE TABLE dbmonitor.dbo.disk_use_table;

  DECLARE @cmd varchar(500)  
  
    -- Create a temporary table per integration instructions

  CREATE TABLE #Datadog
  (
    [metric] VARCHAR(255) NOT NULL,
    [type] VARCHAR(50) NOT NULL,
    [value] FLOAT NOT NULL,
    [tags] VARCHAR(255)
  );

  -- Declare a temporary table to store the results of sp_spaceused

 
  SET @cmd='use [?]; insert into dbmonitor.dbo.disk_use_table EXEC sp_spaceused @oneresultset = 1 '  
  exec sp_MSforeachdb @cmd  


INSERT INTO #datadog (metric,type,value,tags)
SELECT 'sqlserver.disk.database_size' metric,
  'gauge' type, 
  CAST(SUBSTRING(database_size, 0, (select PATINDEX('% %', (database_size)))) AS FLOAT)*1024 value,
  'db:' + dut.database_name + ',role:UAT' tags
FROM dbmonitor.dbo.disk_use_table dut

INSERT INTO #datadog (metric,type,value,tags)
SELECT 'sqlserver.disk.index_size' metric,
  'gauge' type, 
  CAST(SUBSTRING(index_size, 0, (select PATINDEX('% %', (index_size)))) AS FLOAT)*1024*1024 value,
  'db:' + dut.database_name + ',role:UAT' tags
FROM dbmonitor.dbo.disk_use_table dut

INSERT INTO #datadog (metric,type,value,tags)
SELECT 'sqlserver.disk.data_size' metric,
  'gauge' type, 
  CAST(SUBSTRING(data, 0, (select PATINDEX('% %', (data)))) AS FLOAT)*1024*1024 value,
  'db:' + dut.database_name + ',role:UAT' tags
FROM dbmonitor.dbo.disk_use_table dut

	-- Return the table
	SELECT * FROM #Datadog 

END


