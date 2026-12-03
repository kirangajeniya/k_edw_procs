-- Database: dbmonitor
-- Schema: auditing
-- Procedure: get_audit_file_content

 
CREATE PROCEDURE [auditing].[get_audit_file_content] 
	AS


SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date created:
	11/2/11

	purpose:
	reads audit files into a table and moves the audit file to the archive folder
	
	special permissions/instructions:
	
	


*/


----------- VARIABLE DECLARATIONS -----------

DECLARE @vn_server_alias varchar(55)						-- holds the server alias name
DECLARE @vn_html_table  NVARCHAR(MAX)
DECLARE @vn_email_subject varchar(max)						-- email subject heading
declare @vn_email_recipients varchar(max)					-- email recipients
DECLARE @vn_log_event varchar(500)							-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)							-- todays date formatted 2011-06-01
DECLARE @vn_audit_file_name varchar(1000)					-- holds the physical audit file name
DECLARE @vn_move_to_archive_cmd varchar(4000)				-- is the command to move the audit file to the archive folder
DECLARE @vn_audit_file_path varchar(500)					-- holds the location of the audit file path
DECLARE @vn_audit_file_archive_path varchar(500)			-- holds the location of the audit file archive path
DECLARE @vn_read_archive_directory_cmd varchar(4000)		-- is the command to read the audit file directory
DECLARE @vn_audit_file_path_qualified varchar(500)			-- holds the location of the audit file path with double quotes


----------- TEMP TABLE CREATIONS -----------

	-- for error handling
	declare @errors_table table  (
		error int
	)
	
-- holds the audit file names from the DIR command
create table #tmp_auditFiles (
	row_id int identity
	,audit_file_name varchar(1000)
)

-- mimic the real audit file table
CREATE TABLE #tmp_audit_file_content (
	row_id int identity,
	[event_time] [datetime2](7) NOT NULL,
	[sequence_number] [int] NOT NULL,
	[action_id] [varchar](4) NULL,
	[succeeded] [bit] NOT NULL,
	[permission_bitmask] [bigint] NOT NULL,
	[is_column_permission] [bit] NOT NULL,
	[session_id] [smallint] NOT NULL,
	[server_principal_id] [int] NOT NULL,
	[database_principal_id] [int] NOT NULL,
	[target_server_principal_id] [int] NOT NULL,
	[target_database_principal_id] [int] NOT NULL,
	[object_id] [int] NOT NULL,
	[class_type] [varchar](2) NULL,
	[session_server_principal_name] [nvarchar](128) NULL,
	[server_principal_name] [nvarchar](128) NULL,
	[server_principal_sid] [varbinary](85) NULL,
	[database_principal_name] [nvarchar](128) NULL,
	[target_server_principal_name] [nvarchar](128) NULL,
	[target_server_principal_sid] [varbinary](85) NULL,
	[target_database_principal_name] [nvarchar](128) NULL,
	[server_instance_name] [nvarchar](128) NULL,
	[database_name] [nvarchar](128) NULL,
	[schema_name] [nvarchar](128) NULL,
	[object_name] [nvarchar](128) NULL,
	[statement] [varchar](4000) NULL,
	[additional_information] [varchar](4000) NULL,
	[file_name] [nvarchar](260) NOT NULL,
	[audit_file_offset] [bigint] NOT NULL
) 



----------- SET VARIABLES -----------

-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)



-- get the operator configuration
		select @vn_email_recipients= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Email Alert Group' 
									AND mc.configuration_value2 = 'Get Audit File Content'  


		-- get the actual email addresses based on the operator name
		SET @vn_email_recipients = (SELECT email_address FROM msdb.dbo.sysoperators WHERE name = @vn_email_recipients)
		

-- get the location of the audit file directory
		select @vn_audit_file_path = CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'SQL Server Level Audit Path'



	-- the path needs to be qualified with double quotes because we are going to use it in a DOS command
	SET @vn_audit_file_path_qualified = REPLACE(@vn_audit_file_path,'\','\"')  -- adding the beginning double quote
	SET @vn_audit_file_path_qualified = @vn_audit_file_path_qualified+'"' -- adding the ending double quote



-- get the location of the audit file archive directory
		select @vn_audit_file_archive_path = CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Audit File Archive Location'

-- this procedure must run on the server which means we need to extract the alias name from the table
set @vn_server_alias =  @@SERVERNAME


-- concatenate the read directory command
-- all audit files end with .SQLAUDIT, this is by default and should never change
SET @vn_read_archive_directory_cmd = 'dir '+@vn_audit_file_path_qualified+'\*.sqlaudit /b' 




----------- VARIABLE VALIDATION -----------

	IF @vn_read_archive_directory_cmd IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_read_archive_directory_cmd Invalid '
			GOTO ProcessFailed
		END
		
		
	IF @vn_audit_file_archive_path IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_audit_file_archive_path Invalid '
			GOTO ProcessFailed
		END
		
				
				
	IF @vn_audit_file_path IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_audit_file_path Invalid '
			GOTO ProcessFailed
		END
		



	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_email_recipients Invalid '
			GOTO ProcessFailed
		END
		

---------------------------------------------



-- add every audit file name to the tmp table
insert #tmp_auditFiles (audit_file_name)
EXEC xp_cmdshell @vn_read_archive_directory_cmd


-- clean up, remove the nulls
delete from #tmp_auditFiles where audit_file_name is null



-- for every file in the directory, read its content and dump it into a temp table
WHILE Exists (select * from #tmp_auditFiles)
BEGIN

	-- get the file for reading content
	SET @vn_audit_file_name = (select top 1 audit_file_name from #tmp_auditFiles order by row_id)

	-- create the MOVE command to move the audit file to the archive folder
	SET @vn_move_to_archive_cmd = 'MOVE ' + @vn_audit_file_path_qualified  + '\' + @vn_audit_file_name + ' ' + @vn_audit_file_archive_path +' '
		
	-- add the directory location to the file name (unqualfied for fn_get_audit_file)
	SET @vn_audit_file_name = @vn_audit_file_path + '\' + @vn_audit_file_name
	
	

		-- for each audit file, dump the contents into the temp table
		Insert #tmp_audit_file_content (event_time, sequence_number, action_id, succeeded, permission_bitmask, is_column_permission, session_id, server_principal_id, database_principal_id, target_server_principal_id, target_database_principal_id, object_id, class_type, session_server_principal_name, server_principal_name, server_principal_sid, database_principal_name, target_server_principal_name, target_server_principal_sid, target_database_principal_name, server_instance_name, database_name, schema_name, object_name, statement, additional_information, file_name, audit_file_offset)
		SELECT * FROM fn_get_audit_file(
										@vn_audit_file_name
										,@vn_audit_file_name
										,0)


			--once the file is read, physically move it to the archive folder
			exec xp_cmdshell @vn_move_to_archive_cmd, no_output


	---- remove the file from the tmp table so its not read again
	DELETE TOP (1) from #tmp_auditFiles 
	



END

-- remove data not needed for the reports
--DELETE FROM #tmp_audit_file_content where session_server_principal_name not like 'awacgbl\admin-%'  or session_server_principal_name not in ('sa')


-- dump cleaned temp data into the permenant table
insert servers.audit_files (event_time, sequence_number, action_id, succeeded, permission_bitmask, is_column_permission, session_id, server_principal_id, database_principal_id, target_server_principal_id, target_database_principal_id, object_id, class_type, session_server_principal_name, server_principal_name, server_principal_sid, database_principal_name, target_server_principal_name, target_server_principal_sid, target_database_principal_name, server_instance_name, database_name, schema_name, object_name, statement, additional_information, file_name, audit_file_offset)
select event_time, sequence_number, action_id, succeeded, permission_bitmask, is_column_permission, session_id, server_principal_id, database_principal_id, target_server_principal_id, target_database_principal_id, object_id, class_type, session_server_principal_name, server_principal_name, server_principal_sid, database_principal_name, target_server_principal_name, target_server_principal_sid, target_database_principal_name, server_instance_name, database_name, schema_name, object_name, statement, additional_information, file_name, audit_file_offset
from #tmp_audit_file_content
where not exists (select * from servers.audit_files saf where saf.audit_file_offset = #tmp_audit_file_content.audit_file_offset
			and saf.file_name = #tmp_audit_file_content.file_name)


-- clean up
drop table #tmp_auditFiles
drop table #tmp_audit_file_content



-- send mail on failure	
ProcessFailed:																																		
if Exists(select * from @errors_table)	
	begin	
				

																																		
		set @vn_log_event = @@servername + ': ' + OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID) + ': ' + @vn_log_event + ' - '+ @vd_todays_date


		EXEC msdb.dbo.sp_send_dbmail 
								@recipients=@vn_email_recipients
								,@subject =@vn_log_event
								,@body = @vn_html_table
								,@body_format = 'HTML' ;																																	
	ENd
		

