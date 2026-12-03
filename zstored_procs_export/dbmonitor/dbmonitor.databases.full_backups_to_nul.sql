-- Database: dbmonitor
-- Schema: databases
-- Procedure: full_backups_to_nul

create proc databases.full_backups_to_nul
as

-- put everything in simple first
declare fulls cursor for
	select [name]
	from sys.databases
	where recovery_model_desc = 'FULL'
	and database_id > 4
declare @fulls varchar(100), @sql1 nvarchar(200)
open fulls
fetch next from fulls into @fulls
while @@FETCH_STATUS<>-1
	begin
		set @sql1 = 'ALTER DATABASE [' + @fulls + '] SET RECOVERY SIMPLE WITH NO_WAIT'
		exec (@sql1)
		fetch next from fulls into @fulls
	end
close fulls
deallocate fulls

-- query dw.dbo.databases for those to be in full, place them in it, and then take a backup to nul
if @@servername = 'AWNJTDW01\UAT'
	begin
		declare toChange cursor for
			select database_name
			from dw.dbmonitor.dbo.databases
			where recov_model_in_uat = 'full'
		declare @db varchar(25), @alter nvarchar(200), @backup nvarchar(200)
		open toChange
		fetch next from toChange into @db
		while @@FETCH_STATUS <> -1
			begin
				set @alter = 'ALTER DATABASE [' + @db + '] SET RECOVERY FULL WITH NO_WAIT'
				set @backup = 'BACKUP DATABASE [' + @db + '] TO DISK = N''nul'''
				exec (@alter)
				exec (@backup)
				fetch next from toChange into @db
			end
		close toChange
		deallocate toChange
	end



--ALTER DATABASE [Actuarial] SET RECOVERY FULL WITH NO_WAIT
--BACKUP DATABASE [Actuarial] TO DISK = N'nul'
 --BACKUP DATABASE DBMonitor TO DISK = N'nul'
 --select @@servername