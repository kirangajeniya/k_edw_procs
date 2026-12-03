-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_TableLoaderOld


Create PROCEDURE [dbo].[SF_TableLoaderOld]
	@operation nvarchar(200),
	@table_server sysname,
	@table_name sysname,
	@opt_param1	nvarchar(512) = ' ',
	@opt_param2 nvarchar(512) = ' '
AS
-- Parameters: @operation		- Operation to perform (Update, Insert, Delete)
--             @table_server           	- Salesforce Linked Server name (i.e. SALESFORCE)
--             @table_name             	- SQL Table containing ID's to delete

-- @ProgDir - Directory containing the DBAmpNet2.exe. Defaults to the DBAmp program directory
-- If needed, modify this for your installation
declare @ProgDir   	varchar(250) 
set @ProgDir = 'C:\"Program Files"\DBAmp\'

declare @Result 	int
declare @Command 	nvarchar(4000)
declare @time_now	char(8)
declare @errorLines varchar(max)
set @errorLines = 'SF_TableLoaderOld Error: '
set NOCOUNT ON

print '--- Starting SF_TableLoaderOld for ' + @table_name + ' ' +  dbo.SF_Version()
declare @LogMessage nvarchar(max)
declare @SPName nvarchar(50)
set @SPName = 'SF_TableLoaderOld:' + Convert(nvarchar(255), NEWID(), 20)
set @LogMessage = 'Parameters: ' + @operation + ' ' +@table_server + ' ' + @table_name + ' ' + ISNULL(@opt_param1, ' ') + ' ' + ISNULL(@opt_param2, ' ') + ' Version: ' +  dbo.SF_Version()
exec SF_Logger @SPName, N'Starting',@LogMessage

declare @server sysname
declare @database sysname
declare @phrase nvarchar(100)
declare @Start int
declare @UsingSOAP int = 0
declare @UsingSOAPHeaders int = 0
declare @UsingBulkAPI int = 0
declare @UsingBulkAPI2 int = 0
declare @End int
declare @delim_table_name sysname
set @delim_table_name = '[' + @table_name + ']'
declare @result_table sysname
declare @result_exist int
declare @delim_result_table sysname
set @result_table = @table_name + '_Result'
set @delim_result_table = '[' + @result_table + ']'
declare @operationNotLower nvarchar(200)
set @operationNotLower = @operation
set @operation = lower(@operation)
set @operation = Replace(@operation, ' ', '')

-- Determine whether the local table and the previous copy exist
declare @table_exist int
set @table_exist = 0

if @opt_param1 is null or @opt_param2 is null
Begin
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Error: Optional parameters cannot be NULL.'
		set @LogMessage = 'Error: Optional parameters cannot be NULL.'
		exec SF_Logger @SPName, N'Message', @LogMessage
  		GOTO ERR_HANDLER
End

IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@table_name)
        set @table_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

set @result_exist = 0;
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME=@result_table)
        set @result_exist = 1
IF (@@ERROR <> 0) GOTO ERR_HANDLER

If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%soap%')
	Begin
		set @UsingSOAP = 1
	End

If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%bulkapi2%')
	Begin
		set @UsingBulkAPI2 = 1
	End

If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%bulkapi%') and @UsingBulkAPI2 = 0
	Begin
		set @UsingBulkAPI = 1
	End
	
If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%convertlead%')
	Begin
		set @UsingSOAP = 1
	End
	
If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%bulkapi%') and @UsingSOAP = 1
	Begin
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Error: BulkAPI is the default. Cannot use BulkAPI and SOAP at the same time.'
		set @LogMessage = 'Error: BulkAPI is the default. Cannot use BulkAPI and SOAP at the same time.'
		exec SF_Logger @SPName, N'Message', @LogMessage
  		GOTO ERR_HANDLER
	End

If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%undelete%')
	Begin
		set @UsingSOAP = 1
		set @UsingBulkAPI = 0
		set @UsingBulkAPI2 = 0
	End


If exists(select Data
	from SF_Split(SUBSTRING(@operation, 1, 1000), ',', 1) 
	where Data like '%harddelete%')
	Begin
		set @UsingBulkAPI = 1
		set @UsingBulkAPI2 = 0
		set @UsingSOAP = 0
	End

If @operation like '%ignorefailures(%'
Begin
	set @Start = PATINDEX('%ignorefailures(%', @operation)
	set @End = CHARINDEX(')', @operation, @Start) + 1
	set @phrase = SUBSTRING(@operation, @Start, @End - @Start)
	set @operationNotLower = REPLACE(@operation, @phrase, '')
End

if CHARINDEX('upsert',@operation) <> 0 and @opt_param2 <> ' '
BEGIN
  	set @UsingSOAPHeaders = 1
END

if CHARINDEX('upsert',@operation) = 0 and @opt_param1 <> ' '
BEGIN
  	set @UsingSOAPHeaders = 1
END

if CHARINDEX('upsert',@operation) <> 0 and @opt_param1 = ' '
BEGIN
  	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: External Id Field Name was not provided.'
	set @LogMessage = 'Error: External Id Field Name was not provided.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @errorLines = @errorLines + @time_now + ': Error: External Id Field Name was not provided.'
  	GOTO ERR_HANDLER
END

if CHARINDEX('upsert',@operation) <> 0 and @opt_param1 like '%,%'
BEGIN
  	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: External Id Field Name was not provided before the soap headers parameter.'
	set @LogMessage = 'Error: External Id Field Name was not provided before the soap headers parameter.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @errorLines = @errorLines + @time_now + ': Error: External Id Field Name was not provided before the soap headers parameter.'
  	GOTO ERR_HANDLER
END

-- Retrieve current server name and database
select @server = @@servername, @database = DB_NAME()
SET @server = CAST(SERVERPROPERTY('ServerName') AS sysname) 

-- Execute a linked server query to wake up the provider
declare @noTimeZoneConversion bit
declare @sql nvarchar(4000)
declare @parmlist nvarchar(300)
select @sql = 'Select @TZOUT = NoTimeZoneConversion from ' 
select @sql = @sql + @table_server + '...sys_sfsession'
select @parmlist = '@TZOUT bit OUTPUT'
exec sp_executesql @sql,@parmlist, @TZOUT=@noTimeZoneConversion OUTPUT
IF (@@ERROR <> 0) GOTO ERR_HANDLER

declare @rowCount int = 0
set @sql = 'Select @rowCount = Count(*) from ' + @delim_table_name
exec sp_executesql @sql, N'@rowCount INT OUTPUT', @rowCount = @rowCount OUTPUT

if (@UsingSOAP = 1 or @rowCount < 5000 or @UsingSOAPHeaders = 1) and @UsingBulkAPI = 0 and @UsingBulkAPI2 = 0
Begin
-- Execute DBAmpNet2.exe to run SOAP from Salesforce
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Run the DBAmpNet2.exe program.' 
	set @LogMessage = 'Run the DBAmpNet2.exe program.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @Command = @ProgDir + 'DBAmpNet2.exe BulkOpsSoap'
	set @Command = @Command + ' "' + @operationNotLower + '" '
	set @Command = @Command + ' "' + @table_name + '" ' 
End
Else if @UsingBulkAPI2 = 1
Begin
	-- Execute DBAmpNet2.exe to run BulkAPI2 from Salesforce
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Run the DBAmpNet2.exe program.' 
	set @LogMessage = 'Run the DBAmpNet2.exe program.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @Command = @ProgDir + 'DBAmpNet2.exe BulkOpsBulk'
	set @Command = @Command + ' "' + @operationNotLower + '" '
	set @Command = @Command + ' "' + @table_name + '" ' 
End
Else
Begin
	-- Execute DBAmpNet2.exe to run BulkAPI from Salesforce
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Run the DBAmpNet2.exe program.' 
	set @LogMessage = 'Run the DBAmpNet2.exe program.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	set @Command = @ProgDir + 'DBAmpNet2.exe BulkOpsOldBulk'
	set @Command = @Command + ' "' + @operationNotLower + '" '
	set @Command = @Command + ' "' + @table_name + '" ' 
End

set @Command = @Command + ' "' + @server + '" '
set @Command = @Command + ' "' + @database + '" '
set @Command = @Command + ' "' + @table_server + '" '

if CHARINDEX('upsert',@operation) <> 0
begin
	set @Command = @Command + ' "' + @opt_param1 + '" '
	set @Command = @Command + ' "' + @opt_param2 + '" '
end
else
begin
   set @Command = @Command + ' "' + @opt_param1 + '" '
end

-- Create temp table to hold output
declare @errorlog TABLE (line varchar(255))
insert into @errorlog
	exec @Result = master..xp_cmdshell @Command

-- print output to msgs
declare @line varchar(255)
declare @printCount int
set @printCount = 0
DECLARE tables_cursor CURSOR FOR SELECT line FROM @errorlog
OPEN tables_cursor
FETCH NEXT FROM tables_cursor INTO @line
WHILE (@@FETCH_STATUS <> -1)
BEGIN
   if @line is not null
	begin
   	print @line 
   	exec SF_Logger @SPName,N'Message', @line
   	set @errorLines = @errorLines + @line
   	set @printCount = @printCount +1	
	end
   FETCH NEXT FROM tables_cursor INTO @line
END
deallocate tables_cursor

declare @Data nvarchar(100)
declare @Percent int
declare @PercentageOfRowsFailed decimal(18, 3)

set @Data = (Select Data
	from SF_Split(@phrase, ',', 1) 
	where Data like '%ignorefailures(%')

set @Percent = (Select SUBSTRING(@Data, CHARINDEX('(', @Data) + 1, CHARINDEX(')', @Data) - CHARINDEX('(', @Data) - 1))

If @Data like '%ignorefailures(%'
Begin
	set @Percent = @Percent
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Allowed Failure Percent = ' + Cast(@Percent as varchar) + '.'
	set @LogMessage = 'Allowed Failure Percent = ' + Cast(@Percent as varchar) + '.'
	exec SF_Logger @SPName, N'Message', @LogMessage
End
Else
	set @Percent = '0'
	
select @parmlist = '@PercentFailed decimal(18, 3) OUTPUT'
set @sql = '(Select @PercentFailed =
(Select Cast(Sum(Case When Error not like ' + '''' + '%Operation Successful%' + '''' + ' or Error is null Then 1 Else 0 End) As decimal(18, 3)) As ErrorTotal from ' + @delim_result_table + ')' +
'/
(select Cast(Count(*) as decimal(18, 3)) As Total from ' + @delim_result_table + '))'
exec sp_executesql @sql, @parmlist, @PercentFailed=@PercentageOfRowsFailed OUTPUT

if @PercentageOfRowsFailed is not null
Begin
	set @PercentageOfRowsFailed = @PercentageOfRowsFailed*100
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Percent Failed = ' + Cast(@PercentageOfRowsFailed as varchar) + '.'
	set @LogMessage = 'Percent Failed = ' + Cast(@PercentageOfRowsFailed as varchar) + '.'
	exec SF_Logger @SPName, N'Message', @LogMessage
End

-- If there is an error
if @Result = -1 or @printCount = 0
Begin
    -- If too many failures 
	If @PercentageOfRowsFailed > @Percent or @Percent = '0' or @PercentageOfRowsFailed is null
	Begin
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Error: DBAmpNet2.exe was unsuccessful.'
		set @LogMessage = 'Error: DBAmpNet2.exe was unsuccessful.'
		exec SF_Logger @SPName, N'Message', @LogMessage
		print @time_now + ': Error: Command string is ' + @Command
		set @LogMessage = 'Error: Command string is ' + @Command
		exec SF_Logger @SPName, N'Message', @LogMessage
		GOTO RESTORE_ERR_HANDLER
	End
End

print '--- Ending SF_TableLoaderOld. Operation successful.'
set @LogMessage = 'Ending - Operation Successful.' 
exec SF_Logger @SPName, N'Successful',@LogMessage
set NOCOUNT OFF
return 0

RESTORE_ERR_HANDLER:

print '--- Ending SF_TableLoaderOld. Operation FAILED.'
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName,N'Failed', @LogMessage
set NOCOUNT OFF
RAISERROR (@errorLines,16,1)
return 1

ERR_HANDLER:

print '--- Ending SF_TableLoaderOld. Operation FAILED.'
set @LogMessage = 'Ending - Operation Failed.' 
exec SF_Logger @SPName, N'Failed',@LogMessage
set NOCOUNT OFF
RAISERROR (@errorLines,16,1)
return 1
