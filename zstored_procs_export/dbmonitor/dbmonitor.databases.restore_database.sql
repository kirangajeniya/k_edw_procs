-- Database: dbmonitor
-- Schema: databases
-- Procedure: restore_database





CREATE proc [databases].[restore_database] (
											@ps_is_redgate bit = 0					-- is this a redgate file?
											, @ps_database_to_restore varchar(55)	-- what is the db name you want to replace
											, @ps_restore_file varchar(5000)		-- what is the path and name of the BAK or SQB file
											, @ps_debug BIT = 0
											, @ps_enable_shipping bit = 0			-- enable log shipping
										)
as



SET NOCOUNT ON;
 
/*

	author:
	ryan m
	
	date created:
	6/13/11

	purpose:
	this proc will dynamically restore a database
	
	special permissions/instructions:
	this proc must live on the server
	permissions have been configured in the global.monitor_configurations table
	
	revisions:
	6/24/11 - added ability to create db level auditing for each restore, previously each restore was re-creating audits for all dbs
	6/24/11 - added ability to only debug
*/


----------- VARIABLE DECLARATIONS --------------
DECLARE @CREATELogicalTempTable varchar(1000)
DECLARE @TableCount int									-- row count validation
DECLARE @serverAlias varchar(55)						-- holds the server alias name
declare @MDFfileLocation	varchar(500)				-- holds the name of the DATA file
declare @LDFfileLocation	varchar(500)				-- holds the name of the Log file
declare @Server varchar(25) = @@SERVERNAME			-- what server are you on?

declare @sqlcmd			nvarchar(4000)
declare @logicalMDF		varchar(75)
declare @logicalNDF1	varchar(500)
declare @logicalNDF2	varchar(500)
declare @logicalNDF3	varchar(500)
declare @logicalNDF4	varchar(500)
declare @logicalNDF5	varchar(500)
declare @logicalNDF6	varchar(500)
declare @logicalNDF7	varchar(500)
declare @logicalNDF8	varchar(500)
declare @logicalNDF9	varchar(500)
declare @logicalNDF10	varchar(500)
declare @logicalLDF		varchar(75)
declare @looper			int
declare @logintoDrop	varchar(75)
declare @schematoDBO	varchar(75)
declare @roletoDrop		varchar(75)
declare @thisobject		varchar(99)

declare @isNtGroup bit




----------- TEMP TABLE CREATIONS -----------


Create Table #tmp_SQLExecute (
RowID int identity,
SQLCMD varchar(8000)
)



-- used for gathering data from SP_WHO
CREATE table #tmpUsers(
	spid int,
	eid int,
	status varchar(30),
	loginname varchar(50),
	hostname varchar(50),
	blk int,
	dbname varchar(50) null,
	cmd varchar(30),
	request_id int 	-- SQL 2005 or greater ONLY
)
									
		
-- used for debugging													
DECLARE @Tbl_Debug TABLE (
Rowid int identity
,SQLCommand varchar(5000)
,SQLResult varchar(max)
,DateTimeStamp DATETIME DEFAULT GETDATE()
,is_debug_on BIT DEFAULT(0)
)


-- holds the information of the logical files
SET @CREATELogicalTempTable = '
create table tempdb.dbo.tmp_LogicalNames2 (
	LogicalName nvarchar(128) 
	,PhysicalName nvarchar(260) 
	,Type char(1) 
	,FileGroupName nvarchar(128) 
	,Size numeric(20,0) 
	,MaxSize numeric(20,0)
	,Fileid tinyint
	,CreateLSN numeric(25,0)
	,DropLSN numeric(25, 0)
	,UniqueID uniqueidentifier
	,ReadOnlyLSN numeric(25,0)
	,ReadWriteLSN numeric(25,0)
	,BackupSizeInBytes bigint
	,SourceBlocSize int
	,FileGroupId int
	,LogGroupGUID uniqueidentifier
	,DifferentialBaseLSN numeric(25,0)
	,DifferentialBaseGUID uniqueidentifier
	,IsReadOnly bit
	,IsPresent bit
 )
'

----------- SET VARIABLES -----------

-- Get the location of the MDF path
Select @MDFfileLocation=CAST(configuration_value as varchar(1000))
	from [global].monitor_configurations MC inner join [global].environments E on e.environment_id = MC.environment_id
	inner join [global].lookup_monitor_configurations LC on LC.configuration_id = MC.configuration_id
	Where e.server_name = @Server
			and LC.configuration_description = 'Restore Database MDF Path'
			
			
-- Get the location of the LDF path
Select @LDFfileLocation=CAST(configuration_value as varchar(1000))
	from [global].monitor_configurations MC inner join [global].environments E on e.environment_id = MC.environment_id
	inner join [global].lookup_monitor_configurations LC on LC.configuration_id = MC.configuration_id
	Where e.server_name = @Server
			and LC.configuration_description = 'Restore Database LDF Path'







----------- PREP WORK -------------------
-- PREP WORK
if exists(select * from tempdb.dbo.sysobjects where name = 'tmp_LogicalNames2')
drop table tempdb.dbo.tmp_LogicalNames2

if exists(select * from tempdb.dbo.sysobjects where name = 'tmp_logins2')
drop table tempdb.dbo.tmp_logins2

if exists(select * from tempdb.dbo.sysobjects where name = 'tmp_roles2')
drop table tempdb.dbo.tmp_roles2

if exists(select * from tempdb.dbo.sysobjects where name = 'tmp_schemas2')
drop table tempdb.dbo.tmp_schemas2




----------- VARIABLE VALIDATIONS --------------

-- modify server alias to include brackets
IF SUBSTRING(@Server,1,1) <> '['
BEGIN
	set @serverAlias =  (select server_alias from [global].environments where server_name=@Server)
END


-- validate variables
IF @serverAlias is not NULL
	BEGIN
		select @TableCount = COUNT(*) from [global].environments where server_alias=@serverAlias
			IF @TableCount = 0 
				BEGIN
					select ' Invalid server name ' 
					RETURN
				END
	END	
	
	






	IF @@VERSION LIKE '%2008%'
		BEGIN	-- 2008 has new fields we need to add on
			SET @CREATELogicalTempTable = STUFF(@CREATELogicalTempTable,LEN(@CREATELogicalTempTable)-2,99,',TDEThumbprint nvarchar(500) )' )
		END
		
		
			--create logical temp table
			EXEC(@CREATELogicalTempTable)
		
		
					Insert @Tbl_Debug (SQLCommand,SQLResult)
						Select @CREATELogicalTempTable,'created logical table: tempdb.dbo.tmp_LogicalNames2 for version ' + @@VERSION


----------------------------------------------



-- get the logical file names from the database we are about to restore
IF @ps_is_redgate = 0
	begin

		-- dump SQL SERVER data into logical table
		insert tempdb.dbo.tmp_LogicalNames2
		exec('RESTORE FILELISTONLY FROM DISK = ''' + @ps_restore_file + ''' ')
		
		
				Insert @Tbl_Debug (SQLCommand,SQLResult)
					Select @ps_restore_file,'database file is Native, dump data into temporary logical table '


			 

	END
ELSE
	begin

		-- dump RedGate data into logical table
		insert tempdb.dbo.tmp_LogicalNames2 (logicalname,physicalname,[type],filegroupname,[size],[maxsize])
		EXEC('master..sqlbackup ''-SQL "RESTORE FILELISTONLY FROM DISK = '''''+@ps_restore_file+''''' with password =''''!SXDBBAK'''' "'' ')
		

				Insert @Tbl_Debug (SQLCommand,SQLResult)
					Select @ps_restore_file,'database file is REDGATE, dump data into temporary logical table '

					 
	end



	-- apply primary and secondary MDF files to local variables
	select @logicalMDF = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=1)
	select @logicalNDF1 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=3)
	select @logicalNDF2 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=4)
	select @logicalNDF3 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=5)
	select @logicalNDF4 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=6)
	select @logicalNDF5 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=7)
	select @logicalNDF6 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=8)
	select @logicalNDF7 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=9)
	select @logicalNDF8 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=10)
	select @logicalNDF9 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and Fileid=11)
	select @logicalNDF10 = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'D' and fileid=12)

	select @logicalLDF = (select logicalname from tempdb.dbo.tmp_LogicalNames2 where type = 'L')


				Insert @Tbl_Debug (SQLCommand,SQLResult)
					Select @logicalMDF,'database file @logicalMDF ' union
					Select @logicalNDF1,'database file @@logicalNDF1 ' union					
					Select @logicalNDF2,'database file @logicalNDF2 ' union
					Select @logicalNDF3,'database file @logicalNDF3 ' union
					Select @logicalNDF4,'database file @logicalNDF4 ' union
					Select @logicalNDF5,'database file @logicalNDF5 ' union
					Select @logicalNDF6,'database file @logicalNDF6 ' union
					Select @logicalNDF7,'database file @logicalNDF7 ' union
					Select @logicalNDF8,'database file @logicalNDF8 ' union
					Select @logicalNDF9,'database file @logicalNDF9 ' union
					Select @logicalNDF10,'database file @logicalNDF10 ' union
					Select @logicalLDF,'database file @logicalLDF ' 
										
					


									-- KILL USERS, without this you won't be able to restore
							IF @ps_debug = 0
								BEGIN
								
									INSERT INTO #tmpUsers 
									EXEC SP_WHO

									-- remove system spids
									DELETE FROM #tmpUsers WHERE spid < 50

									DECLARE LoginCursor CURSOR
									READ_ONLY
									FOR SELECT spid, dbname FROM #tmpUsers WHERE dbname = @ps_database_to_restore

									DECLARE @spid varchar(10)
									DECLARE @ps_database_to_restore2 varchar(40)
									OPEN LoginCursor

										FETCH NEXT FROM LoginCursor INTO @spid, @ps_database_to_restore2
										WHILE (@@fetch_status <> -1)
										BEGIN
											IF (@@fetch_status <> -2)
											BEGIN
											
															Insert @Tbl_Debug (SQLCommand,SQLResult)
															Select @spid,'killing spid '

												SET @sqlcmd = 'KILL ' + @spid
													EXEC (@sqlcmd)
											
											END
											FETCH NEXT FROM LoginCursor INTO  @spid, @ps_database_to_restore2
										END

									CLOSE LoginCursor
									DEALLOCATE LoginCursor
								END
								
									




-- RESTORE HERE
if @ps_is_redgate = 0 -- native sql file
begin
	set @sqlcmd = 'restore database '+@ps_database_to_restore+'
		from disk = '''+@ps_restore_file+'''
		with move '''+@logicalMDF+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'.mdf'',
		move '''+@logicalLDF+''' to '''+@LDFfileLocation+''+@ps_database_to_restore+'_log.ldf'' '

	if len(@logicalNDF1) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF1+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'1.ndf'' ' end
	if len(@logicalNDF2) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF2+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'2.ndf'' ' end
	if len(@logicalNDF3) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF3+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'3.ndf'' ' end
	if len(@logicalNDF4) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF4+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'4.ndf'' ' end
	if len(@logicalNDF5) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF5+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'5.ndf'' ' end
	if len(@logicalNDF6) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF6+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'6.ndf'' ' end
	if len(@logicalNDF7) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF7+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'7.ndf'' ' end
	if len(@logicalNDF8) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF8+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'8.ndf'' ' end
	if len(@logicalNDF9) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF9+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'9.ndf'' ' end
	if len(@logicalNDF10) > 0 	begin 	set @sqlcmd = @sqlcmd+ ',move '''+@logicalNDF10+''' to '''+@MDFfileLocation+''+@ps_database_to_restore+'10.ndf'' ' end


	set @sqlcmd = @sqlcmd + ', REPLACE, RECOVERY '
end	




if @ps_is_redgate = 1 -- use REDGATE file
begin
		set @sqlcmd = ' master..sqlbackup N''-SQL "RESTORE DATABASE ['+@ps_database_to_restore+'] FROM DISK = '''''+@ps_restore_file+''''' with RECOVERY, move '''''+@logicalMDF+''''' to '''''+@MDFfileLocation+@ps_database_to_restore+'.mdf'''', move '''''+@logicalLDF+''''' to '''''+@LDFfileLocation+@ps_database_to_restore+'_log.ldf'''' '

	if len(@logicalNDF1) > 0
		begin
			set @sqlcmd = @sqlcmd+ ',move '''''+@logicalNDF1+''''' to '''''+@MDFfileLocation+''''+@ps_database_to_restore+'.ndf'','
		end

	set @sqlcmd = @sqlcmd + ', REPLACE, password =''''!SXDBBAK''''  "'' '
end




		-- restore db here
			Insert @Tbl_Debug (SQLCommand,SQLResult)
				Select @sqlcmd,'Restore Started '

		IF @ps_debug = 0
			BEGIN

					EXEC(@sqlcmd)
					
					-- change the recovery to simple for QA and DEV only
					IF @ps_enable_shipping = 0
					BEGIN
						-- change database recovery model
						EXECUTE('alter database '+@ps_database_to_restore+' set recovery simple;')
					END

			
			END
			
			

					Insert @Tbl_Debug (SQLCommand,SQLResult)
					Select '','Restore Completed '

					Insert @Tbl_Debug (SQLCommand,SQLResult)
					Select @ps_database_to_restore,'recovery model is simple '							




	-- get logins & roles & schemas from client db
	if @@version like '%2005%' OR @@version like '%2008%'
		begin
		 EXECUTE('USE '+@ps_database_to_restore+'; select id=identity(int),name,isntGroup into tempdb.dbo.tmp_logins2 from sys.sysusers where isSqlrole = 0 and name not in (''dbo'',''guest'',''sys'',''information_schema'');')

			Insert @Tbl_Debug (SQLCommand,SQLResult)
				Select cast(@@ROWCOUNT as varchar(55)),'logins added to tmp_logins2 '

		 EXECUTE('USE '+@ps_database_to_restore+'; select id=identity(int),name into tempdb.dbo.tmp_roles2 from sys.database_principals where is_fixed_role = 0 and name = ''DBExecutor'' and [name] <> ''public'' and type_desc = ''DATABASE_ROLE'' ;')
	
			Insert @Tbl_Debug (SQLCommand,SQLResult)
				Select cast(@@ROWCOUNT as varchar(55)),'roles added to tmp_roles2 '

		 EXECUTE('USE '+@ps_database_to_restore+'; select id=identity(int),name into tempdb.dbo.tmp_schemas2 from sys.schemas where schema_id between 5 and 100 ;')

			Insert @Tbl_Debug (SQLCommand,SQLResult)
				Select cast(@@ROWCOUNT as varchar(55)),'schemas added to tmp_schemas2 '
				
		end
	ELSE
		-- sql 2000 only
		EXECUTE('USE '+@ps_database_to_restore+'; select id=identity(int),name into tempdb.dbo.tmp_logins2 from sysusers where isSqlrole = 0 and name not in (''dbo'',''guest'',''sys'',''information_schema'');')





	-- figure out if the login is also a schema, usually the login and schema are the same, however we prefer
	-- all logins to use DBO schema
	ALTER TABLE tempdb.dbo.tmp_logins2 add isValidSchema bit;
	EXECUTE('USE '+@ps_database_to_restore+'; UPDATE tempdb.dbo.tmp_logins2 set isValidSchema = 1 where [name] in (select [name] from sys.schemas ) ;')
 
 


--IF EXISTS(select * from tempdb.dbo.tmp_roles2)
--BEGIN
--	-- if ROLES exist, make sure its owner is DBO so we can drop it
--	set @looper = 1
--	while @looper <= (select count(*) from tempdb.dbo.tmp_roles2 )
--	begin
--		set @roletoDrop = (select name from tempdb.dbo.tmp_roles2 where id = @looper)
		
--		IF len(@roletoDrop) > 0
--			begin
--				EXECUTE ('USE '+@ps_database_to_restore+'; ALTER Authorization on ROLE::'+@roletoDrop+' to dbo;' )
--				EXECUTE ('USE '+@ps_database_to_restore+'; exec sp_droprolemember '''+@roletoDrop+''',''cognosuser'';')
--				EXECUTE ('USE '+@ps_database_to_restore+'; exec sp_droprolemember '''+@roletoDrop+''',''AWACGBL\srv-edw-rpt'';')
--				EXECUTE ('USE '+@ps_database_to_restore+'; DROP ROLE ['+@roletoDrop+']; ' )
				
--								print 'dropping role ' + @roletoDrop
--			end
--		set @looper = @looper + 1	
--	end
	


--END




-- change all schemas to have an owner of DBO
set @looper = 1
while @looper <= (select count(*) from tempdb.dbo.tmp_schemas2)
begin
	select @schematoDBO = (select name from tempdb.dbo.tmp_schemas2 where id = @looper)
	
						IF @ps_debug = 0
							BEGIN
								EXECUTE ('USE '+@ps_database_to_restore+'; ALTER Authorization on schema::['+@schematoDBO+'] to dbo;' )				
							END
			

									Insert @Tbl_Debug (SQLCommand,SQLResult)
									Select 'Change Schema to DBO','ALTER Authorization on schema::['+@schematoDBO+'] to dbo; '
																

	set @looper = @looper + 1
end



-- drop all users, Anthem NH & ME get special permissions with Insurix_user
set @looper = 1
while @looper <= (select count(*) from tempdb.dbo.tmp_logins2) 
begin

	select @logintoDrop=[name],@isNtGroup=isNtGroup from tempdb.dbo.tmp_logins2 where id = @looper

			-- don't default NT Groups to DBO
			IF @isNtGroup = 0
			BEGIN
					IF @ps_debug = 0
						BEGIN
							EXECUTE ('USE '+@ps_database_to_restore+'; ALTER USER ['+@logintoDrop+'] WITH DEFAULT_SCHEMA=[dbo] ;')
						END
						
	
							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'dont default NT Groups to DBO','ALTER USER ['+@logintoDrop+'] WITH DEFAULT_SCHEMA=[dbo] '
				
				
			end

	IF (select isValidSchema from tempdb.dbo.tmp_logins2 where [name] = @logintoDrop) = 1
		begin			
		
			IF @ps_debug = 0
				BEGIN
					begin try 
						EXECUTE ('USE '+@ps_database_to_restore+'; DROP SCHEMA '+@logintoDrop+';') 
					end try 
						begin catch 
							print 'not able to drop schema:'+ @logintoDrop 
						end CATCH
			
				END
		
							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'drop schema','DROP SCHEMA '+@logintoDrop+' '
				

		end

			IF @ps_debug = 0
				BEGIN
					begin try 
						EXECUTE ('USE '+@ps_database_to_restore+'; DROP USER ['+@logintoDrop+'];')	
					end try 
						begin catch 
							print 'not able to drop user:'+@logintoDrop 
						end CATCH
				END
				
								
							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'drop user','DROP USER '+@logintoDrop+' '
				

	set @looper = @looper + 1	
end




-- The following queries must be execute in this order: Logins, Roles, Role Members. this will make certain the dynamic sql will be executed in the correct order

-- Add Users
Insert #tmp_SQLExecute
	Select 'USE '+database_name+ ';'+CAST(configuration_value as varchar(1000))
		from [global].monitor_configurations MC inner join [global].environments E on e.environment_id = MC.environment_id
		inner join [global].lookup_monitor_configurations LC on LC.configuration_id = MC.configuration_id
		Where e.server_name = @Server and database_name = @ps_database_to_restore
				and LC.configuration_description = 'Restore Database Security Logins'
						AND configuration_value != 'USE EDW_PREPROD;CREATE USER CognosUser FOR LOGIN CognosUser;'
				AND configuration_value != 'USE AW_EDW;CREATE USER [CognosUser] FOR LOGIN [CognosUser];'

							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'adding users to #tmp_SQLExecute','Restore Database Security Logins'
							
							
-- Add Roles
Insert #tmp_SQLExecute
	Select 'USE '+database_name+ ';'+CAST(configuration_value as varchar(1000))
		from [global].monitor_configurations MC inner join [global].environments E on e.environment_id = MC.environment_id
		inner join [global].lookup_monitor_configurations LC on LC.configuration_id = MC.configuration_id
		Where e.server_name = @Server and database_name = @ps_database_to_restore
				and LC.configuration_description = 'Restore Database Security Roles'


							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'adding roles to #tmp_SQLExecute','Restore Database Security Roles'

-- Add Members
Insert #tmp_SQLExecute
	Select 'USE '+database_name+ ';'+CAST(configuration_value as varchar(1000))
		from [global].monitor_configurations MC inner join [global].environments E on e.environment_id = MC.environment_id
		inner join [global].lookup_monitor_configurations LC on LC.configuration_id = MC.configuration_id
		Where e.server_name = @Server and database_name = @ps_database_to_restore
				and LC.configuration_description = 'Restore Database Security Role Members'
		

							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'adding role members to #tmp_SQLExecute','Restore Database Security Roles Members'




set @looper = 1 -- reset looper 

	While Exists (select * from #tmp_SQLExecute where RowID = @looper)
		Begin
		
			Select @sqlcmd = sqlcmd from #tmp_SQLExecute where RowID = @looper
				
					IF @ps_debug = 0
						BEGIN
							EXEC(@SQLCMD)				
						END
						

							Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'Adding permissions',@SQLCMD 
				
			Set @looper = @looper + 1
		End



IF @serverAlias = '[DW-UAT]'
	BEGIN
	
		IF @ps_debug = 0
			BEGIN
				-- Create Database level auditing
				EXEC [databases].[create_database_audit] @ps_database_name = @ps_database_to_restore
			
			END
			
	
						Insert @Tbl_Debug (SQLCommand,SQLResult)
							Select 'Adding database level auditing files','EXEC [auditing].[create_database_level_audit] @ps_database_name = ' + @ps_database_to_restore 
				
	END
	


		IF @ps_debug = 0
			BEGIN
					-- show debug
					Insert global.database_restore_log (sql_command,sql_result,date_added,database_name)
					Select sqlcommand,sqlresult,datetimestamp,@ps_database_to_restore  from @Tbl_Debug
			
			END
		ELSE
			BEGIN
			
					UPDATE @Tbl_Debug SET is_debug_on = 1
					
					SELECT * FROM @Tbl_Debug
			
			end		

	

-- clean up
DROP table #tmpUsers
Drop table #tmp_SQLExecute



				


