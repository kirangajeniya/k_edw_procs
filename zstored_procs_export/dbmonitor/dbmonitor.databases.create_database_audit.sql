-- Database: dbmonitor
-- Schema: databases
-- Procedure: create_database_audit



CREATE PROC [databases].[create_database_audit] (@ps_database_name VARCHAR(50) = NULL)

as

SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date created:
	6/10/11

	purpose:
	this proc will create a server level and database level audit
	
	special permissions/instructions:
	must configure the montior_configurations table
	

	revisions:
	6/24/11	- added ability to create auditing for one database by adding @ps_database_name
	12/13/12 - fixed auditing for dbs that already had it

*/


----------- VARIABLE DECLARATIONS -----------
DECLARE @vn_looper int = 1									-- for looping
DECLARE @vn_table_count int									-- row count validation
DECLARE @vn_server_audit_name varchar(25) 					-- holds the name of the server level audit
DECLARE @vn_audit_log_path varchar(500)						-- holds the path location of where the audit file is stored
DECLARE @vn_create_server_level_audit_cmd varchar(8000)		-- dynamic sql to create the server level audit
DECLARE @vn_create_database_level_audit_cmd varchar(8000)		-- dynamic sql to create the database level audit
DECLARE @vn_database_name_to_audit varchar(75)				-- the name of the database to apply the auditing to			
DECLARE @vn_email_subject varchar(max)						-- email subject heading
DECLARE @vn_email_recipients varchar(max)					-- email recipients
DECLARE @vn_log_event varchar(500)							-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)								-- todays date formatted 2011-06-06
DECLARE @vn_html_table  NVARCHAR(MAX)

----------- TEMP TABLE CREATIONS -----------


	-- for error handling
	declare @errors_table table  (
		error int
	)



	-- table will hold names of all databases to be audited
	create table #tmp_database_names (
	row_id int identity(1,1)
	,database_name varchar(100)
	)




----------- SET VARIABLES -----------

-- this proc only needs to go to DBA
SET @vn_email_recipients = (SELECT email_address from msdb.dbo.sysoperators where Name = 'DB Admin Alerts Group')

-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- modify database variable to include brackets
IF SUBSTRING(@ps_database_name,1,1) <> '['
BEGIN
	set @ps_database_name = '['+@ps_database_name+']'
END




-- Get the file path of where the log file will be stored
select @vn_audit_log_path=CAST(mc.configuration_value AS VARCHAR(75))
	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
		inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
	where lcs.configuration_description = 'SQL Server Level Audit Path' and server_name = @@SERVERNAME
	
	
-- Get the name of the server level audit file name
select @vn_server_audit_name=CAST(mc.configuration_value AS VARCHAR(75))
	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
		inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
	where lcs.configuration_description = 'SQL Server Level Audit File Name' and server_name = @@SERVERNAME
	
	


----------- VARIABLE VALIDATION -----------

	IF @vn_audit_log_path IS NULL
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_audit_log_path Invalid '
			GOTO ProcessFailed
		END
		
	IF @vn_email_recipients IS NULL
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_email_recipients Invalid '
			GOTO ProcessFailed
		END	

	IF @vn_server_audit_name IS NULL
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_server_audit_name Invalid '
			GOTO ProcessFailed
		END
		

		

		IF @ps_database_name IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @ps_database_name Invalid '
			GOTO ProcessFailed
		END
	
	

---------------------



-- check for the existence of a server level audit with the name of the @vn_audit_log_path
-- if it doesnt exist, create it
IF not exists(select * from sys.server_file_audits where name = @vn_server_audit_name)
	BEGIN
	
			SET @vn_create_server_level_audit_cmd = '
			
														USE [master];

														CREATE SERVER AUDIT ['+@vn_server_audit_name+']
														TO FILE 
														(	FILEPATH = N'''+@vn_audit_log_path+'''
															,MAXSIZE = 100 MB				-- only 100 MB per file
															,MAX_ROLLOVER_FILES = 1000		-- after 1000 files, reuse
															,RESERVE_DISK_SPACE = OFF		-- dont reserve any disk space
														)
														WITH
														(	QUEUE_DELAY = 1000			-- writes to the log every 1 second
															,ON_FAILURE = CONTINUE		-- continue to audit on failure

														);

													'
					
					

					BEGIN TRY
							-- create the server audit
							EXEC(@vn_create_server_level_audit_cmd)
							
							-- Turn the audit on
							EXEC('USE MASTER; ALTER SERVER AUDIT ['+@vn_server_audit_name+'] WITH (STATE = ON)')
					
					END TRY
						BEGIN CATCH
											
										INSERT @errors_table SELECT 1	
										SET @vn_log_event = 'there was a problem creating the server audit file ' + ERROR_MESSAGE()
										GOTO ProcessFailed
									
						END CATCH
	END




		

		-- which db's do we want to audit? every db which is audited must be in the monitor_configurations table
		Insert #tmp_database_names (database_name)
		select CAST(configuration_value as varchar(500))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Database Level Audit'  and server_name = @@SERVERNAME
								AND CAST(configuration_value as varchar(500)) = REPLACE(REPLACE(@ps_database_name,'[',''),']','')
								
								-- validate records where entered 
								IF @@ROWCOUNT = 0
									BEGIN
									
										INSERT @errors_table SELECT 1	
										SET @vn_log_event = 'no databases found to be audited, check the monitor_configurations table '
										GOTO ProcessFailed
									
									END




						-- validate we only have 1 database record
						IF (SELECT COUNT(*) FROM #tmp_database_names) <> 1
							BEGIN
										INSERT @errors_table SELECT 1	
										SET @vn_log_event = 'user wants to audit only one database, but many exist in the #tmp_database_names '
										GOTO ProcessFailed	
							
							end



								-- For each database name which has the Database Level Audit permission, create the database level audit
								-- information regarding the types of audits being tracked
								-- http://technet.microsoft.com/en-us/library/cc280663.aspx
								While @vn_looper <=(select COUNT(*) from #tmp_database_names )
									BEGIN
						
										Select @vn_database_name_to_audit=database_name from #tmp_database_names where row_id = @vn_looper
	
												SET @vn_create_database_level_audit_cmd = 'USE ['+@vn_database_name_to_audit+']; 
												ALTER DATABASE AUDIT SPECIFICATION ['+@vn_database_name_to_audit+'_TrackChanges] WITH (STATE = OFF);
												ALTER DATABASE AUDIT SPECIFICATION ['+@vn_database_name_to_audit+'_TrackChanges] FOR SERVER AUDIT ['+@vn_server_audit_name+'];
												ALTER DATABASE AUDIT SPECIFICATION ['+@vn_database_name_to_audit+'_TrackChanges] WITH (STATE = ON);				
												'
												
							
												/*						
												
												CREATE DATABASE AUDIT SPECIFICATION ['+@vn_database_name_to_audit+'_TrackChanges] -- audit name at db level
													FOR SERVER AUDIT ['+@vn_server_audit_name+']
														ADD (DATABASE_OBJECT_PERMISSION_CHANGE_GROUP),
														ADD (SCHEMA_OBJECT_PERMISSION_CHANGE_GROUP),
														ADD (DATABASE_CHANGE_GROUP),
														ADD (DATABASE_OBJECT_CHANGE_GROUP),
														ADD (SCHEMA_OBJECT_CHANGE_GROUP)			
														WITH (STATE = ON);							-- Turn the audit on
														*/
			
																		BEGIN TRY
																				-- create the database audit
																				EXEC(@vn_create_database_level_audit_cmd)
																				
																		END TRY
																			BEGIN CATCH
																						INSERT @errors_table SELECT 1		
																						SET @vn_log_event = 'there was a problem creating the database audit ' + ERROR_MESSAGE()
																						GOTO ProcessFailed
																			END CATCH
																
										
										SET @vn_looper = @vn_looper + 1
									
									
									END




-- clean up
drop table #tmp_database_names



-- sEND mail on failure	
ProcessFailed:																																		
if Exists(select * from @errors_table)	
	BEGIN	
																																		
		set @vn_log_event = @@servername + ': ' + OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID) + ': ' + @vn_log_event + ' - '+ @vd_todays_date


		EXEC msdb.dbo.sp_sEND_dbmail 
								@recipients=@vn_email_recipients
								,@subject =@vn_log_event
								,@body = @vn_html_table
								,@body_format = 'HTML' ;																																	
	END
		


