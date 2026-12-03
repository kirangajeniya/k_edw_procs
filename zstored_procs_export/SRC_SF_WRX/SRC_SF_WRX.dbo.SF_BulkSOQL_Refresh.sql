-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_BulkSOQL_Refresh


Create PROCEDURE [dbo].[SF_BulkSOQL_Refresh]
	@table_server sysname,
	@table_name sysname,
	@options nvarchar(500) = null
AS
-- NOTE: This stored procedure will not work on SQL 2000.
--
-- Parameters: @table_server           - Salesforce Linked Server name (i.e. SALESFORCE)
--             @table_name             - Salesforce object to copy (i.e. Account)

-- @ProgDir - Directory containing the DBAmpNet2.exe. Defaults to the DBAmp program directory
-- If needed, modify this for your installation
declare @ProgDir   	varchar(250) 
set @ProgDir = 'C:\"Program Files"\CData\"CData DBAmp"\bin\'

declare @Command 	nvarchar(4000)
declare @Result 	int
declare @sql		nvarchar(max)
declare @parmlist	nvarchar(4000)
declare @columnList nvarchar(max)
declare @deletecolumnList nvarchar(max)
declare @colname	nvarchar(500)
declare @time_now	char(8)
declare @usingQueryAll bit = 0
set NOCOUNT ON

print '--- Starting SF_BulkSOQL_Refresh for ' + @table_name + ' ' +  dbo.SF_Version()
declare @LogMessage nvarchar(max)
declare @SPName nvarchar(50)
set @SPName = 'SF_BulkSOQL_Refresh:' + Convert(nvarchar(255), NEWID(), 20)
set @LogMessage = 'Parameters: ' + @table_server + ' ' + @table_name
set @LogMessage = @LogMessage + ' ' + ' Version: ' +  dbo.SF_Version()
exec SF_Logger @SPName, N'Starting', @LogMessage

declare @delim_table_name sysname
declare @refresh_table sysname
declare @delim_refresh_table sysname
declare @delta_table sysname
declare @delim_delta_table sysname
declare @SOQLTable sysname

declare @server sysname
declare @database sysname
declare @timestamp_col_name nvarchar(2000)
declare @is_history_table int
declare @diff_schema_count int
declare @ParmDefinition nvarchar(500)
declare @SOQLStatement nvarchar(max)
declare @TempSOQLStatement nvarchar(max)
declare @start_time smalldatetime
declare @last_time_converted VARCHAR(33)

declare @isTemporalTable bit
set @isTemporalTable = 0
exec SF_IsTemporalTable @table_name, @isTemporalTable Output

if @isTemporalTable = 1
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: ' + @table_name + ' must not be a Temporal table in order to replicate.' 
    set @LogMessage = 'Error: ' + @table_name + ' must not be a Temporal table in order to replicate.'
    exec SF_Logger @SPName, N'Message', @LogMessage
    GOTO ERR_HANDLER
End

declare @big_object_index int
set @big_object_index = CHARINDEX(REVERSE('__b'),REVERSE(@table_name))

if (@big_object_index = 1)
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: Big Objects are not supported with SF_BulkSOQL_Refresh ' 
    set @LogMessage = 'Error: Big Objects are not supported with SF_BulkSOQL_Refresh'
    exec SF_Logger @SPName, N'Message', @LogMessage
    GOTO ERR_HANDLER
End

if LOWER(@options) = 'queryall'
Begin
	set @usingQueryAll = 1
End

-- Put delimeters around names so we can name tables User, etc...
set @delim_table_name = '[' + @table_name + ']'
set @refresh_table = 'TableRefreshTime'
set @delim_refresh_table = '[' + @refresh_table + ']'
set @delta_table = @table_name + '_Delta' + CONVERT(nvarchar(30), GETDATE(), 126) 
set @delim_delta_table = '[' + @delta_table + ']'
set @SOQLTable = @table_name + '_SOQL'

-- Determine whether the local table and the previous copy exist
declare @table_exist int
declare @refresh_exist int
declare @delta_exist int
declare @deleted_exist int
declare @char_count varchar(10)

set @table_exist = 0
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@table_name)
        set @table_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Create table to track refresh times
set @refresh_exist = 0
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@refresh_table)
        set @refresh_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER
if (@refresh_exist = 0)
begin
   exec ('Create Table ' + @refresh_table + ' (TblName nvarchar(255) null, LastRefreshTime datetime null default CURRENT_TIMESTAMP) ')
   IF (@@ERROR <> 0) GOTO ERR_HANDLER
end

--Check if SOQL table exists
declare @soqltable_exist int
set @soqltable_exist = 0

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@SOQLTable)
        set @soqltable_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

if @soqltable_exist = 0
Begin
   Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
   print @time_now + ': Error: The ' + @SOQLTable + ' table does not exist. Create an ' + @SOQLTable + ' table and populate it with a valid SOQL statement.'
   set @LogMessage = 'Error: The ' + @SOQLTable + ' table does not exist. Create an ' + @SOQLTable + ' table and populate it with a valid SOQL statement.'
   exec SF_Logger @SPName, N'Message', @LogMessage
   GOTO ERR_HANDLER
End

select @sql = N'select @SOQLStatementOut = SOQL from ' + @table_name + '_SOQL'
set @ParmDefinition = N'@SOQLStatementOut nvarchar(max) OUTPUT'
exec sp_executesql @sql, @ParmDefinition, @SOQLStatementOut = @SOQLStatement OUTPUT 

-- Get the last refresh time from the refresh table
-- This serves as the 'last run' time for the refresh
-- We subtract 60 mins to allow for long units of work on the salesforce side
declare @last_time smalldatetime
declare @last_time_GMT smalldatetime
declare @last_time_local smalldatetime
declare @table_crtime smalldatetime

-- Get create time of the base table. This is the last replicate time
select @table_crtime = DATEADD(mi,-60,create_date) FROM sys.objects WHERE name = @table_name and type='U'

Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Local table created at: ' + ISNULL(convert(varchar, @table_crtime, 20), 'does not exist')
set @LogMessage = 'Local table created at: ' + ISNULL(convert(varchar, @table_crtime, 20), 'does not exist')
exec SF_Logger @SPName, N'Message', @LogMessage

-- Get the latest timestamp from the Refresh table
select @sql = 'Select @LastTimeOUT = DATEADD(mi,-60,LastRefreshTime) from ' + @refresh_table 
select @sql = @sql + ' where TblName= ''' + @table_name + ''''
select @parmlist = '@LastTimeOUT datetime OUTPUT'
exec sp_executesql @sql,@parmlist, @LastTimeOUT=@last_time OUTPUT
IF (@@ERROR <> 0 OR @last_time is null)
begin
	set @last_time = @table_crtime
end

-- if the last refresh time was before the last replicate time, use the last replicate time instead
-- 150 is two hours ahead of last created time of local table, plus the 30 min backup
-- Below takes into account if there was a refresh ran while a replicate was still completing
if (@last_time < DATEADD(mi,150,@table_crtime))
   set @last_time = @table_crtime

set @last_time_local = @last_time

-- Are we using GMT locally
declare @isConvertToGMT bit
set @isConvertToGMT = 0
exec SF_IsConvertToGMT @table_server, @isConvertToGMT Output

-- If yes then convert last_time to GMT
SET @last_time_GMT = DATEADD(Hour, DATEDIFF(Hour, GETDATE(), GETUTCDATE()), @last_time)
if (@isConvertToGMT = 1)
begin
  	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': DBAmp is using GMT for all datetime calculations.'
	set @last_time = @last_time_GMT
end

--convert last_time to UTC time with iso 8601 and offset
if @isConvertToGMT = 1
	set @last_time_converted = CONVERT(VARCHAR(33), @last_time, 126) + 'Z'
else
	set @last_time_converted = CONVERT(VARCHAR(33), DATEADD(Hour, DATEDIFF(Hour, GETDATE(), GETUTCDATE()), @last_time), 126) + 'Z'

Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Using last run time of ' + Convert(nvarchar(24),@last_time,120)
set @LogMessage = 'Using last run time of ' + Convert(nvarchar(24),@last_time,120) 
exec SF_Logger @SPName,N'Message', @LogMessage

-- If the delta table exists, drop it
set @delta_exist = 0;
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME=@delta_table)
        set @delta_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

if (@delta_exist = 1)
        exec ('Drop table ' + @delim_delta_table)
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Retrieve current server name and database
select @server = @@servername, @database = DB_NAME()
SET @server = CAST(SERVERPROPERTY('ServerName') AS sysname) 

-- Create an empty local table with the current structure of the SOQL statement
set @TempSOQLStatement = @SOQLStatement
set @TempSOQLStatement = REPLACE(@TempSOQLStatement, '''', '''''')
set @TempSOQLStatement = REPLACE(@TempSOQLStatement, char(13) + char(10), ' ')
set @TempSOQLStatement = REPLACE(@TempSOQLStatement, char(9), ' ')

declare @index_of_where int
set @index_of_where = CHARINDEX(' where ', @TempSOQLStatement, 0)

--If where column exists, error out
if @index_of_where > 0
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': The SOQL statement contains a where clause and therefore cannot be refreshed.'
	set @LogMessage = 'The SOQL statement contains a where clause and therefore cannot be refreshed.'
	exec SF_Logger @SPName, N'Message', @LogMessage 
	GOTO ERR_HANDLER
End

If not exists(select Data
	from SF_Split(LOWER(@TempSOQLStatement), ',', 1) 
	where Data like '%id%' or Data like '%*%')
	Begin
	   Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	   print @time_now + ': Error: The SOQL statement must contain the Id column.' 
	   set @LogMessage = 'Error: The SOQL statement must contain the Id column.'
	   exec SF_Logger @SPName, N'Message', @LogMessage
	   GOTO ERR_HANDLER
	End

If not exists(select Data
	from SF_Split(LOWER(@TempSOQLStatement), ',', 1) 
	where Data like '%systemmodstamp%' or Data like '%*%')
	Begin
	   Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	   print @time_now + ': Error: The SOQL statement must contain the SystemModstamp column.' 
	   set @LogMessage = 'Error: The SOQL statement must contain the SystemModstamp column.'
	   exec SF_Logger @SPName, N'Message', @LogMessage
	   GOTO ERR_HANDLER
	End

begin try
	exec ('Select * into ' + @delim_delta_table + ' from openquery(' + @table_server + ', ' + '''' + @TempSOQLStatement + ' Limit 0' + '''' + ') where 1=0')
end try
begin catch
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error when creating delta table. ' + ERROR_MESSAGE()
	set @LogMessage = 'Error when creating delta table. ' + ERROR_MESSAGE()
	exec SF_Logger @SPName, N'Message', @LogMessage 
	GOTO ERR_HANDLER
end catch

-- Remember query time as the the start of the interval
declare @queryTime datetime
select @queryTime = (Select CURRENT_TIMESTAMP)

set @TempSOQLStatement = RTRIM(@TempSOQLStatement)
if @usingQueryAll = 1
Begin
	set @TempSOQLStatement = @TempSOQLStatement + '_QueryAll'
End

-- Populate new delta table with updated rows	
begin try
	exec ('Insert ' + @delim_delta_table + ' Select * from openquery(' + @table_server + ', ' + '''' + @TempSOQLStatement + ' where SystemModstamp > ' + @last_time_converted + '''' + ')')
end try	
begin catch
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred populating delta table with updated rows. ' + ERROR_MESSAGE()
	set @LogMessage = 'Error occurred populating delta table with updated rows. ' + ERROR_MESSAGE()
	exec SF_Logger @SPName, N'Message', @LogMessage 
	GOTO ERR_HANDLER
end catch

-- Delete any overlap rows in the delta table
-- These are rows we've already synched but got picked up due to the 10 min sliding window
select @sql = 'delete ' + @delim_delta_table + ' where exists '
select @sql = @sql + '(select Id from ' + @delim_table_name + ' where Id= ' + @delim_delta_table +'.Id '
select @sql = @sql + ' and SystemModstamp = ' + @delim_delta_table + '.SystemModstamp)'
exec sp_executesql @sql
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Get the count of records from the delta table
declare @delta_count int
select @sql = 'Select @DeltaCountOUT = Count(*) from ' + @delim_delta_table
select @parmlist = '@DeltaCountOUT int OUTPUT'
exec sp_executesql @sql,@parmlist, @DeltaCountOUT=@delta_count OUTPUT
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Print number of rows in delta table
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
Select @char_count = (select CAST(@delta_count as VARCHAR(10)))
print @time_now + ': Identified ' + @char_count + ' updated/inserted rows.'
set @LogMessage = 'Identified ' + @char_count + ' updated/inserted rows.'
exec SF_Logger @SPName, N'Message',@LogMessage

-- If no records have changed then move on to deletes
if (@delta_count = 0) goto DELETE_PROCESS

---- Check to see if the column structure is the same
declare @cnt1 int
declare @cnt2 int
Select @cnt1 = Count(*) FROM INFORMATION_SCHEMA.COLUMNS v1 WHERE v1.TABLE_NAME=@delta_table
		AND NOT EXISTS (Select COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS v2 
		Join INFORMATION_SCHEMA.TABLES t1
		On v2.TABLE_NAME = t1.TABLE_NAME and t1.TABLE_SCHEMA = v2.TABLE_SCHEMA
		where (t1.TABLE_TYPE = 'BASE TABLE') and
		v2.TABLE_NAME=@table_name and v1.COLUMN_NAME = v2.COLUMN_NAME 
		and (v1.DATA_TYPE = v2.DATA_TYPE or (v1.DATA_TYPE = 'ntext' and v2.DATA_TYPE = 'nvarchar') or (v1.DATA_TYPE = 'image' and v2.DATA_TYPE = 'varbinary'))
		and (ISNULL(v1.CHARACTER_MAXIMUM_LENGTH,0) = ISNULL(v2.CHARACTER_MAXIMUM_LENGTH,0) or v1.DATA_TYPE = 'ntext' or v1.DATA_TYPE = 'image'))
IF (@@ERROR <> 0) GOTO ERR_HANDLER

Select @cnt2 = Count(*) FROM INFORMATION_SCHEMA.COLUMNS v1
		Join INFORMATION_SCHEMA.TABLES t1
		On v1.TABLE_NAME = t1.TABLE_NAME and t1.TABLE_SCHEMA = v1.TABLE_SCHEMA
		WHERE (t1.TABLE_TYPE = 'BASE TABLE') and v1.TABLE_NAME= @table_name
		AND NOT EXISTS (Select COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS v2 where 
		v2.TABLE_NAME=@delta_table and v1.COLUMN_NAME = v2.COLUMN_NAME 
		and (v1.DATA_TYPE = v2.DATA_TYPE or (v1.DATA_TYPE = 'nvarchar' and v2.DATA_TYPE = 'ntext') or (v1.DATA_TYPE = 'varbinary' and v2.DATA_TYPE = 'image'))
		and (ISNULL(v1.CHARACTER_MAXIMUM_LENGTH,0) = ISNULL(v2.CHARACTER_MAXIMUM_LENGTH,0) or v1.DATA_TYPE = 'nvarchar' or v1.DATA_TYPE = 'varbinary'))
IF (@@ERROR <> 0) GOTO ERR_HANDLER

set @diff_schema_count = @cnt1 + @cnt2

if (@diff_schema_count > 0)
begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	
		Select v1.COLUMN_NAME into #Test1 FROM INFORMATION_SCHEMA.COLUMNS v1 WHERE v1.TABLE_NAME=@delta_table 
		And v1.COLUMN_NAME Not in (Select COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS v2 
		Join INFORMATION_SCHEMA.TABLES t1
		On v2.TABLE_NAME = t1.TABLE_NAME and t1.TABLE_SCHEMA = v2.TABLE_SCHEMA
		where (t1.TABLE_TYPE = 'BASE TABLE') and
		v2.TABLE_NAME=@table_name and v1.COLUMN_NAME = v2.COLUMN_NAME 
		and (v1.DATA_TYPE = v2.DATA_TYPE or (v1.DATA_TYPE = 'ntext' and v2.DATA_TYPE = 'nvarchar') or (v1.DATA_TYPE = 'image' and v2.DATA_TYPE = 'varbinary'))
		and (ISNULL(v1.CHARACTER_MAXIMUM_LENGTH,0) = ISNULL(v2.CHARACTER_MAXIMUM_LENGTH,0) or v1.DATA_TYPE = 'ntext' or v1.DATA_TYPE = 'image'))

		Select v1.COLUMN_NAME into #Test2 FROM INFORMATION_SCHEMA.COLUMNS v1 
		Join INFORMATION_SCHEMA.TABLES t1
		On v1.TABLE_NAME = t1.TABLE_NAME and t1.TABLE_SCHEMA = v1.TABLE_SCHEMA
		WHERE (t1.TABLE_TYPE = 'BASE TABLE') and v1.TABLE_NAME=@table_name 
		AND v1.COLUMN_NAME not in (Select COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS v2 where 
		v2.TABLE_NAME=@delta_table and v1.COLUMN_NAME = v2.COLUMN_NAME 
		and (v1.DATA_TYPE = v2.DATA_TYPE or (v1.DATA_TYPE = 'nvarchar' and v2.DATA_TYPE = 'ntext') or (v1.DATA_TYPE = 'varbinary' and v2.DATA_TYPE = 'image'))
		and (ISNULL(v1.CHARACTER_MAXIMUM_LENGTH,0) = ISNULL(v2.CHARACTER_MAXIMUM_LENGTH,0) or v1.DATA_TYPE = 'nvarchar' or v1.DATA_TYPE = 'varbinary'))

	  declare @ColumnName sysname

	  declare ColumnCompare_cursor cursor 
	  for 
		 select a.COLUMN_NAME from #Test1 a

	  open ColumnCompare_cursor

	  while 1 = 1
	  begin
	  fetch next from ColumnCompare_cursor into @ColumnName
		if @@error <> 0 or @@fetch_status <> 0 break
		    begin
				print @time_now + ': Error: ' + @ColumnName + ' exists in the delta table but does not exist in the local table or has a different definition.'
				set @LogMessage = 'Error: ' + @ColumnName + ' exists in the delta table but does not exist in the local table or has a different definition.'
				exec SF_Logger @SPName, N'Message',@LogMessage
			end
	  end

	  close ColumnCompare_cursor
	  deallocate ColumnCompare_cursor

	  declare ColumnCompare2_cursor cursor 
	  for 	
	     select a.COLUMN_NAME from #Test2 a

	  open ColumnCompare2_cursor

	  while 1 = 1
	  begin
	  fetch next from ColumnCompare2_cursor into @ColumnName
		if @@error <> 0 or @@fetch_status <> 0 break
		    begin
				print @time_now + ': Error: ' + @ColumnName + ' exists in the local table but does not exist in the delta table or has a different definition.'
				set @LogMessage = 'Error: ' + @ColumnName + ' exists in the local table but does not exist in the delta table or has a different definition.'
				exec SF_Logger @SPName, N'Message',@LogMessage
			end
	  end

	  close ColumnCompare2_cursor
	  deallocate ColumnCompare2_cursor

	  print @time_now + ': Error: Table schema has changed and therefore the table cannot be refreshed.'
	  set @LogMessage = 'Error: Table schema has changed and therefore the table cannot be refreshed.'
	  exec SF_Logger @SPName, N'Message',@LogMessage
	  exec ('Drop table ' + @delim_delta_table)
  	  GOTO ERR_HANDLER	
end

-- Schemas match, build list of columns
declare colname_cursor cursor for 
	SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS v1 WHERE v1.TABLE_NAME= @table_name 
	AND EXISTS (Select COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS v2 
	where v2.TABLE_NAME= @delta_table 
	and v1.COLUMN_NAME = v2.COLUMN_NAME 
	and (v1.DATA_TYPE = v2.DATA_TYPE or (v1.DATA_TYPE = 'nvarchar' and v2.DATA_TYPE = 'ntext') or (v1.DATA_TYPE = 'varbinary' and v2.DATA_TYPE = 'image')) 
	and v1.TABLE_SCHEMA = v2.TABLE_SCHEMA
	and (ISNULL(v1.CHARACTER_MAXIMUM_LENGTH,0) = ISNULL(v2.CHARACTER_MAXIMUM_LENGTH,0) or v1.DATA_TYPE = 'nvarchar' or v1.DATA_TYPE = 'varbinary'))

OPEN colname_cursor
set @columnList = ''

while 1 = 1
begin
	fetch next from colname_cursor into @colname
	if @@error <> 0 or @@fetch_status <> 0 break
	set @columnList = @columnList + '[' + @colname + ']' + ','
end
close colname_cursor
deallocate colname_cursor

SET @columnList = SUBSTRING(@columnList, 1, Len(@columnList) - 1)

DELETE_PROCESS:
declare @deleted_table sysname
declare @deleted_table_ts sysname
declare @delim_deleted_table sysname

--Parse out object name in SOQL statement
declare @index_of_from int
declare @index_of_space_after_object_name int
declare @object_name nvarchar(255)
declare @length int

set @TempSOQLStatement = LOWER(@TempSOQLStatement)
set @length = LEN(@TempSOQLStatement)
set @index_of_from = CHARINDEX(' from ', @TempSOQLStatement, 0) + 6
set @index_of_space_after_object_name = CHARINDEX(' ', @TempSOQLStatement, @index_of_from)

if @index_of_space_after_object_name = 0
Begin
	set @object_name = SUBSTRING(@TempSOQLStatement, @index_of_from, @length - @index_of_from + 1)
End
else
Begin
	set @object_name = SUBSTRING(@TempSOQLStatement, @index_of_from, @index_of_space_after_object_name - @index_of_from)
end

--Parse out _queryall appended to end of object name
declare @index_of_query_all int
set @length = LEN(@object_name)
set @index_of_query_all = CHARINDEX('_queryall', @object_name, 0) - 1
if @index_of_query_all > -1
Begin
	set @object_name = LEFT(@object_name, @index_of_query_all)
End

set @deleted_table = @object_name + '_Deleted'
set @deleted_table_ts = @deleted_table + CONVERT(nvarchar(30), GETDATE(), 126)
set @delim_deleted_table = '[' + @deleted_table_ts + ']'

-- If the deleted table exists, drop it and recreate it
set @deleted_exist = 0;
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME=@deleted_table_ts)
        set @deleted_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

if (@deleted_exist = 1)
        exec ('Drop table ' + @delim_deleted_table)
IF (@@ERROR <> 0) GOTO ERR_HANDLER

select @sql = 'Create table ' +  @delim_deleted_table + ' (Id nchar(18) null ) '
exec (@sql)
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Object supports GetDelete api so use it to retrieve deleted ids
select @sql = 'Insert ' + @delim_deleted_table + ' Select Id from openquery(' 
select @sql = @sql + @table_server + ','
select @sql = @sql + '''EXEC GetDeleted ObjectType=''''' + @object_name +''''','
select @sql = @sql + ' StartDate=''''' + Convert(nvarchar(24),@last_time_local,120) + ''''''
select @sql = @sql + ' ,EndDate=''''' + Convert(nvarchar(24),GETDATE(),120) +''''''')'

BEGIN TRY
	   	exec (@sql)
END TRY
BEGIN CATCH
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred fetching deleted rows.'	
	set @LogMessage = 'Error occurred fetching deleted rows.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	print @time_now +
		': Error: ' + ERROR_MESSAGE();
	set @LogMessage = 'Error: ' + ERROR_MESSAGE()
	exec SF_Logger @SPName, N'Message', @LogMessage
		
     -- Roll back any active or uncommittable transactions before
     -- inserting information in the ErrorLog.
     IF XACT_STATE() <> 0
     BEGIN
         ROLLBACK TRANSACTION;
     END
     Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
     goto ERR_HANDLER
END CATCH

-- Delete any rows in the deleted table that already have been deleted
-- These are rows we've already synched but got picked up due to the 10 min sliding window
select @sql = 'delete ' + @delim_deleted_table + ' where not exists '
select @sql = @sql + '(select Id from ' + @delim_table_name + ' where Id= ' + @delim_deleted_table +'.Id)'
exec sp_executesql @sql
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Get the count of records from the deleted table
declare @deleted_count int
select @sql = 'Select @DeletedCountOUT = Count(*) from ' + @delim_deleted_table
select @parmlist = '@DeletedCountOUT int OUTPUT'
exec sp_executesql @sql,@parmlist, @DeletedCountOUT=@deleted_count OUTPUT
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Print number of rows in deleted table
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
Select @char_count = (select CAST(@deleted_count as VARCHAR(10)))
print @time_now + ': Identified ' + @char_count + ' deleted rows.'
set @LogMessage = 'Identified ' + @char_count + ' deleted rows.'
exec SF_Logger @SPName,N'Message', @LogMessage

if @usingQueryAll = 0
Begin
	if (@deleted_count <> 0)
	begin
		-- Delete rows from local table that exist in deleted table
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Removing deleted rows from ' + @table_name 
		set @LogMessage = 'Removing deleted rows from ' + @table_name
		exec SF_Logger @SPName, N'Message', @LogMessage

		select @sql = 'delete ' + @delim_table_name + ' where Id IN (select Id from ' + @delim_deleted_table + ' )'
		exec sp_executesql @sql
		IF (@@ERROR <> 0) GOTO ERR_HANDLER
	end
End

SKIPDELETED:
if (@delta_count > 0)
begin
	BEGIN TRAN
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Adding updated/inserted rows into ' + @table_name 
	set @LogMessage = 'Adding updated/inserted rows into ' + @table_name
	exec SF_Logger @SPName, N'Message', @LogMessage

	-- Delete rows from local table that exist in delta table
	select @sql = 'delete ' + @delim_table_name + ' where Id IN (select Id from ' + @delim_delta_table + ' )'
	exec sp_executesql @sql
	IF (@@ERROR <> 0) 
	begin
	   ROLLBACK
	   GOTO ERR_HANDLER
	end
	
	select @sql = 'insert ' + @delim_table_name + '(' + @columnList + ')' 
				+ ' select ' + @columnList + ' from ' + @delim_delta_table
	exec sp_executesql @sql
	IF (@@ERROR <> 0) 
	begin
	   ROLLBACK
	   GOTO ERR_HANDLER
	end
	
	COMMIT
end
	
SUCCESS:
-- Reset Last Refresh in the Refresh table for this object
exec ('delete ' + @refresh_table + ' where TblName =''' + @table_name + '''')
select @sql = 'insert into ' + @refresh_table + '(TblName,LastRefreshTime) Values(''' + @table_name + ''',''' + Convert(nvarchar(24),@queryTime,126) +''')'
--print @sql
exec sp_executesql @sql

-- We don't need the deleted and delta tables so drop them
exec ('Drop table ' + @delim_deleted_table)
exec ('Drop table ' + @delim_delta_table)

print '--- Ending SF_BulkSOQL_Refresh. Operation successful.'
set @LogMessage = 'Ending - Operation Successful.' 
exec SF_Logger @SPName,N'Successful', @LogMessage
set NOCOUNT OFF
return 0

ERR_HANDLER:
-- We don't need the deleted and delta tables so drop them
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME=@deleted_table_ts)
begin
  exec ('Drop table ' + @delim_deleted_table)
end

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME=@delta_table)
begin
   exec ('Drop table ' + @delim_delta_table)
end
print('--- Ending SF_BulkSOQL_Refresh. Operation FAILED.')
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName,N'Failed', @LogMessage
RAISERROR ('--- Ending SF_BulkSOQL_Refresh. Operation FAILED.',16,1)
set NOCOUNT OFF
return 1
