-- Database: dbmonitor
-- Schema: security
-- Procedure: grant_month_end_access

 


CREATE proc [security].[grant_month_end_access] (@ps_debug bit = 0)
as

SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date create:
	6/13/11

	purpose:
	will grant month end access to the support group
	
	special permissions/instructions:
	
	
	revisions:
	6/15/11	- added error handling to @vn_month_end_add_access_databases
	8/1/11 - added powershell script to add or remove Group-Awac-Sup-EDW from the ETL server
	8/1/11 - added resource gov configuration for AD resources
	10/13/11	- added logic around dropping the Sup-EDW schema
	2/1/12		-- added logic to email the support group
	6/20/12	added debug ability & removed EXISTS clause around dropping the Sup-EDW schema
	8/13/12 - added permissions for MASTER db
	1/14/13		added filter to emailed report to show only dbs that fall within accepted time frame
*/


DECLARE @vn_database_name varchar(500)							-- holds the name of the database
DECLARE @vn_looper int = 1										-- increment variable for looping
DECLARE @vn_month_end_add_access_databases varchar(8000)		-- holds the names of databases which have valid support group access
DECLARE @vd_actual_access_end_date datetime						-- holds the ending state of each database
DECLARE @vd_actual_access_start_date datetime					-- holds the starting state of each database
DECLARE @vn_html_table_access  NVARCHAR(MAX)					-- holds reporting data for the email
DECLARE @vn_html_table_reminder  NVARCHAR(MAX)					-- holds reporting data for the email
DECLARE @vn_email_subject varchar(max)							-- email subject heading
DECLARE @vn_email_recipients varchar(max)						-- email recipients
DECLARE @vn_log_event varchar(500)								-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)								-- todays date formatted 2011-06-01
DECLARE @vn_is_month_end bit = 0								-- indicates if we are currently in month end. this will allow us to enable RDP access if true
DECLARE @vn_etl_server_alias varchar(15) = 'ETL-UAT'			-- holds the name of the ETL server
DECLARE @vn_etl_server varchar(15) = 'awnjtetl01'				-- holds the name of the ETL server
DECLARE @vn_powershell_cmd varchar(max)							-- holds the command to run powershell scripts
DECLARE @vn_email_recipients_for_month_end varchar(max)			-- holds the email addresses for those who are part of the month end group
DECLARE @vn_drop_user_cmd varchar(max)							-- cmd for dropping logins
DECLARE @vn_assign_permissions_cmd varchar(max)					-- cmd for assigning permissions
DECLARE @vn_master_db_permissions_cmd varchar(max)				-- cmd for master db permissions
DECLARE @vn_msdb_db_permissions_cmd varchar(max)				-- cmd for msdb db permissions
DECLARE @vn_ad_support_group varchar(50)						-- holds the windows support group





----------- TEMP TABLE CREATIONS -----------

-- used for transactional error handling
CREATE TABLE #tmpErrors (
						Error int
						)


	-- for error handling
	declare @errors_table table  (
		error int
	)
	
	
-- holds the databases which will be given access for month end support
Create Table #tmp_dbs (
	row_id int identity
	,Name varchar(100)
	,actual_end_date datetime
	,actual_start_date datetime
	,ad_support_group varchar(50)
)

-- holds the database name and all of its permissions for the month end support role
create table #tmp_Report (
	database_name varchar(55)
	,role_name varchar(55)
	,permission_name varchar(55)
	,state_desc varchar(55)
	,Login_name varchar(55)
)

-- holds the names of the windows accounts who are local admins
create table #tmp_local_admins (
	windows_account varchar(500)
)


----------- SET VARIABLES -----------


-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- this proc only needs to go to DBA
SET @vn_email_recipients = (SELECT email_address from msdb.dbo.sysoperators where Name = 'DB Admin Alerts Group')

		-- create a comma sep list of the db's for month end access
	  SELECT @vn_email_recipients_for_month_end = COALESCE(@vn_email_recipients_for_month_end+ ';' , '') + email 
       FROM (	SELECT DISTINCT cast(configuration_value as varchar(75)) as email from dbmonitor.global.monitor_configurations mc join dbmonitor.global.lookup_monitor_configurations  lc 
					on mc.configuration_id=lc.configuration_id  where lc.configuration_description = 'Month End Support User Email' ) as TABLEX






----------- VARIABLE VALIDATION -----------


	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			select @vn_log_event= ' @vn_email_recipients Invalid ' 
			GOTO ProcessFailed
		END




-- Get databases which will be granted permission on for month end support
While Exists (select * from dbmonitor.security.month_end_access where row_id = @vn_looper)
	Begin
	
	
		-- create a comma sep list of the db's for month end access
	  SELECT @vn_month_end_add_access_databases = COALESCE(@vn_month_end_add_access_databases+ ',' , '') + ''''+ database_name + ''''
       FROM (	SELECT DISTINCT database_name from dbmonitor.security.month_end_access  where row_id = @vn_looper ) as TABLEX


			-- if this variable is blank, there is a problem in the dbmonitor.security.month_end_access  table
			IF @vn_month_end_add_access_databases IS NULL	
				BEGIN
					INSERT @errors_table SELECT 1
					select @vn_log_event= ' @vn_month_end_add_access_databases Invalid, check dbmonitor.security.month_end_access table ' 
					GOTO ProcessFailed
				END


		set @vn_looper = @vn_looper + 1
	End



			-- loop over each db which needs to have permissions applied
			Insert #tmp_dbs (Name,actual_start_date,actual_end_date,ad_support_group)
			select '['+a.database_Name+']',a.access_start_date,b.access_end_date,ad_support_group
				FROM dbmonitor.security.month_end_access A join dbmonitor.security.month_end_access_db_control b
				on a.database_name = b.database_name

				

BEGIN TRAN

						--reset looper
						set @vn_looper = 1
						
						while exists (select * from #tmp_dbs where row_id = @vn_looper)

						begin
								select @vn_database_name=name
									   ,@vd_actual_access_end_date=actual_end_date 
									   ,@vd_actual_access_start_date=actual_start_date
									   ,@vn_ad_support_group = ad_support_group
											from #tmp_dbs 
											 where row_id = @vn_looper


															
									IF GETDATE() not between @vd_actual_access_start_date  and @vd_actual_access_end_date
											BEGIN -- deny month end access
											

																			-- master db only
																			IF @vn_database_name = '[master]'
																				BEGIN
																							SET @vn_master_db_permissions_cmd =	'	
																							
																												USE MASTER;

																													IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N'''+@vn_ad_support_group+''')
																													DROP USER ['+@vn_ad_support_group+']

																											'
																											
																								-- deny master db priveleges		
																								IF @ps_debug = 1
																									BEGIN
																									select 1
																										print @vn_master_db_permissions_cmd
																									END
																								ELSE
																									BEGIN
																										EXEC(@vn_master_db_permissions_cmd)
																									END
																						
																
																
																				END -- end master db deny
																	
																		-- msdb db only
																			IF @vn_database_name = '[msdb]'
																				BEGIN
																							SET @vn_msdb_db_permissions_cmd =	'	
																							
																												USE msdb;


																													EXEC sp_droprolemember N''SQLAgentOperatorRole'', N'''+@vn_ad_support_group+'''
																													EXEC sp_droprolemember N''SQLAgentReaderRole'', N'''+@vn_ad_support_group+'''
																													EXEC sp_droprolemember N''SQLAgentUserRole'', N'''+@vn_ad_support_group+'''

																											'
																											
																								-- deny msdb db priveleges		
																								IF @ps_debug = 1
																									BEGIN
																									select 1
																										print @vn_master_db_permissions_cmd
																									END
																								ELSE
																									BEGIN
																										EXEC(@vn_master_db_permissions_cmd)
																									END
																						
																
																
																				END -- end msdb db deny
																				
																				
														
																			ELSE
																				BEGIN
																				
																						-- deny peermissions for user databases
																						SET @vn_drop_user_cmd = '
																						
																							use '+@vn_database_name+'; 
															
																								IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N'''+@vn_ad_support_group+''')
																								begin 
																							
																										EXEC sp_droprolemember N''ViewDefinition'', N'''+@vn_ad_support_group+'''
																										EXEC sp_droprolemember N''DBExecutor'', N'''+@vn_ad_support_group+'''
																								end
										
																							'
																				
																								IF @ps_debug = 1
																									BEGIN
																										print @vn_drop_user_cmd
																									END
																								ELSE
																									BEGIN
																										EXEC(@vn_drop_user_cmd)
																									END
																
																
																				END
														
														
											
											END -- end deny month end access
									ELSE
							

		
											BEGIN -- grant month end access
										
												-- setting this flag to 1 will tell powershell to add the Support group to the ETL server
												SET @vn_is_month_end = 1


																		-- msdb db only
																			IF @vn_database_name = '[msdb]'
																				BEGIN
																							SET @vn_msdb_db_permissions_cmd =	'	
																							
																												USE msdb;


																													EXEC sp_addrolemember N''SQLAgentOperatorRole'', N'''+@vn_ad_support_group+'''
																													EXEC sp_addrolemember N''SQLAgentReaderRole'', N'''+@vn_ad_support_group+'''
																													EXEC sp_addrolemember N''SQLAgentUserRole'', N'''+@vn_ad_support_group+'''

																											'
																											
																								-- deny msdb db priveleges		
																								IF @ps_debug = 1
																									BEGIN
																									select 1
																										print @vn_master_db_permissions_cmd
																									END
																								ELSE
																									BEGIN
																										EXEC(@vn_master_db_permissions_cmd)
																									END
																						
																
																
																				END -- end msdb db deny
																				
																				
																				
												-- apply permissions for USER databases
												 IF @vn_database_name = '[master]'
													BEGIN
												
															-- Provide permmissions to MASTER
															SET @vn_master_db_permissions_cmd =	'	USE MASTER;
															
															
																									IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = N'''+@vn_ad_support_group+''')
																									BEGIN
																										CREATE USER ['+@vn_ad_support_group+'] FOR LOGIN ['+@vn_ad_support_group+']
																									END
																									
																				
																									GRANT VIEW SERVER STATE TO ['+@vn_ad_support_group+'];
																								

																									DECLARE @masterdbobjectstodeny varchar(max)
																										  SELECT @masterdbobjectstodeny = COALESCE(@masterdbobjectstodeny+ '';'' , '''') + ''DENY SELECT ON OBJECT::''+ tablename + '' TO [AWACGBL\Group-AWAC-Sup-EDW] ''
																										   FROM (	select SCHEMA_NAME(schema_id)+''.''+name as tablename from sys.all_objects where type in (''v'')
																														and SCHEMA_NAME(schema_id)+''.''+name not in (''sys.sysprocesses'',''sys.configurations'',''sys.databases'',''sys.database_mirroring'')
																										   ) as TABLEX
																										
																										
																									EXEC(@masterdbobjectstodeny);
																									GRANT SELECT ON OBJECT::SYS.SYSPROCESSES TO ['+@vn_ad_support_group+'];
																									GRANT SELECT ON OBJECT::SYS.configurations TO ['+@vn_ad_support_group+'];
																									GRANT SELECT ON OBJECT::SYS.databases TO ['+@vn_ad_support_group+'];
																									GRANT SELECT ON OBJECT::SYS.database_mirroring TO ['+@vn_ad_support_group+'];
																								'
																					
																					IF @ps_debug = 1
																						begin
																							print @vn_master_db_permissions_cmd
																						end
																					ELSE
																						begin
																							EXEC(@vn_master_db_permissions_cmd)
																						end

													END -- end provide permissions to MASTER
												
												ELSE -- assign permissions to USER dbs

													BEGIN
												
														SET @vn_assign_permissions_cmd = 'use '+@vn_database_name+'; 
											
																		IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = N'''+@vn_ad_support_group+''')
																				BEGIN
																					CREATE USER ['+@vn_ad_support_group+'] FOR LOGIN ['+@vn_ad_support_group+']
																				END
																				
																				
																
																	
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
																					
																					EXEC sp_addrolemember ''DBExecutor'','''+@vn_ad_support_group+''';

																				
															 '
														END -- end user db permissions
																				 
													 					IF @ps_debug = 1
																				BEGIN
																					print @vn_assign_permissions_cmd
																				END
																			ELSE
																				BEGIN
																					 EXEC(@vn_assign_permissions_cmd)
																				END
															
												 END -- end grant month end access
												 
												 


	
								-- build report, ignore reporting Master db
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
											SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\getlocalusers.ps1 -computer '+@vn_etl_server+' -group ''''Remote Desktop Users'''' '' '

											IF @ps_debug = 1
												begin
													print @vn_powershell_cmd
												end
											else
												begin
													Insert #tmp_local_admins (windows_account)
													EXEC(@vn_powershell_cmd)
							
												end



											-- add or remove RDP access to the ETL server
											IF Not Exists (select * from #tmp_local_admins where windows_account like '%Awac-Sup%') AND  @vn_is_month_end = 1
												begin
								
													SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\addremoveremoteuser.ps1 -user Group-Awac-Sup-Edw -computer '+@vn_etl_server+' -process add -group ''''Remote Desktop Users'''' '' '

														IF @ps_debug = 1
															begin
																print @vn_powershell_cmd
															end
														else
															begin
																EXEC(@vn_powershell_cmd)
															end
														

-- temporary add for SUN
													SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\addremoveremoteuser.ps1 -user Group-Awac-Sup-Sun -computer '+@vn_etl_server+' -process add -group ''''Remote Desktop Users'''' '' '

														IF @ps_debug = 1
															begin
																print @vn_powershell_cmd
															end
														else
															begin
																EXEC(@vn_powershell_cmd)
															end
														
																											
													
											
														IF @@ERROR<>0 AND @@TRANCOUNT>0 ROLLBACK TRANSACTION
														IF @@TRANCOUNT=0 BEGIN INSERT INTO #tmpErrors (Error) SELECT 1 BEGIN TRANSACTION END
												end
											ELSE IF Exists (select * from #tmp_local_admins where windows_account like '%Awac-Sup%') AND  @vn_is_month_end = 0
												begin
													
													SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\addremoveremoteuser.ps1 -user Group-Awac-Sup-EDW -computer '+@vn_etl_server+' -process remove -group ''''Remote Desktop Users'''' '' '


	
															IF @ps_debug = 1
															begin
																print @vn_powershell_cmd
															end
														else
															begin
																EXEC(@vn_powershell_cmd)
															end
														
														
														-- temporary add for sun
														SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\addremoveremoteuser.ps1 -user Group-Awac-Sup-Sun -computer '+@vn_etl_server+' -process remove -group ''''Remote Desktop Users'''' '' '


															IF @ps_debug = 1
															begin
																print @vn_powershell_cmd
															end
														else
															begin
																EXEC(@vn_powershell_cmd)
															end												
													
														IF @@ERROR<>0 AND @@TRANCOUNT>0 ROLLBACK TRANSACTION
														IF @@TRANCOUNT=0 BEGIN INSERT INTO #tmpErrors (Error) SELECT 1 BEGIN TRANSACTION END

												
												end									



IF EXISTS (SELECT * FROM #tmpErrors) ROLLBACK TRANSACTION

	IF @@TRANCOUNT>0 
	BEGIN
		COMMIT TRANSACTION
	END
	ELSE 
		BEGIN
				PRINT 'The database update failed'
		
					INSERT @errors_table SELECT 1
					select @vn_log_event=' Month End Support was not modified today ' 
					GOTO ProcessFailed
			
		END
		
		

											TRUNCATE TABLE #tmp_local_admins
	
											-- add the local admin accounts to the reporting table
											SET @vn_powershell_cmd = 'master..xp_cmdshell ''sqlps.exe c:\powershell\getlocalusers.ps1 -computer '+@vn_etl_server+' -group ''''Remote Desktop Users''''   '' '
							
											IF @ps_debug = 0
												begin
													Insert #tmp_local_admins (windows_account)
													EXEC(@vn_powershell_cmd)
												end
											else
												begin
													print @vn_powershell_cmd
												end


												-- if its month end, give the AD resource group more power
											IF @ps_debug = 0
											BEGIN
												IF @vn_is_month_end = 1
													BEGIN
															ALTER RESOURCE POOL [RestrictAD_Pool] WITH(max_cpu_percent=50, max_memory_percent=50)
															ALTER RESOURCE GOVERNOR RECONFIGURE;
															


													END
												ELSE	-- if its not month end, give the resource group less power
													BEGIN
															ALTER RESOURCE POOL [RestrictAD_Pool] WITH(max_cpu_percent=33, max_memory_percent=10)
															ALTER RESOURCE GOVERNOR RECONFIGURE;


													END
											END		






				
				

				-- create formatted table for the reminder email
				SET @vn_html_table_reminder =
				N'<H1>Month End Support Access Report</H1>' +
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
			  
			  
			  <H1>Local Admin accounts on '+@vn_etl_server_alias+'</H1>' +
				N'<table border="1">' +
				N'<tr><th>Windows Account Name</th> ' +
				CAST ( ( SELECT td = [windows_account],       ''
						  FROM #tmp_local_admins
						  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>
			  
			  
			  ' 
			  
			  
			  -- create formatted table to show current access
			  SET @vn_html_table_access =			  
			  N'<H1>Month End Support Has Been Granted</H1>' +
				N'<table border="1">' +
				N'<tr><td colspan=2>* database access is granted to specific AD groups</td>'+
				N'<tr><th>Database Name</th>  <th>Date End</th>' +
				CAST ( ( SELECT td = [database_name],       '',
								td = [access_end_date],       ''
						  FROM dbmonitor.security.month_end_access
						  where access_end_date >= GETDATE()
						  FOR XML PATH('tr'), TYPE 
				) AS NVARCHAR(MAX) ) +
			  N'</table>	
			  

			  
			  		 
			  ' 

			  	  



		 -- REMINDER EMAIL will trigger within 5 days of month end
		 -- giving 5 days notice, and emails for 5 straight days before month end begins
		 IF  DATEDIFF(D,getdate(),DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,GETDATE())+1,0))) Between 1 and 5 -- if todays date is between 1 and 5 days away from month end start 
			begin
			
		 				set @vn_log_event = @@servername + ' Month End Support Reminder '

						EXEC msdb.dbo.sp_send_dbmail 
												@recipients=@vn_email_recipients
												,@subject =@vn_log_event
												,@body =  @vn_html_table_reminder
												,@body_format = 'HTML' ;		
												
		 
			
			end
			

				-- if the month end support has been granted, send an email to the group
				IF (select COUNT(*) from dbmonitor.security.month_end_access HAVING MAX(access_end_date) >= GETDATE() ) > 0
					BEGIN
						-- send report each time proc is called
		 				set @vn_log_event = @@servername + ' Month End Access Report '
						
		
						EXEC msdb.dbo.sp_send_dbmail 
												@recipients=@vn_email_recipients_for_month_end
												,@subject =@vn_log_event
												,@body =  @vn_html_table_access
												,@body_format = 'HTML' ;		
												
					END
		  


	-- clean up
		DROP TABLE #tmpErrors
		DROP TABLE #tmp_dbs
		DROP TABLE #tmp_Report
		DROP TABLE #tmp_local_admins




		
			
	
	
	
	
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
																																
	ENd


