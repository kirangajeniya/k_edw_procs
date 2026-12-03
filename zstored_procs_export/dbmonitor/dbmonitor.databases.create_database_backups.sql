-- Database: dbmonitor
-- Schema: databases
-- Procedure: create_database_backups


 
CREATE proc [databases].[create_database_backups] ( 
													@ps_process_name varchar(75)	-- supply a process name for logging
													,@ps_backup_type varchar(20)	-- is either FULL , LOG OR DIFFERENTIAL
													, @ps_database_name varchar(100) = null -- you can backup just one database or the preconfigured db names
													, @ps_debug bit = 0
													, @ps_process_id INT = NULL			-- defines an ID for logging
													)
as

SET NOCOUNT ON;

/*

	author:
	ryan m

	create date:
	6/10/11

	purpose:
	creates backup files for configured databases

	special permissions/instructions:
	this proc is designed to backup all databases but the tempDB
	this proc must reside on the server which will create the backup


	revisions:
	6/15/11 - added WITH CHECKSUM for databases compatibility level is 90+
	6/27/11 - added ability to run in debug mode only
	6/27/11 - added error trapping for restore verify
	8/5/11	- added @ps_database_name variable to allow for a single backup
	8/8/11 - upgraded logic for handling differentials
	8/15/11 - added logic for TYPE = 'I' to include differentials when removing old backups
	8/17/11 -- added logic to remove the master db from differential backups
	9/2/11	-- modified logic to allow a databases to restore to a specific location rather than 1 configured location
	9/2/11	-- added "TYPE" based logging
	9/7/11	-- added logic to handle multiple backup paths based on backup type
	11/10/11 -- added ability to backup logs
	11/30/11 -- changed logic how the backup files are deleted
	1/30/12 -- revised - changed logic how the backup files are deleted. delete cmd are based on backup history table, and too many qualified
	2/7/12	-- moved the "deleted backup file" logging outside of the loop, still logging too many records
*/

----------- VARIABLE DECLARATIONS -----------
DECLARE @vn_backup_threshold int							-- determines the number of days before removing backups
DECLARE @vn_table_count int									-- row count validation
DECLARE @vn_database_backup_location_cmd varchar(500)		-- gives the command to get the path from which we will remove files
DECLARE @vn_name_of_database_to_delete varchar(500)			-- holds the path for which to delete a physical file
DECLARE @vn_delete_backup_file_cmd varchar(500)				-- gives the command to delete the physical file
DECLARE @vn_create_backup_cmd varchar(8000)					-- gives the command to create the backup
DECLARE @vn_backup_folder_location varchar(500)				-- holds the path of the backup location
DECLARE @vn_physical_backup_filename varchar(500)			-- the actual file name of the backup		
DECLARE @vn_number_of_databases_to_backup INT				-- how many databases are we backing up
DECLARE @vn_looper int = 1									-- to loop over a record set
DECLARE @vn_backup_type_cmd varchar(300)					-- give the command to perform a Full or Diff backup
DECLARE @vn_database_name VARCHAR(75)						-- the name of the database to backup
DECLARE @vn_html_table  NVARCHAR(MAX)	
DECLARE @vn_email_subject varchar(max)						-- email subject heading
declare @vn_email_recipients varchar(max)					-- email recipients
DECLARE @vn_log_event varchar(500)							-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)							-- todays date formatted 2011-06-01
DECLARE @vn_compatibility_level INT							-- holds the database compatibility level
DECLARE @vn_restore_verify_cmd VARCHAR(8000)				-- gives the command to perform a restore verify on the backup file
DECLARE @vn_backup_path varchar(250)						-- holds the name of the physical backup location, used for loop
DECLARE @vn_configuration_for_path varchar(250)				-- holds the path for the differential backups
DECLARE @vn_backup_type varchar(25) 						-- determines if its a regular or log backup
DECLARE @vn_backup_type_extension varchar(5)				-- determines the extension of the backup file


----------- TEMP TABLE CREATIONS -----------

-- used for logging		
DECLARE @tbl_logging AS [global].[type_process_log] 



	-- for error handling
	declare @errors_table table  (
		error int
	)



	-- holds the names of the databases to backup
	declare @user_database_table table  (
	id int identity(1,1)
	,[Name] varchar(175) 
	,backup_file_path varchar(350)
	)

	-- holds the names of the files to delete
	CREATE TABLE #tmp_current_backup_files (
		row_id int identity
		,backup_file_bare_name varchar(300)
		,file_date varchar(55)
	)

	-- holds the names of the bak files to remove from the physical path
	create table #tmp_backup_files_to_delete (
	row_id int identity
	,days_old int
	,database_name varchar(500)
	,backup_start_date datetime
	,physical_path varchar(500)
	)


-- table holds the all of file backup paths
create table #tmp_file_backup_paths(
	row_id int identity(1,1)
	,backup_file_path varchar(250)
)



----------- SET VARIABLES -----------


-- create an ID for the process if 0 is not passed in
SET @ps_process_id = (select COALESCE(MAX(process_id),0)+1 from Global.process_log)



-- depending on the backup type, we need to direct the backup files to specific directories
-- for differential backups, we do not want them going to Chicago because of snap mirror timing issues


IF @ps_backup_type = 'Differential'
	BEGIN

		SET @vn_configuration_for_path = 'Database Backup Differential Path'
		SET @vn_backup_type_extension = '.BAK'
		SET @vn_backup_type = 'DATABASE'
	END
	
ELSE IF @ps_backup_type = 'Log'
	BEGIN

		SET @vn_configuration_for_path = 'Database Log Backup Path'
		SET @vn_backup_type_extension = '.TRN'
		SET @vn_backup_type = 'LOG'

	END
ELSE
	BEGIN

		SET @vn_configuration_for_path = 'Database Backup Path'
		SET @vn_backup_type_extension = '.BAK'
		SET @vn_backup_type = 'DATABASE'
	
	END


-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- get the operator configuration
		select @vn_email_recipients= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Email Alert Group' 
									AND mc.configuration_value2 = 'Database Backup' 


		-- get the actual email addresses based on the operator name
		SET @vn_email_recipients = (SELECT email_address FROM msdb.dbo.sysoperators WHERE name = @vn_email_recipients)




-- create part of the backup command based on @ps_backup_type
SET @vn_backup_type_cmd = ' WITH NOFORMAT, INIT,  COMPRESSION '

-- use Differential backup if passed in
	IF @ps_backup_type = 'DIFFERENTIAL'
		BEGIN 
			SET @vn_backup_type_cmd = ' WITH DIFFERENTIAL, NOFORMAT, NOINIT, SKIP, COMPRESSION '
		END


			-- get the threshold which determines how long to keep older files
			select @vn_backup_threshold=CAST(configuration_value as varchar(55))
								from dbmonitor.global.environments E inner join dbmonitor.global.monitor_configurations MC on e.environment_id = mc.environment_id
									inner join dbmonitor.global.lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
										where lcs.configuration_description = 'Remove Backup Files Threshold (Days)' and server_name = @@SERVERNAME





		-- place all db's into a tmp table to loop through 
			insert @user_database_table ([name],backup_file_path) -- backing up all db's except TempDB (default behavior)
			select MC.database_name,CAST(configuration_value as varchar(55)) 
						FROM dbmonitor.Global.environments E inner join dbmonitor.global.monitor_configurations MC on e.environment_id = mc.environment_id
							inner join dbmonitor.global.lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = @vn_configuration_for_path and server_name = @@SERVERNAME


		-- CLEANUP
		DELETE FROM @user_database_table where [Name] IS NULL

		-- if user passes in a database name, we only need to keep this name in the table
		IF @ps_database_name is NOT NULL 
			BEGIN
				DELETE FROM @user_database_table where [name] <> @ps_database_name
			END






				-- master database and differentials aren't allowed
				IF @ps_backup_type = 'DIFFERENTIAL'
					BEGIN
						DELETE from @user_database_table where [name] = 'master'
					END



				-- how many databases are we backing up
				set @vn_number_of_databases_to_backup = (select count(*) from @user_database_table)



																		-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,database_name)
																						Select 'LOCAL VAR: @vn_number_of_databases_to_backup ' 	,CAST(@vn_number_of_databases_to_backup	as varchar(75)),NULL UNION
																						Select 'LOCAL VAR: @ps_backup_type ' 	,@ps_backup_type	,NULL UNION
																						Select 'LOCAL VAR: @ps_database_name ' 	,@ps_database_name	,NULL UNION
																						Select 'LOCAL VAR: @vn_backup_type_cmd ' 	,@vn_backup_type_cmd	,NULL UNION
																						Select 'LOCAL VAR: @vn_email_recipients ' 	,@vn_email_recipients	,NULL UNION
																						Select 'LOCAL VAR: @vd_todays_date ' 	,@vd_todays_date	,NULL UNION
																						Select 'LOCAL VAR: @vn_backup_threshold ' 	,CAST(@vn_backup_threshold	as varchar(75)),NULL 





----------- VARIABLE VALIDATION -----------


	IF @ps_backup_type not in ('FULL','DIFFERENTIAL','LOG')
		BEGIN
			INSERT @errors_table SELECT 1
			select @vn_log_event =  ' @ps_backup_type Invalid ' 
			GOTO ProcessFailed
		END


	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			select @vn_log_event ' @vn_email_recipients Invalid ' 
			GOTO ProcessFailed
		END



	IF EXISTS (select * from @user_database_table where backup_file_path IS NULL) 
		BEGIN
			INSERT @errors_table SELECT 1
			select @vn_log_event = ' missing backup_file_path from @user_database_table, check configuration table ' 
			GOTO ProcessFailed
		END

	IF @vn_backup_threshold IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			select @vn_log_event ' @vn_backup_threshold Invalid ' 
			GOTO ProcessFailed
		END



--------------------------------------------


		-- dump the backup file paths into a looping table
			Insert #tmp_file_backup_paths (backup_file_path)
				select distinct backup_file_path 
				from @user_database_table



				-- For each backup path, get the files in the directory
				While Exists (select * from #tmp_file_backup_paths)
					BEGIN

						SET @vn_backup_folder_location = (select top 1 backup_file_path from #tmp_file_backup_paths)

						SET @vn_database_backup_location_cmd = 'DIR ' + @vn_backup_folder_location


									-- add the names of the files to delete
									Insert #tmp_current_backup_files (backup_file_bare_name)
										EXEC XP_CMDSHELL @vn_database_backup_location_cmd


						DELETE TOP (1)  FROM #tmp_file_backup_paths

							-- reset variable
							SET @vn_backup_folder_location = NULL


					END		




				-- identify older backup files which need to be removed from the server
				;WITH LASTBackups as (
								SELECT 
								database_name
								,name
								,backup_start_date
								,physical_device_name
								,RANK()   OVER (PARTITION BY database_name    ORDER BY backup_start_date desc) Num
										FROM msdb.dbo.backupset s 	inner join msdb.dbo.backupmediafamily m
											ON s.media_set_id = m.media_set_id -- match of the backup set ids
												and TYPE IN ('I','D','L') -- looking for full, log and differentials only
												and expiration_date is null -- looking for FULL backs only
												and database_name IN (select name from @user_database_table) -- only want dbs that are part of the backup process
									)
										Insert #tmp_backup_files_to_delete (
																		days_old
																		,database_name
																		,backup_start_date
																		,physical_path
																			)
																	SELECT distinct 
																			datediff(d,backup_start_date,getdate()) as DaysAgo
																			,database_name
																			,backup_start_date
																			,physical_device_name
																			FROM LastBackups Lb cross apply @user_database_table databasetable
																				where 
																					--20 >=NUM   -- gets the last 20 known backups for each database. these are eligible for deletion
																					datediff(d,backup_start_date,getdate()) BETWEEN @vn_backup_threshold and @vn_backup_threshold+5-- delete where days is greater than threshold
																					--and  PATINDEX(backup_file_bare_name,physical_device_name) is null -- match the name of the file in the source directory to the backup set name
																					and PATINDEX(databasetable.backup_file_path+'%',physical_device_name) > 0 -- match the location of the backup path to the source in the backup set
																						order by 
																							backup_start_date desc 
																							,database_name




																		-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,database_name)
																						Select 'identified backup history to #tmp_backup_files_to_delete ' 	,NULL	,NULL


	-- loop over every backup file we need to delete from the server
	while @vn_looper <= (select COUNT(*) from #tmp_backup_files_to_delete where days_old >= @vn_backup_threshold)
		BEGIN

				SET @vn_name_of_database_to_delete = (select physical_path from #tmp_backup_files_to_delete where row_id = @vn_looper)

				SET @vn_delete_backup_file_cmd = 'DEL ' + @vn_name_of_database_to_delete

					IF @ps_debug = 0 and @ps_backup_type in ('FULL','LOG')
						BEGIN
								EXEC xp_cmdShell @vn_delete_backup_file_cmd, no_output
						END


			SET @vn_looper = @vn_looper + 1
		END


																-- LOG
																	Insert @tbl_logging (process_step,sqlcmd)
																						Select 'removed backupfile older than: ' 	,CAST(@vn_backup_threshold as varchar(10))


		-- loop over each database and perform a back up
			while exists (select * from @user_database_table) 
				begin

					-- GET DATABASE NAME & FILE PATH TO BACKUP
					select TOP 1 @vn_database_name=[name], @vn_backup_folder_location=backup_file_path from @user_database_table



					-- CHANGE THE NAME OF THE actual file name
					set @vn_physical_backup_filename = @vn_database_name+convert(varchar(255),GETDATE(),120)
					set @vn_physical_backup_filename = replace(@vn_physical_backup_filename,' ','')
					set @vn_physical_backup_filename = replace(@vn_physical_backup_filename,':','')
					set @vn_physical_backup_filename = @vn_physical_backup_filename+'_'+@ps_backup_type


						-- get the compatibility_level for CheckSum backup technology
						SELECT @vn_compatibility_level = [compatibility_level] FROM sys.databases WHERE name = @vn_database_name



								-- if the compatibility is at least SQL 2005 add the Checksum page detection to the backup
								IF @vn_compatibility_level >= 90 AND @vn_backup_type_cmd NOT LIKE '%Checksum%'
									BEGIN
										SET @vn_backup_type_cmd = @vn_backup_type_cmd + ' ,CHECKSUM'
									END

										SET @vn_create_backup_cmd = 'BACKUP '+@vn_backup_type+' [' + @vn_database_name + '] TO DISK = N''' + @vn_backup_folder_location + '\'+@vn_physical_backup_filename+@vn_backup_type_extension+' '' '+@vn_backup_type_cmd+' '


												BEGIN TRY				
																-- PERFORM BACKUP or Debug code
																	IF @ps_debug = 0
																		BEGIN
																			EXEC(@vn_create_backup_cmd)

																		END

												END TRY

														BEGIN CATCH
															insert @errors_table SELECT 1
															set @vn_log_event= ' NIGHTLY BACK FAILED on [' + @vn_database_name + ']:' + @vn_create_backup_cmd + '  - '+ error_message()

														END CATCH


												-- VERIFY BACKUP with Checksum for SQL2005 or later
												IF @vn_compatibility_level >= 90 
													BEGIN
															BEGIN TRY

																SET @vn_restore_verify_cmd = 'RESTORE VERIFYONLY FROM DISK= '''+@vn_backup_folder_location + '\'+@vn_physical_backup_filename+@vn_backup_type_extension+''' WITH CHECKSUM;'

																				IF @ps_debug = 0
																					BEGIN
																						EXEC(@vn_restore_verify_cmd)

																					END


															END TRY
																BEGIN CATCH

																	insert @errors_table SELECT 1
																	set @vn_log_event= ' Restore Verify failed on [' + @vn_database_name + '] :' + @vn_restore_verify_cmd + '  - '+ error_message()

																		continue

																END CATCH


													END


																	-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,database_name)
																						Select 'backing up database: ' 	,@vn_database_name	,@vn_database_name UNION
																						Select 'location of backup file: ' 	,@vn_physical_backup_filename	,@vn_database_name UNION
																						Select 'performed restore verify with checksum: ' 	,@vn_restore_verify_cmd	,@vn_database_name UNION
																						Select 'performed backup: ' 	,@vn_create_backup_cmd	,@vn_database_name UNION
																						Select 'database compatibility level: ' 	,cast(@vn_compatibility_level as varchar(75))	,@vn_database_name 



							-- remove record from looping table and go to the next record
							DELETE TOP (1) FROM @user_database_table where [name] = @vn_database_name
				end 




																		-- Log Everything from the tbl_Logging table
																EXEC [Global].[insert_process_log] 
																								@ps_data_in = @tbl_logging
																								,@ps_process_id = @ps_process_id
																								,@ps_process_name = @ps_process_name
																								,@ps_debug = @ps_debug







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



							-- LOG
							Insert @tbl_logging (process_step,error_description)
											Select 'Error in process '
													,@vn_log_event



																		-- Log Everything from the tbl_Logging table
																EXEC [Global].[insert_process_log] 
																								@ps_data_in = @tbl_logging
																								,@ps_process_id = @ps_process_id
																								,@ps_process_name = @ps_process_name
																								,@ps_debug = @ps_debug



	ENd





