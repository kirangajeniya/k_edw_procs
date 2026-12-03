-- Database: dbmonitor
-- Schema: databases
-- Procedure: create_logins



CREATE proc [databases].[create_logins] (
											@ps_login_name varchar(100) = NULL
											,@ps_create_login char(5) = 'True'
											,@ps_create_role_to_login char(5) = 'False'
											,@ps_debug bit = 0
										) as




----------------------------------------------
--Login Pre-requisites 
----------------------------------------------
SET NOCOUNT ON 


--DECLARE VARS
DECLARE @login_sid varbinary(85)
DECLARE @maxid int
DECLARE @PWD_varbinary  varbinary (256)
DECLARE @SID_string varchar (514)
DECLARE @PWD_string  varchar (514)
DECLARE @login_sqlcmd varchar(1000)
DECLARE @login_srvrole varchar(4000)
DECLARE @id int, @sqlcmd varchar(500)
DECLARE @dbrole_sqlcmd varchar(max)
DECLARE @counter int
DECLARE @maxid2 int
DECLARE @login_dbrole varchar(max) 


IF OBJECT_ID('tempdb..#dbrole') is not null
	BEGIN
		DROP TABLE #dbrole
	END
	

IF OBJECT_ID('tempdb..#db_users') is not null
	BEGIN
		DROP TABLE #db_users 
	END


IF OBJECT_ID('tempdb..#srvrole') IS NOT NULL
	BEGIN
		DROP TABLE #srvrole
	END


IF OBJECT_ID('tempdb..#alldb_users') is not null
	BEGIN
		DROP TABLE #alldb_users 
 	END
 	
 	
create table #x (cmd varchar(max))

CREATE TABLE #srvrole(
	ServerRole sysname
	, MemberName sysname
	, MemberSID varbinary(85)
	)  
 
 
CREATE TABLE #alldb_users(
          [dbname] [sysname] NOT NULL,
          [name] [sysname] NOT NULL,
          [principal_id] [int] NOT NULL,
          [type] [char](1) NOT NULL,
          [type_desc] [nvarchar](60) NULL,
          [default_schema_name] [sysname] NULL,
          [create_date] [datetime] NOT NULL,
          [modify_date] [datetime] NOT NULL,
          [owning_principal_id] [int] NULL,
          [sid] [varbinary](85) NULL,
          [is_fixed_role] [bit] NOT NULL
) 
 

 
create table #dbrole (
		dbname varchar(100)
		, dbrole varchar (100)
		, dbrole_member varchar(100)
		, sid varbinary(85)
		, default_schema_name varchar(100)
		, login_name varchar(100)
		, db_principal_id int
		)

 
 create table #server_logins
	(
		row_id int identity
		,login_name varchar(250)
		,login_sid varbinary(85)
	)
	
	


-------- SET VARIABLES

-- refresh the table
TRUNCATE TABLE databases.sqlcommand_for_login_creation

SET @login_sqlcmd = ''
SET @login_srvrole = ''
SET @id = 1 
SET @counter = 1

SET @dbrole_sqlcmd = ''
 

-- if user doesnt pass in a login, we want all logins from server
IF @ps_login_name is NULL
	begin
	
	Insert #server_logins (login_name,login_sid)
	SELECT name,sid FROM sys.server_principals WHERE  type IN ('G','U','S') and (name not like 'NT %' and name not like '%#%' and name <> 'sa' and name not like '%builtin%')
	
	end

ELSE
	begin
		Insert #server_logins (login_name,login_sid)
		SELECT name,sid FROM sys.server_principals WHERE  name = @ps_login_name
		
	end

 
 
	
	
------------ VALIDATION 

IF @ps_login_name is not null
begin

		IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = @ps_login_name AND type IN ('G','U','S'))
		BEGIN 

		insert #x
		select 'Please input valid login name'
				  RETURN
		END
		 
end


 	
 	

SELECT id = identity(int,1,1), sql_cmd = 'SELECT '''+name+''', * FROM ['+name+'].sys.database_principals' 
	INTO #db_users FROM sys.sysdatabases
	 
SELECT @maxid = @@ROWCOUNT
 

 
WHILE EXISTS(select * from #server_logins)	 

BEGIN

		select top 1 @ps_login_name=login_name, @login_sid=login_sid from #server_logins

			---------------------------------------------
			--Retrieve hashed password and hashed sid 
			---------------------------------------------
			IF EXISTS (SELECT * FROM sys.server_principals WHERE type = 'S' and name = @ps_login_name )
			BEGIN 
			          
					  SET @PWD_varbinary = CAST( LOGINPROPERTY( @ps_login_name, 'PasswordHash' ) AS varbinary (256) )
					  EXEC sp_hexadecimal @PWD_varbinary, @PWD_string OUT
					  EXEC sp_hexadecimal @login_sid,     @SID_string OUT
			END


			----------------------------------------------
			--Login Properties
			----------------------------------------------

			SELECT @login_sqlcmd = '-- LOGIN ['+@ps_login_name+'] IS '+case is_disabled 
				WHEN 1 THEN 'DISABLED' ELSE 'ENABLED' END FROM  sys.server_principals WHERE name = @ps_login_name
			 
			 
			IF EXISTS (SELECT * FROM sys.sql_logins WHERE name = @ps_login_name)
			BEGIN 

					


					SELECT @login_sqlcmd = 'IF  EXISTS (SELECT * FROM sys.server_principals WHERE name = N'''+@ps_login_name+''') BEGIN DROP LOGIN '+ @ps_login_name + ' END'
						
					  SELECT @login_sqlcmd = @login_sqlcmd+ char(10)+'CREATE LOGIN '+ @ps_login_name+' 
							WITH PASSWORD = ' + @PWD_string + ' HASHED, SID = ' + @SID_string + ', 
							DEFAULT_DATABASE = [MASTER]' FROM sys.server_principals WHERE name = @ps_login_name
					  SELECT @login_sqlcmd = @login_sqlcmd + ', CHECK_POLICY' + CASE is_policy_checked 
							WHEN 0 THEN '=OFF' ELSE '=ON' END FROM sys.sql_logins WHERE name = @ps_login_name
					  SELECT @login_sqlcmd = @login_sqlcmd + ', CHECK_EXPIRATION' + CASE is_expiration_checked 
							WHEN 0 THEN '=OFF' ELSE '=ON' END FROM sys.sql_logins WHERE name = @ps_login_name
					  SELECT @login_sqlcmd = @login_sqlcmd+ char(10)+'ALTER LOGIN ['+@ps_login_name+'] 
							WITH DEFAULT_DATABASE = [MASTER]' FROM sys.server_principals WHERE name = @ps_login_name
			END
			ELSE
			BEGIN 


					SELECT @login_sqlcmd = 'IF  EXISTS (SELECT * FROM sys.server_principals WHERE name = N'''+@ps_login_name+''') BEGIN DROP LOGIN ['+@ps_login_name+'] END'

					  SELECT @login_sqlcmd = @login_sqlcmd+ char(10)+'CREATE LOGIN [' + @ps_login_name  + '] FROM WINDOWS WITH DEFAULT_DATABASE = [MASTER]' 
							FROM sys.server_principals WHERE name = @ps_login_name
			END
			 
			 insert #x
			 select @login_sqlcmd


			 
			----------------------------------------------
			--Grant Server Role to login 
			----------------------------------------------


			 

			INSERT INTO [#srvrole] (serverRole,MemberName,MemberSId)
			EXEC sp_helpsrvrolemember 
			 

				IF EXISTS (SELECT 1 FROM #srvrole WHERE[MemberName] = @ps_login_name) 
					BEGIN 
							  SELECT @login_srvrole = @login_srvrole + 'EXEC sp_addsrvrolemember '''+MemberName+''',
									'''+ServerRole+''''+CHAR(10) FROM #srvrole 
							  WHERE [MemberName] = @ps_login_name

							  
							   insert #x
								select @login_srvrole
			 
					END
				ELSE
					BEGIN 
					
									   insert #x
										select ' -- Login ['+@ps_login_name+'] is not a member of any server level role'
								
							   
					END

				 

			---------------------------------------------------
			--Find out list of db that the login has access to 
			---------------------------------------------------
			IF @ps_create_role_to_login = 'TRUE'
			BEGIN
				 WHILE @id <=@maxid
					BEGIN 
							  SELECT @sqlcmd = sql_cmd FROM #db_users WHERE id = @id 
							  
								  INSERT INTO #alldb_users (dbname,name,principal_id,type,type_desc,default_schema_name,create_date,modify_date,owning_principal_id,sid,is_fixed_role)
 								  EXEC (@sqlcmd)
							  
							  SET @id = @id + 1 
					END
					
							-- clean up
							DELETE FROM #alldb_users WHERE sid is null 
							DELETE FROM #alldb_users WHERE sid <> @login_sid
			
			 END
			 


			 
			IF @ps_create_role_to_login = 'True'
			BEGIN

						----------------------------------------------
						--granting database role to login 
						----------------------------------------------



						SELECT @dbrole_sqlcmd = @dbrole_sqlcmd + 'SELECT '''+dbname+''', c.name, b.name, b.sid, 
							b.default_schema_name, d.name, b.principal_id as login_name 
						from ['+dbname+'].sys.database_role_members a 
						inner join ['+dbname+'].sys.database_principals b on a.member_principal_id = b.principal_id
						inner join ['+dbname+'].sys.database_principals c on a.role_principal_id = c.principal_id
						left join sys.server_principals d on b.sid = d.sid
						'
						from #alldb_users 


						INSERT INTO #dbrole (dbname,dbrole,dbrole_member,sid,default_schema_name,login_name,db_principal_id)
						exec(@dbrole_sqlcmd)


						DELETE FROM #dbrole WHERE sid <> @login_sid
						ALTER TABLE #dbrole ADD ID INT identity(1,1)


						 
						SELECT @maxid2 = MAX(ID) FROM #dbrole

						 

						 
						IF NOT EXISTS (SELECT * FROM #dbrole )
						BEGIN 

												   insert #x
													select '--Login ['+@ps_login_name+'] is not a member of any database level role'
													
						         
								  return 
						END
						 
			 
					-- ROLES
						WHILE @counter <= @maxid2
							BEGIN 
								SELECT @login_dbrole  = 'USE ['+dbname+']
								IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = '''+dbrole_member+''')
								BEGIN 
										  CREATE USER ['+dbrole_member+'] FOR LOGIN ['+login_name+']'+isnull
												(' WITH DEFAULT_SCHEMA=['+default_schema_name+']','')+'
								END
								ALTER USER ['+dbrole_member+'] WITH LOGIN = ['+login_name+']
								EXEC sp_addrolemember '''+dbrole+''','''+dbrole_member+'''
								 
								' FROM #dbrole WHERE ID = @counter
										  SELECT @counter = @counter + 1 
								          
          														   insert #x
																	select @login_dbrole
							END
														
														
							
			END 


			

			insert databases.sqlcommand_for_login_creation (sqlcommand)
			select * from #x
			
			
			
			-- delete the login we just processed and move on to the next
			DELETE top (1) FROM #server_logins where login_name = @ps_login_name
			
			TRUNCATE TABLE #x

END
