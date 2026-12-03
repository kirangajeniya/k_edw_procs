-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_BulkSOQLOld


Create PROCEDURE [dbo].[SF_BulkSOQLOld]
	@table_server sysname,
	@table_name sysname,
	@options	nvarchar(255) = NULL,
	@soql_statement	nvarchar(max) = NULL
AS
-- Parameters: @table_server           - Salesforce Linked Server name (i.e. SALESFORCE)
--             @table_name             - Salesforce object to copy (i.e. Account)

-- @ProgDir - Directory containing the DBAmpNet2.exe. Defaults to the DBAmp program directory
-- If needed, modify this for your installation
declare @ProgDir   	varchar(250) 
set @ProgDir = 'C:\"Program Files"\DBAmp\'

declare @Result 	int
declare @Command 	nvarchar(4000)
declare @time_now	char(8)
set NOCOUNT ON

--Get rid of any spaces in table name parameter
set @table_name = REPLACE(@table_name, ' ', '')

print '--- Starting SF_BulkSOQLOld for ' + @table_name + ' ' +  dbo.SF_Version()
declare @LogMessage nvarchar(max)
declare @SPName nvarchar(50)
set @SPName = 'SF_BulkSOQLOld:' + Convert(nvarchar(255), NEWID(), 20)
set @LogMessage = 'Parameters: ' + @table_server + ' ' + @table_name + ' ' + ISNULL(@options, ' ') + ' Version: ' +  dbo.SF_Version()
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': ' + @LogMessage
exec SF_Logger @SPName, N'Starting',@LogMessage

declare @delim_table_name sysname
declare @prev_table sysname
declare @delim_prev_table sysname
declare @server sysname
declare @database sysname
declare @SOQLTable sysname
declare @UsingFiles int
set @UsingFiles = 0
declare @EndingMessageThere int
set @EndingMessageThere = 0
declare @UsingSOQLStatement int
set @UsingSOQLStatement = 0

-- Put delimeters around names so we can name tables User, etc...
set @delim_table_name = '[' + @table_name + ']'
set @prev_table = @table_name + '_Previous'
set @delim_prev_table = '[' + @prev_table + ']'
set @SOQLTable = @table_name + '_SOQL'

-- Determine whether the local table and the previous copy exist
declare @table_exist int
declare @prev_exist int
declare @soqltable_exist int
declare @SOQLStatement nvarchar(max)
declare @TempSOQLStatement nvarchar(max)
declare @sql nvarchar(max)
declare @ParmDefinition nvarchar(500)
set @soqltable_exist = 0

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

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@SOQLTable)
        set @soqltable_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

if @soql_statement is not null
Begin
	set @UsingSOQLStatement = 1
	
	-- If the SOQL table exists, drop it
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Drop ' + @SOQLTable + ' if it exists.'
	set @LogMessage = 'Drop ' + @SOQLTable + ' if it exists.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	if @soqltable_exist = 1
	Begin
		exec ('Drop table ' + @SOQLTable)
		IF (@@ERROR <> 0) GOTO ERR_HANDLER
	End

	-- Create SOQL table
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Creating table ' + @SOQLTable + '.'
	set @LogMessage = 'Creating table ' + @SOQLTable + '.'
    exec SF_Logger @SPName, N'Message', @LogMessage
	set @sql = 'CREATE TABLE ' + @SOQLTable + ' (SOQL nvarchar(max))'
	EXECUTE sp_executesql @sql
	set @soqltable_exist = 1
	
	-- Populate SOQL table
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Populating ' + @SOQLTable + ' with SOQL statement.'
	set @LogMessage = 'Populating ' + @SOQLTable + ' with SOQL statement.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @sql = 'Insert Into ' + @SOQLTable + '(SOQL) values (''' + REPLACE(@soql_statement, '''', '''''') + ''')'
	EXECUTE sp_executesql @sql;
End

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

if @SOQLStatement is null or @SOQLStatement = ''
Begin
   Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
   print @time_now + ': Error: The SOQL Statement provided does not exist. Populate the SOQL column with a valid SOQL Statement.'
   set @LogMessage = 'Error: The SOQL Statement provided does not exist. Populate the SOQL column with a valid SOQL Statement.'
   exec SF_Logger @SPName, N'Message', @LogMessage
   GOTO ERR_HANDLER
End

set @table_exist = 0
set @prev_exist = 0;
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@table_name)
        set @table_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@prev_table)
        set @prev_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

if @table_exist = 1
begin
	-- Make sure that the table doesn't have any keys defined
	IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
    		   WHERE CONSTRAINT_TYPE = 'FOREIGN KEY' AND TABLE_NAME=@table_name )
        begin
 	   Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	   print @time_now + ': Error: The table contains foreign keys and cannot be replicated.' 
	   set @LogMessage = 'Error: The table contains foreign keys and cannot be replicated.'
	   exec SF_Logger @SPName, N'Message', @LogMessage
	   GOTO ERR_HANDLER
	end
end

-- If the previous table exists, drop it
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Drop ' + @prev_table + ' if it exists.'
set @LogMessage = 'Drop ' + @prev_table + ' if it exists.'
exec SF_Logger @SPName, N'Message', @LogMessage
if (@prev_exist = 1)
        exec ('Drop table ' + @delim_prev_table)
IF (@@ERROR <> 0) GOTO ERR_HANDLER

-- Create an empty local table with the current structure of the Salesforce object
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Create ' + @prev_table + ' with new structure.'
set @LogMessage = 'Create ' + @prev_table + ' with new structure.'
exec SF_Logger @SPName, N'Message', @LogMessage

set @TempSOQLStatement = REPLACE(@SOQLStatement, '''', '''''')

-- Create previous table from _SOQL table
begin try
exec ('Select * into ' + @delim_prev_table + ' from openquery(' + @table_server + ', ' + '''' + @TempSOQLStatement + ' Limit 0' + '''' + ') where 1=0')
end try
begin catch
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: Could not create previous table.'
	set @LogMessage = 'Error: Could not create previous table.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	print @time_now +
		': Error: ' + ERROR_MESSAGE();
	set @LogMessage = 'Error: ' + ERROR_MESSAGE()
	exec SF_Logger @SPName, N'Message', @LogMessage
	GOTO ERR_HANDLER
end catch

-- Retrieve current server name and database
select @server = @@servername, @database = DB_NAME()
SET @server = CAST(SERVERPROPERTY('ServerName') AS sysname) 

-- Execute DBAmpNet2.exe to load table from Salesforce
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Run the DBAmpNet2.exe program.' 
set @LogMessage = 'Run the DBAmpNet2.exe program.'
exec SF_Logger @SPName, N'Message', @LogMessage

set @UsingFiles = 1
set @Command = @ProgDir + 'DBAmpNet2.exe Export'
if @options is null or @options = ''
begin
	set @options = 'bulksoql'
end
else
begin
	set @options = @options + ', bulksoql'
end

if (@options is not null)
begin
	set @Command = @Command + ' "' + 'Replicate:' + Replace(@options, ' ', '') + '" '
end
set @Command = @Command + ' "' + @prev_table + '" '
set @Command = @Command + ' "' + @server + '" '
set @Command = @Command + ' "' + @database + '" '
set @Command = @Command + ' "' + @table_server + '" '
set @Command = @Command + ' "' + @table_name + '" '

-- Create temp table to hold output
declare @errorlog table (line varchar(255))

begin try
insert into @errorlog
	exec @Result = master..xp_cmdshell @Command
end try
begin catch
   print 'Error occurred running the DBAmpNet2.exe program'	
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred running the DBAmpNet2.exe program'
	set @LogMessage = 'Error occurred running the DBAmpNet2.exe program'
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
    
  set @Result = -1
end catch

if @@ERROR <> 0
   set @Result = -1

-- print output to msgs
declare @line varchar(255)
declare @printCount int
Set @printCount = 0

DECLARE tables_cursor CURSOR FOR SELECT line FROM @errorlog
OPEN tables_cursor
FETCH NEXT FROM tables_cursor INTO @line
WHILE (@@FETCH_STATUS <> -1)
BEGIN
   if @line is not null 
	begin
	print @line
	if CHARINDEX('DBAmpNet2 Operation successful.',@line) > 0
	begin
		set @EndingMessageThere = 1
	end
	exec SF_Logger @SPName,N'Message', @line
	Set @printCount = @printCount + 1
	end
   FETCH NEXT FROM tables_cursor INTO @line
END
deallocate tables_cursor

if @Result = -1 or @printCount = 0 or @printCount = 1 or (@EndingMessageThere = 0 and @UsingFiles = 1)
BEGIN
  	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: DBAmpNet2.exe was unsuccessful.'
	set @LogMessage = 'Error: DBAmpNet2.exe was unsuccessful.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	print @time_now + ': Error: Command string is ' + @Command
	set @LogMessage = 'Error: Command string is ' + @Command
	exec SF_Logger @SPName, N'Message', @LogMessage
  	GOTO RESTORE_ERR_HANDLER
END

declare @primarykey_exists as int
set @primarykey_exists = 0

if @table_exist = 1
begin
	-- Check to see if the table had a primary key defined
	IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
    		   WHERE CONSTRAINT_TYPE = 'PRIMARY KEY' AND TABLE_NAME=@table_name )
    begin
		Set @primarykey_exists = 1
	end
end

-- Change for V2.14.2:  Always create primary key
Set @primarykey_exists = 1

if Lower(@table_name) = 'oauthtoken' set @primarykey_exists = 0
if Lower(@table_name) = 'apexpageinfo' set @primarykey_exists = 0
if Lower(@table_name) = 'recentlyviewed' set @primarykey_exists = 0
if Lower(@table_name) = 'datatype' set @primarykey_exists = 0
if Lower(@table_name) = 'loginevent' set @primarykey_exists = 0
if Lower(@table_name) = 'casearticle' set @primarykey_exists = 0
if Lower(@table_name) = 'publisher' set @primarykey_exists = 0
if Lower(@table_name) = 'auradefinitioninfo' set @primarykey_exists = 0
if Lower(@table_name) = 'auradefinitionbundleinfo' set @primarykey_exists = 0 
set @options = Lower(@options)

BEGIN TRY
    BEGIN TRANSACTION;
		-- If the local table exists, drop it
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Drop ' + @table_name + ' if it exists.'
		set @LogMessage = 'Drop ' + @table_name + ' if it exists.'
		exec SF_Logger @SPName, N'Message', @LogMessage
		if (@table_exist = 1)
			exec ('Drop table ' + @delim_table_name)

		-- Backup previous table into current
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Rename previous table from ' + @prev_table + ' to ' + @table_name
		set @LogMessage = 'Rename previous table from ' + @prev_table + ' to ' + @table_name
		exec SF_Logger @SPName, N'Message', @LogMessage
		exec sp_rename @prev_table, @table_name
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred dropping and renaming the table.'
	set @LogMessage = 'Error occurred dropping and renaming the table.'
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
     goto ERR_HANDLER
END CATCH

--Clean up any previous table
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE'
    AND TABLE_NAME=@prev_table)
begin
   exec ('Drop table ' + @prev_table)
end

--if @UsingSOQLStatement = 1
--Begin
--	IF EXISTS (SELECT 1
--    FROM INFORMATION_SCHEMA.TABLES
--    WHERE TABLE_TYPE='BASE TABLE'
--    AND TABLE_NAME=@SOQLTable)
--	begin
--		exec ('Drop table ' + @SOQLTable)
--	end
--End

print '--- Ending SF_BulkSOQLOld. Operation successful.'
set @LogMessage = 'Ending - Operation Successful.' 
exec SF_Logger @SPName,N'Successful', @LogMessage
set NOCOUNT OFF
return 0

RESTORE_ERR_HANDLER:
print('--- Ending SF_BulkSOQLOld. Operation FAILED.')
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName, N'Failed',@LogMessage
RAISERROR ('--- Ending SF_BulkSOQLOld. Operation FAILED.',16,1)
set NOCOUNT OFF
return 1

ERR_HANDLER:
print('--- Ending SF_BulkSOQLOld. Operation FAILED.')
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName,N'Failed', @LogMessage
RAISERROR ('--- Ending SF_BulkSOQLOld. Operation FAILED.',16,1)
set NOCOUNT OFF
return 1
