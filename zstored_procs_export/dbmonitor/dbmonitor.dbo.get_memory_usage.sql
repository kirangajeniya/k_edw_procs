-- Database: dbmonitor
-- Schema: dbo
-- Procedure: get_memory_usage



cREATE PROCEDURE [dbo].[get_memory_usage]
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
SELECT sum(requested_memory_kb)/1024 requested_memory_Mb, sum(granted_memory_kb)/1024 granted_memory_Mb
       , db_name(s.database_id) database_name
	   , rp.name resource_pool
FROM sys.dm_exec_query_memory_grants qmg
join sys.dm_exec_sessions s on qmg.session_id=s.session_id
, sys.dm_resource_governor_resource_pools rp
where qmg.pool_id = rp.pool_id
group by s.database_id, rp.name
)

insert into #datadog
SELECT 'sqlserver.resource_pool.requested_mem_MB' metric
       , 'gauge' type
       , requested_memory_Mb value
       , 'database:' + database_name + ',' + 'resource_pool:' + resource_pool tags
FROM rp_mem
where requested_memory_Mb is NOT null
UNION ALL
SELECT 'sqlserver.resource_pool.granted_mem_MB' metric
       , 'gauge' type
	   , granted_memory_Mb value
       , 'database:' + database_name + ',' + 'resource_pool:' + resource_pool tags
FROM rp_mem
where granted_memory_Mb is NOT null
UNION ALL
SELECT 'sqlserver.resource_pool.waiting_mem_grants_MB' metric
       , 'gauge' type
	   , requested_memory_Mb value
       , 'database:' + database_name + ',' + 'resource_pool:' + resource_pool tags
FROM rp_mem
where granted_memory_Mb is null
UNION ALL
SELECT 'sqlserver.resource_pool.waiting_mem_grants' metric
       , 'gauge' type
	   , 1 value
       , 'database:' + database_name + ',' + 'resource_pool:' + resource_pool tags
FROM rp_mem
where granted_memory_Mb is null

	-- Return the table
	SELECT * FROM #Datadog;


END
