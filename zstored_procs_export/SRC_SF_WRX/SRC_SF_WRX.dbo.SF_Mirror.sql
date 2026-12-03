-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_Mirror


Create PROCEDURE [dbo].[SF_Mirror]
	@table_server sysname,
	@table_name sysname,
	@options nvarchar(255) = ''
AS
-- Parameters: @table_server           - Salesforce Linked Server name (i.e. SALESFORCE)
--             @table_name             - Salesforce object to copy (i.e. Account)

-- @ProgDir - Directory containing the DBAmpAZ.exe. Defaults to the DBAmp program directory
-- If needed, modify this for your installation
declare @ProgDir   	varchar(250) 
set @ProgDir = 'C:\"Program Files"\CData\"CData DBAmp"\bin\'

declare @Result 	int
declare @Command 	nvarchar(4000)
declare @time_now	char(8)
set NOCOUNT ON

print '--- Starting SF_Mirror for ' + @table_name + ' ' +  dbo.SF_Version()
declare @LogMessage nvarchar(max)
declare @SPName nvarchar(50)
set @SPName = 'SF_Mirror:' + Convert(nvarchar(255), NEWID(), 20)
set @LogMessage = 'Parameters: ' + @table_server + ' ' + @table_name + ' ' + ISNULL(@options, ' ') + ' Version: ' +  dbo.SF_Version()
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': ' + @LogMessage
exec SF_Logger @SPName, N'Starting',@LogMessage

set @table_name = REPLACE(@table_name, ' ', '')

declare @server sysname
declare @database sysname
declare @UsingFiles int
set @UsingFiles = 1
declare @EndingMessageThere int
set @EndingMessageThere = 0

--Set recreateIndexes to 0 if you want Mirror to skip creating secondary indexes automatically
declare @recreateIndexes bit = 1
declare @indexString nvarchar(max) = ''

--Capture secondary indexes on table prior to DBAmpAZ running
if @recreateIndexes = 1
	EXEC SF_CaptureIndexes @table_name, @indexString OUTPUT

if @indexString != ''
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Secondary indexes detected on table.' 
	set @LogMessage = 'Secondary indexes detected on table.'
	exec SF_Logger @SPName, N'Message', @LogMessage
End

-- Retrieve current server name and database
select @server = @@servername, @database = DB_NAME()
SET @server = CAST(SERVERPROPERTY('ServerName') AS sysname) 

if @options is null
Begin
	set @options = ''
End

set @Command = @ProgDir + 'DBAmpAZ.exe MirrorCopy'
set @Command = @Command + ' "' + @table_name + '" '
set @Command = @Command + ' "' + @server + '" '
set @Command = @Command + ' "' + @database + '" '
set @Command = @Command + ' "' + @table_server + '" '
set @Command = @Command + ' "' + Replace(@options, ' ', '') + '" '

-- Create temp table to hold output
declare @errorlog table (line varchar(255))

begin try
	insert into @errorlog
	exec @Result = master..xp_cmdshell @Command
end try
begin catch
    print 'Error occurred running the Replicate program'	
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred running the MirrorCopy program'
	set @LogMessage = 'Error occurred running the MirrorCopy program'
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
	if CHARINDEX('Operation successful.',@line) > 0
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
	print @time_now + ': Error: MirrorCopy program was unsuccessful.'
	set @LogMessage = 'Error: MirrorCopy program was unsuccessful.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	print @time_now + ': Error: Command string is ' + @Command
	set @LogMessage = 'Error: Command string is ' + @Command
	exec SF_Logger @SPName, N'Message', @LogMessage
	
  	GOTO RESTORE_ERR_HANDLER
END

--If recreateIndexes is 1 and not a deltacopy, recreate secondary indexes on table
if @recreateIndexes = 1
Begin
	declare @indexString2 nvarchar(max) = ''
	EXEC SF_CaptureIndexes @table_name, @indexString2 OUTPUT

	if @indexString2 = '' and @indexString != ''
	Begin
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Recreating indexes on table.'
		set @LogMessage = 'Recreating indexes on table.'
		exec SF_Logger @SPName, N'Message', @LogMessage

		begin try
			exec sp_executesql @indexString
		end try
		begin catch
			Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
			print @time_now + ': Error occurred recreating indexes on table.'
			set @LogMessage = 'Error occurred recreating indexes on table.'
			exec SF_Logger @SPName, N'Message', @LogMessage
		end catch
	End
End

print '--- Ending SF_Mirror. Operation successful.'
set @LogMessage = 'Ending - Operation Successful.' 
exec SF_Logger @SPName,N'Successful', @LogMessage
set NOCOUNT OFF
return 0

RESTORE_ERR_HANDLER:
print('--- Ending SF_Mirror. Operation FAILED.')
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName, N'Failed',@LogMessage
RAISERROR ('--- Ending SF_Mirror. Operation FAILED.',16,1)
set NOCOUNT OFF
return 1

ERR_HANDLER:
print('--- Ending SF_Mirror. Operation FAILED.')
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName,N'Failed', @LogMessage
RAISERROR ('--- Ending SF_Mirror. Operation FAILED.',16,1)
set NOCOUNT OFF
return 1
