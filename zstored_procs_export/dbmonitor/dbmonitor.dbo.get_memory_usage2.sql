-- Database: dbmonitor
-- Schema: dbo
-- Procedure: get_memory_usage2



CREATE PROCEDURE [dbo].[get_memory_usage2]
as
BEGIN

  -- Remove row counts from result sets
  SET NOCOUNT ON;

  -- Create a temporary table per integration instructions


  CREATE TABLE #Datadog
  (
    [metric] VARCHAR(255) NOT NULL,
    [type] VARCHAR(50) NOT NULL,
    [value] FLOAT NOT NULL,
    [tags] VARCHAR(255)
  );

with rp_mem as 
(
SELECT requestedmemmb requested_memory_mb, grantedmemMb granted_memory_mb
       , databasename database_name
	   , resource_pool
	   , ltrim(replace(replace(replace(left(text,150),char(10),' '),char(8),' '),char(9),' ')) sqltext
FROM awdba.resource_pool_memory_queue
)

insert into #datadog
SELECT 'sqlserver.resource_pool.requested_mem_MB' metric
       , 'gauge' type
       , requested_memory_Mb value
	   , 'resource_pool:' + resource_pool 
	   + ',' + 'database:'  + database_name 
	   + ',' + 'sql:'  + sqltext tags
FROM rp_mem
where requested_memory_Mb is NOT null
UNION ALL
SELECT 'sqlserver.resource_pool.granted_mem_MB' metric
       , 'gauge' type
	   , granted_memory_Mb value
	   , 'resource_pool:' + resource_pool 
	   + ',' + 'database:'  + database_name 
	   + ',' + 'sql:'  + sqltext tags
FROM rp_mem
where granted_memory_Mb is NOT null
UNION ALL
SELECT 'sqlserver.resource_pool.waiting_mem_grants_MB' metric
       , 'gauge' type
	   , requested_memory_Mb value
	   , 'resource_pool:' + resource_pool 
	   + ',' + 'database:'  + database_name 
	   + ',' + 'sql:'  + sqltext tags
FROM rp_mem
where granted_memory_Mb is null
UNION ALL
SELECT 'sqlserver.resource_pool.waiting_mem_grants' metric
       , 'gauge' type
	   , 1 value
	   , 'resource_pool:' + resource_pool 
	   + ',' + 'database:'  + database_name 
	   + ',' + 'sql:'  + sqltext tags
FROM rp_mem
where granted_memory_Mb is null

	-- Return the table
	SELECT * FROM #Datadog;


END
