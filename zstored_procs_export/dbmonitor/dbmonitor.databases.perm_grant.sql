-- Database: dbmonitor
-- Schema: databases
-- Procedure: perm_grant

CREATE proc databases.perm_grant
	(@direction varchar(20),
	@perm varchar(100),
	@user varchar(100),
	@execute char(1) = 'N')

as

declare @preposition varchar(5) = ''
declare @db varchar(100) = ''
declare @sql nvarchar(500) = ''
if @direction = 'REVOKE'
	set @preposition = 'FROM'
else set @preposition = 'TO'
declare cur cursor for 
	select [name] from sys.databases
	where [name] not in ('master','model','msdb','tempdb','dbmonitor','distribution','sandbox')
open cur
fetch next from cur into @db
while @@fetch_status <> -1
	begin
		set @sql = 'USE [' + @db + '] ' + @direction + ' ' + @perm + ' ' + @preposition + ' [' + @user + '];'
		print @sql
		if @execute = 'Y'
			exec (@sql)
		fetch next from cur into @db
	end
close cur
deallocate cur


/*
exec databases.perm_grant @direction = 'GRANT', @perm = 'SHOWPLAN', @user = 'AWACGBL\Group-AWAC-Dev-EDW', @execute = 'N'
declare @direction varchar(20) = 'GRANT'  -- SET THIS
declare @perm varchar(100) = 'SHOWPLAN'  -- SET THIS
declare @user varchar(100) = 'AWACGBL\Group-AWAC-Dev-EDW'  -- SET THIS
*/