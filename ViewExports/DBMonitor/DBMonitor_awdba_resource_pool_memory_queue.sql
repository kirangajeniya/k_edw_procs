



CREATE view [awdba].[resource_pool_memory_queue] as
SELECT s.login_name, qmg.session_id, db_name(s.database_id) DatabaseName,requested_memory_kb / 1024 as RequestedMemMb, 
granted_memory_kb / 1024 as GrantedMemMb, text
, rp.name resource_pool
FROM sys.dm_exec_query_memory_grants qmg
join sys.dm_exec_sessions s on qmg.session_id=s.session_id
CROSS APPLY sys.dm_exec_sql_text(sql_handle)
, sys.dm_resource_governor_resource_pools rp
where qmg.pool_id = rp.pool_id

