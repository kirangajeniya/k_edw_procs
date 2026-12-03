-- Database: dbmonitor
-- Schema: databases
-- Procedure: All_Perms_DEV_REFRESH

CREATE proc [databases].[All_Perms_DEV_REFRESH]
as
create table #temp (sqlText varchar(500))
declare @db varchar(100), @sql nvarchar(max)

INSERT INTO #temp
SELECT 'USE master'

INSERT INTO #temp
SELECT sp.state_desc + N' ' + sp.permission_name + N' TO ' + cast(QUOTENAME(spl.name COLLATE DATABASE_DEFAULT) as nvarchar(256))
FROM sys.server_permissions sp
inner join sys.server_principals spl on (sp.grantee_principal_id = spl.principal_id)
where spl.name not like '##%' -- skip PBM accounts
and spl.name not in ('dbo', 'sa', 'public')
and spl.name not like ('%nt service%')
order by sp.permission_name, spl.name

INSERT INTO #temp
SELECT  DISTINCT
'EXEC master..sp_addsrvrolemember @loginame = N''' + m.name + ''', @rolename = N''' + sp.name + ''''
FROM sys.server_role_members AS srm
inner join sys.server_principals sp on (srm.role_principal_id = sp.principal_id)
inner join sys.server_principals m on (srm.member_principal_id = m.principal_id)
where sp.is_disabled = 0
and m.is_disabled = 0
and m.name not in ('dbo', 'sa', 'public')
and m.name not like ('%nt service%')
and m.name <> 'NT AUTHORITY\SYSTEM'
set nocount on

declare cur cursor for
	select sd.[name] from sys.databases sd inner join dw.dbmonitor.dbo.databases dd on dd.database_name = sd.name and dd.restore_to_DEV = 1
open cur
fetch next from cur into @db
while @@FETCH_STATUS<>-1
begin
	SET @sql = 'INSERT INTO #temp 
	SELECT ''USE ' + @db + ' '' + dp.state_desc + '' '' + dp.permission_name + '' TO '' + cast(QUOTENAME(dpl.name COLLATE DATABASE_DEFAULT) as nvarchar(500)) + ''''
	FROM ' + @db + '.sys.database_permissions AS dp
	INNER JOIN ' + @db + '.sys.database_principals AS dpl ON (dp.grantee_principal_id = dpl.principal_id)
	WHERE dp.major_id = 0
	and dpl.name not like ''##%''
	and dpl.name not in (''dbo'', ''sa'', ''public'')
	and dpl.name not like (''%nt service%'')
	ORDER BY dp.permission_name ASC, dp.state_desc ASC'
	--print @sql
	exec (@sql)
	fetch next from cur into @db
end
close cur
deallocate cur

declare cur2 cursor for
	select sd.[name] from sys.databases sd inner join dw.dbmonitor.dbo.databases dd on dd.database_name = sd.name and dd.restore_to_DEV = 1
open cur2
fetch next from cur2 into @db
while @@FETCH_STATUS<>-1
begin
	SET @sql = '
	INSERT INTO #temp
	SELECT DISTINCT ''USE ' + @db + ' EXEC sp_addrolemember @membername = '''''' + dp.name COLLATE DATABASE_DEFAULT + '''''', @rolename = '''''' + drole.name + ''''''''
	FROM ' + @db + '.sys.database_role_members AS drm
	inner join ' + @db + '.sys.database_principals drole on (drm.role_principal_id = drole.principal_id)
	inner join ' + @db + '.sys.database_principals dp on (drm.member_principal_id = dp.principal_id)
	where dp.name not in (''dbo'', ''sa'', ''public'')
	and dp.name not like (''%nt service%'')'
	fetch next from cur2 into @db
	--print @sql
	exec (@sql)
end
close cur2
deallocate cur2


declare cur3 cursor for
	select sd.[name] from sys.databases sd inner join dw.dbmonitor.dbo.databases dd on dd.database_name = sd.name and dd.restore_to_DEV = 1
open cur3
fetch next from cur3 into @db
while @@FETCH_STATUS<>-1
begin
	SET @sql = 'INSERT INTO #temp
	SELECT ''USE ' + @db + ' '' + dp.state_desc + N'' '' + dp.permission_name + N'' ON ''    + QUOTENAME(SCHEMA_NAME(obj.schema_id)) + ''.'' + QUOTENAME(obj.name)    + N'' TO '' + QUOTENAME(dpl.name COLLATE database_default) AS "T-SQL Script"
	FROM    ' + @db + '.sys.database_permissions AS dp
	INNER JOIN ' + @db + '.sys.objects AS obj ON ( dp.major_id = obj.[object_id] )
	INNER JOIN ' + @db + '.sys.database_principals AS dpl ON ( dp.grantee_principal_id = dpl.principal_id )
	LEFT JOIN ' + @db + '.sys.columns AS col ON ( col.column_id = dp.minor_id  AND col.[object_id] = dp.major_id)
	WHERE    obj.name NOT LIKE ''dt%''
	AND obj.is_ms_shipped = 0
	AND dpl.name NOT IN ( ''dbo'', ''sa'', ''public'' )
	and dpl.name not like (''%nt service%'')
	ORDER BY dp.permission_name ASC, dp.state_desc ASC'
	fetch next from cur3 into @db
	--print @sql
	exec (@sql)
end
close cur3
deallocate cur3

select * from #temp where sqlText is not null --and sqlText not like '%srv-sql%'

drop table #temp