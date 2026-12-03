-- Database: dbmonitor
-- Schema: security
-- Procedure: grant_oncall_access





CREATE proc [security].[grant_oncall_access] (
												@ps_process_name varchar(75)	-- supply a process name for logging
												,@ps_debug bit = 0
												,@ps_process_id INT = 0			-- defines an ID for logging
												,@ps_oncall_user varchar(100) = NULL -- to add a specific on call user
)
with recompile as

SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date create:
	8/2/11

	purpose:
	will grant access to the admin user who is on call
	
	special permissions/instructions:
	
	
	revisions:
	8/17/11	-- added logic to powershell getlocalusers.ps1 to check if the oncall user already has RDP access
			-- adjusted how the add / remove functionality for powershell rdp works
	12/14/12 -- added @ps_oncall_user 

*/


DECLARE @vn_database_name varchar(500)							-- holds the name of the database
DECLARE @vn_looper int = 1										-- increment variable for looping
DECLARE @vn_oncall_access_databases varchar(8000)				-- holds the names of databases which have valid support group access
DECLARE @vd_actual_access_end_date datetime						-- holds the ending state of each database
DECLARE @vd_actual_access_start_date datetime					-- holds the starting state of each database
DECLARE @vn_html_table_access  NVARCHAR(MAX)					-- holds reporting data for the email
DECLARE @vn_html_table_reminder  NVARCHAR(MAX)					-- holds reporting data for the email
DECLARE @vn_email_subject varchar(max)							-- email subject heading
declare @vn_email_recipients varchar(max)						-- email recipients
DECLARE @vn_log_event varchar(500)								-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)								-- todays date formatted 2011-06-01
DECLARE @vn_is_month_end bit = 0								-- indicates if we are currently in oncall. this will allow us to enable RDP access if true
DECLARE @vn_oncall_user varchar(500)							-- holds the admin account of the on call user
DECLARE @vn_admin_account varchar(500)							-- holds the admin account names
DECLARE @vn_powershell_cmd varchar(2000)						-- invokes a powershell script
DECLARE @vn_rdp_server_name varchar(50)							-- holds the name of the server to grant RDP access for the oncall user
DECLARE @vn_powershell_exe_path varchar(750)					-- holds the location of the sqlps.exe
DECLARE @vn_powershell_script_path varchar(750)					-- holds the location of the ps1 files
DECLARE @vn_rdp_user varchar(500)								-- holds the name of the rdp user. data comes from powershell


----------- TEMP TABLE CREATIONS -----------

-- used for logging		
DECLARE @tbl_logging AS [global].[type_process_log] 



	-- for error handling
	declare @errors_table table  (
		error int
	)
	
	
-- holds the databases which will be given access for oncall support
Create Table #tmp_dbs (
	row_id int identity
	,Name varchar(100)
)

-- holds the database name and all of its permissions for the oncall support role
create table #tmp_Report (
	database_name varchar(55)
	,role_name varchar(55)
	,permission_name varchar(55)
	,state_desc varchar(55)
	,Login_name varchar(55)
)

-- holds the names of the windows accounts who are local admins
create table #tmp_local_rdp_admins (
	windows_account varchar(500),
	server_name varchar(500)
)


-- holds the names of the windows accounts who are local admins
create table #tmp_admin_accounts (
	windows_account varchar(500)
)

-- holds the names of the windows accounts who are orphaned users
create table #tmp_orphan_accounts (
	windows_account varchar(500)
	,database_name varchar(500)
	,sql_cmd varchar(1000)
)




----------- SET VARIABLES -----------


-- create an ID for the process if 0 is not passed in
SET @ps_process_id = (select COALESCE(MAX(process_id),0)+1 from DBMonitor.Global.process_log)


-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- get the operator configuration
		select @vn_email_recipients= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Email Alert Group' 
									AND mc.configuration_value2 = 'Oncall Access'  


		-- get the actual email addresses based on the operator name
		SET @vn_email_recipients = (SELECT email_address FROM msdb.dbo.sysoperators WHERE name = @vn_email_recipients)


-- get the actual windows account who is on call
IF @ps_oncall_user is NULL
BEGIN
	SET @vn_oncall_user =  (    SELECT  contact_windows_account
									FROM    etl.support.on_call_schedule s
											INNER JOIN etl.support.contact c ON s.contact_key = c.contact_key
									WHERE   s.period_start_datetime <= GETDATE()
											AND s.period_end_datetime > GETDATE()
											)
END
ELSE
BEGIN

	SET @vn_oncall_user = @ps_oncall_user

END



-- get the operator configuration
		select @vn_rdp_server_name= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Oncall Access RDP Server Name'
						
									

-- get the location of the sqlps exe
		select @vn_powershell_exe_path= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Powershell SQLPS.exe path'


	
-- get the location of the powershell ps1 files
		select @vn_powershell_script_path= CAST(configuration_value AS VARCHAR(1000))	from [global].environments E inner join [global].monitor_configurations MC on e.environment_id = mc.environment_id
									inner join [global].lookup_monitor_configurations LCS on lcs.configuration_id = mc.configuration_id
								where lcs.configuration_description = 'Powershell scripts path'

						
					
						
						
							

----------- VARIABLE VALIDATION -----------


	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_email_recipients Invalid ' 
			GOTO ProcessFailed
		END

	IF @vn_oncall_user IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_oncall_user Invalid ' 
			GOTO ProcessFailed
		END


	IF @vn_rdp_server_name IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_rdp_server_name Invalid ' 
			GOTO ProcessFailed
		END
		
		
	IF @vn_powershell_exe_path IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_powershell_exe_path Invalid ' 
			GOTO ProcessFailed
		END
				

	IF @vn_powershell_script_path IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_powershell_script_path Invalid ' 
			GOTO ProcessFailed
		END
				


																				-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
																						Select 'LOCAL VAR: @vn_email_recipients ' 	,@vn_email_recipients	,NULL,NULL UNION
																						Select 'LOCAL VAR: @vd_todays_date ' 	,@vd_todays_date	,NULL,NULL UNION
																						Select 'LOCAL VAR: @vn_powershell_script_path ' 	,@vn_powershell_script_path,NULL,NULL  UNION
																						Select 'LOCAL VAR: @vn_powershell_exe_path ' 	,@vn_powershell_exe_path,NULL,NULL  UNION
																						Select 'LOCAL VAR: @vn_rdp_server_name ' 	,@vn_rdp_server_name,NULL,NULL  UNION
																						Select 'LOCAL VAR: @vn_oncall_user ' 	,@vn_oncall_user,NULL,NULL
																
																						
																	


						
						
-- Get databases which will be granted permission on for oncall support
While Exists (select * from security.oncall_access where row_id = @vn_looper)
	Begin
	
	
		-- create a comma sep list of the db's for oncall access
	  SELECT @vn_oncall_access_databases = COALESCE(@vn_oncall_access_databases+ ',' , '') + ''''+ database_name + ''''
       FROM (	SELECT DISTINCT database_name from security.oncall_access  where row_id = @vn_looper ) as TABLEX


			-- if this variable is blank, there is a problem in the security.oncall_access  table
			IF @vn_oncall_access_databases IS NULL	
				BEGIN
					INSERT @errors_table SELECT 1
					select ' @vn_oncall_access_databases Invalid, check security.oncall_access table ' 
					
																	-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
																				Select 'No databases found, Process Stopped ' 	,' @vn_oncall_access_databases Invalid, check security.oncall_access table '	,ERROR_MESSAGE(),NULL 
	
					GOTO ProcessFailed
				END


		set @vn_looper = @vn_looper + 1
	End







		-- loop over each db which needs to have permissions applied
			EXEC(' Insert #tmp_dbs (Name)
						select ''[''+Name+'']'' 
						from sys.databases
						where  name in ('+@vn_oncall_access_databases+')
			 ')
			 





				-- remove all admin- accounts from the server level. there should be no individual logins other than oncall support
				IF @ps_oncall_user is null
				BEGIN -- if @ps_oncall_user is not passed, remove all admin accounts
				
					Insert #tmp_admin_accounts (windows_account)
						SELECT Name 
						FROM sys.server_principals 
						where name like '%awacgbl\admin-%'

				END
				ELSE
				BEGIN -- if @ps_oncall_user is passed, only add / remove that account
				
						Insert #tmp_admin_accounts (windows_account)
							SELECT Name 
							FROM sys.server_principals 
							where name = @ps_oncall_user			
				
				END

							-- loop over each admin windows account at the server level and drop it
							While Exists (select * from #tmp_admin_accounts where windows_account like '%Admin-%')
									BEGIN
									
											Select @vn_admin_account = (select top 1 windows_account from #tmp_admin_accounts)
									
										BEGIN TRY
												exec('
													IF  EXISTS (SELECT * FROM sys.server_principals WHERE name = N'''+@vn_admin_account+''')
															BEGIN
																DROP LOGIN ['+@vn_admin_account+'];
															END
													')
										END TRY
											BEGIN CATCH
														INSERT @errors_table SELECT 1
														SET @vn_log_event = 'unable to drop orphaned login:' + @vn_admin_account +' ' + ERROR_MESSAGE()
														
																	-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
																		Select 'Cant remove orphan login, Process Stopped ','DROP LOGIN ['+@vn_admin_account+'];'	,ERROR_MESSAGE(),NULL 



														GOTO ProcessFailed
											
											END CATCH
												
												
												
												DELETE FROM #tmp_admin_accounts where windows_account = @vn_admin_account
									
									END
									
					

                
							
								-- create oncall user login at the server level
								exec('
								IF EXISTS (SELECT * FROM sys.server_principals WHERE name = N'''+@vn_oncall_user+''')
									BEGIN
										DROP LOGIN ['+@vn_oncall_user+'];
										
									END
								')



						BEGIN TRY
								exec('
									CREATE LOGIN ['+@vn_oncall_user+'] FROM WINDOWS WITH DEFAULT_DATABASE=[master]
									')
						END TRY
							BEGIN CATCH
							
											INSERT @errors_table SELECT 1
											SET @vn_log_event = 'unable to create  @vn_oncall_user:' + @vn_oncall_user +' ' + ERROR_MESSAGE()
														
																	-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
																		Select 'unable to create  @vn_oncall_user: ','CREATE LOGIN ['+@vn_oncall_user+'] FROM WINDOWS WITH DEFAULT_DATABASE=[master]'	,ERROR_MESSAGE(),NULL 


							
							END CATCH
 



	

						--reset looper
						set @vn_looper = 1
						
						-- loop over each db to remove orphaned users and then grant permissions for the oncall user
						-- the orphan user is a result of the previous oncall user
						while exists (select * from #tmp_dbs where row_id = @vn_looper)

						begin
						
								-- get the database to work with
								select @vn_database_name=name
										from #tmp_dbs 
										where row_id = @vn_looper


												
										-- get orphaned users from within each db
										exec ('use '+@vn_database_name+'; 
														
														Insert #tmp_orphan_accounts (windows_account,database_name,sql_cmd)
															SELECT name
																	,'''+@vn_database_name+'''
																	,''DROP USER [''+name+'']''
																		FROM sys.database_principals -- getting login accounts at the database level
																		where  Type = ''u'' 
																		and name like ''%admin-%'' and sid not in (select sid from sys.server_principals)
	
											')


											--begin -- grant oncall access
										
										BEGIN TRY
												exec ('use '+@vn_database_name+'; 
									
																DECLARE @vn_drop_user_cmd varchar(500)
									
																-- loop over each orphaned user within the database and remove it
																IF EXISTS (select * from #tmp_orphan_accounts )
																	BEGIN
																	
																		Select top 1 @vn_drop_user_cmd=sql_cmd from #tmp_orphan_accounts where database_name = '''+@vn_database_name+'''
																	
																		EXEC(@vn_drop_user_cmd)
																
																		DELETE from #tmp_orphan_accounts where database_name = '''+@vn_database_name+'''
																				and windows_account = (select top 1 windows_account from #tmp_orphan_accounts)
																	
																	END
									
								
									
															-- drop the oncall login if exists and recreate it
															IF  EXISTS (SELECT * FROM sys.database_principals WHERE name =  N'''+@vn_oncall_user+''')
																	BEGIN 
																	
																				IF  EXISTS (SELECT * FROM sys.schemas WHERE name = N'''+@vn_oncall_user+''')
																					BEGIN
																						DROP SCHEMA ['+@vn_oncall_user+'];
																					END
																				
																					DROP USER ['+@vn_oncall_user+'];
			
																						
																	END
				

																-- create the user
																	CREATE USER ['+@vn_oncall_user+'] FOR LOGIN ['+@vn_oncall_user+'];


																-- if the DBExecutor role doesnt exist, create it and assign permissions
																IF NOT EXISTS (SELECT * FROM dbo.sysusers WHERE name = ''DBExecutor'' AND issqlrole = 1) 
																		BEGIN
																			create role DBExecutor authorization dbo;
																		END
																		
																		
																			Grant ALTER to DBExecutor; -- this gives too many permissions, but is needed for Truncate, better method is to remove Truncate t-sql or to use "Execute as"
																			GRANT INSERT to DBExecutor;
																			GRANT DELETE to DBExecutor;
																			GRANT UPDATE to DBExecutor;
																			GRANT SELECT to DBExecutor;
																			GRANT VIEW DEFINITION to DBExecutor;
																			GRANT EXECUTE to DBExecutor;
																			DENY CREATE SCHEMA TO DBEXECUTOR;

																				
																					EXEC sp_addrolemember ''DBExecutor'','''+@vn_oncall_user+''';
																			

																		
													 ')
													 
												
											END TRY
												BEGIN CATCH
												
														INSERT @errors_table SELECT 1
														SET @vn_log_event = 'Error granting oncall permissions, process continues:' + @vn_oncall_user +' ' + ERROR_MESSAGE()
														
																	-- LOG
																	Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
																		Select 'Creating Permissions: ','Err msg:'	,ERROR_MESSAGE(),@vn_database_name 

		
												
												END CATCH
									
												 	-- LOG
														Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
															Select 'Creating Permissions ','Creating permissions dynamic sql',NULL,@vn_database_name 





								-- build report
								Insert #tmp_Report (
													database_name
													,role_name
													,permission_name
													,state_desc
													,Login_name
													)
									EXEC('use '+@vn_database_name+'; 
											SELECT     
												'''+@vn_database_name+''' AS database_name
												,DBP.name AS Role_name
												,DP.permission_name
												,DP.state_desc
												,Members.name AS Login_name
											FROM         sys.database_principals AS Members INNER JOIN
																  sys.database_permissions AS DP INNER JOIN
																  sys.database_principals AS DBP ON DP.grantee_principal_id = DBP.principal_id INNER JOIN
																  sys.database_role_members AS RM ON DP.grantee_principal_id = RM.role_principal_id ON Members.principal_id = RM.member_principal_id
											WHERE     (DBP.name = ''DBExecutor'')
										')



							set @vn_looper = @vn_looper + 1
						end
						

						


										-- add the local admin accounts to the reporting table, so we can check for existence
										SET @vn_powershell_cmd = '"'+@vn_powershell_exe_path + '" '+@vn_powershell_script_path+'\getlocalusers.ps1 -computer ' + @vn_rdp_server_name + ' -group ''Remote Desktop Users'' -username ' + replace(@vn_oncall_user,'awacgbl\','')

												Insert #tmp_local_rdp_admins (windows_account)
												EXEC master..xp_cmdshell @vn_powershell_cmd
											
		
										
												 	-- LOG
														Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
															Select 'SQLPS- Get Local Admins ',@vn_powershell_cmd ,NULL,NULL 



												-- add the domain name to each admin account
												-- this will allow us to compare to the ETL contact table
												UPDATE #tmp_local_rdp_admins set windows_account = 'AWACGBL\'+windows_account
												where windows_account like '%admin-%'


									
												-- remove all names which are not in the support table
												-- this should leave us with only the admin accounts that are eligible to be added or removed from RDP access
												
												IF @ps_oncall_user is NULL
												BEGIN
													DELETE FROM #tmp_local_rdp_admins
													where NOT EXISTS 
																(select 1 from etl.support.contact 
																	where contact_windows_account = #tmp_local_rdp_admins.windows_account
																	)
													and windows_account <> 'user exists' -- we want to know if the oncall user is already added to the server
													END
												ELSE
												BEGIN
													DELETE FROM #tmp_local_rdp_admins
													where windows_account <> @vn_oncall_user -- keep the oncall user
													and windows_account <> 'user exists' -- we want to know if the oncall user is already added to the server
												
												END
												-- clean up NULLS
												DELETE from #tmp_local_rdp_admins where windows_account is null

				
											-- For each admin account, remove them first and then add the oncall user only
											While Exists (select * from #tmp_local_rdp_admins where windows_account <> 'user exists' )
												BEGIN
												
								
												
														SET @vn_rdp_user = (select top 1 windows_account from #tmp_local_rdp_admins where windows_account like '%Admin-%')
												
															-- remove all admin users who are not oncall (and exist in the ETL contact table)
															IF @vn_rdp_user <> @vn_oncall_user
																BEGIN
																	SET @vn_powershell_cmd = '"'+@vn_powershell_exe_path + '" '+@vn_powershell_script_path+'\addremoveremoteuser.ps1 -user '+replace(@vn_rdp_user,'awacgbl\','')+ ' -computer ' + @vn_rdp_server_name+' -process remove -group ''Remote Desktop Users'' '
																	EXEC master..xp_cmdshell @vn_powershell_cmd
																	--print @vn_powershell_cmd
														-- Log														 
														Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
															Select 'SQLPS-Remove All Local Admins ',@vn_powershell_cmd ,NULL,NULL 

														
																END
															
															
															DELETE FROM #tmp_local_rdp_admins where windows_account = @vn_rdp_user
												
												END
												
												
					

												-- if powershell recognized that the oncall user already has RDP access, we dont want to add it again
															IF NOT EXISTS (select 1 from #tmp_local_rdp_admins where windows_account = 'user exists')
																BEGIN
																	SET @vn_powershell_cmd = '"'+@vn_powershell_exe_path + '" '+@vn_powershell_script_path+'\addremoveremoteuser.ps1 -user '+replace(@vn_oncall_user,'awacgbl\','')+ ' -computer ' + @vn_rdp_server_name+' -process add -group ''Remote Desktop Users'' '
																	EXEC master..xp_cmdshell @vn_powershell_cmd		

														-- Log														 
														Insert @tbl_logging (process_step,sqlcmd,error_description,database_name)
															Select 'SQLPS-Local Admin Did Not Exist on Server',@vn_powershell_cmd ,NULL,NULL 														
																
																END											






												TRUNCATE TABLE #tmp_local_rdp_admins
		
													-- add the local admin accounts to the reporting table, so we can check for existence
													SET @vn_powershell_cmd = '"'+@vn_powershell_exe_path + '" '+@vn_powershell_script_path+'\getlocalusers.ps1 -computer ' + @vn_rdp_server_name + ' -group ''Remote Desktop Users'' -username ' + replace(@vn_oncall_user,'awacgbl\','')
											--print @vn_powershell_cmd
														Insert #tmp_local_rdp_admins (windows_account)
														EXEC master..xp_cmdshell @vn_powershell_cmd
												
												
												-- this helps for reporting
												UPDATE #tmp_local_rdp_admins set server_name = @vn_rdp_server_name where server_name is null
												
												


		  
			  
			  -- create formatted table to show current access
			  SET @vn_html_table_access =			  
			 N'<H1>On Call Support Access Report</H1>' +
				N'<table border="1">' +
				N'<tr><th>Database Name</th> <th>Role Name</th> <th>Permission Name</th> <th>State Desc</th> <th>Login Name</th>' +
				CAST ( ( SELECT td = [database_name],       '',
								td = [role_name], '',
								td = [permission_name],       '',
								td = [state_desc],       '',
								td = [Login_name],       ''
						  FROM #tmp_Report
						  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>	
			  
			  <H1>Local Admin accounts for RDP</H1>' +
				N'<table border="1">' +
				N'<tr><th>Windows Account Name</th> <th>Server</th> ' +
				CAST ( ( SELECT td = [windows_account],       '',
								td = [server_name],       ''
						  FROM #tmp_local_rdp_admins
						  where [windows_account] = replace(@vn_oncall_user,'awacgbl\','')
						  
						  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>
			  
			  		 
			  ' 



						-- send report each time proc is called
		 				set @vn_log_event = @@servername + ' On Call Access Report '

						EXEC msdb.dbo.sp_send_dbmail 
												@recipients=@vn_email_recipients
												,@subject =@vn_log_event
												,@body =  @vn_html_table_access
												,@body_format = 'HTML' ;


	-- clean up
	drop table #tmp_dbs
	drop table #tmp_Report
	
	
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
								,@body = @vn_html_table_access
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




