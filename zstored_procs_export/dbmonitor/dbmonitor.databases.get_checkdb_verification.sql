-- Database: dbmonitor
-- Schema: databases
-- Procedure: get_checkdb_verification


 
CREATE PROCEDURE [databases].[get_checkdb_verification] (@ps_monitoring_server VARCHAR(25),@ps_calling_server VARCHAR(25))
	AS

   
SET NOCOUNT ON;

/*

	author:
	ryan m
	
	date created:
	6/15/11

	purpose:
	this procs checks all databases for the last known valid DBCC CHECKDB
	
	special permissions/instructions:
	need a linked server from the hosting server back to the monitoring server
	or convert to use powershell
	
	revisions:
	6/16/11 - added error handling for statement inserting back to monitoring server (sqlmon)
	6/27/11 -- added additional @ps_calling_server to enable the removal of data
	7/5/11 -- changed sever alias to work off of @@SERVERNAME instead of the enivronment table

*/
   
 

----------- VARIABLE DECLARATIONS -----------

DECLARE @vn_server_alias varchar(55)						-- holds the server alias name
DECLARE @vn_html_table  NVARCHAR(MAX)
DECLARE @vn_email_subject varchar(max)						-- email subject heading
declare @vn_email_recipients varchar(max)					-- email recipients
DECLARE @vn_log_event varchar(500)							-- holds detailed logging information
DECLARE @vd_todays_date varchar(12)							-- todays date formatted 2011-06-01



----------- TEMP TABLE CREATIONS -----------

	-- for error handling
	declare @errors_table table  (
		error int
	)


CREATE TABLE #tmp_dbinfo (          
		parent_object     VARCHAR(255)
		, object       VARCHAR(255)
		, field          VARCHAR(255)
		, value        VARCHAR(255)   
					)   


    
   
CREATE TABLE #tmp_dbcc_results (
			server_name           VARCHAR(255)  
			, database_name             VARCHAR(255)
			, last_clean_dbcc_date  DATETIME   
    
					)   
					


----------- SET VARIABLES -----------

-- get todays date
SET @vd_todays_date = substring(convert(varchar,getdate(),120),1,10)


-- this proc only needs to go to DBA
SET @vn_email_recipients = (SELECT email_address from msdb.dbo.sysoperators where Name = 'DB Admin Alerts Group')


-- this procedure must run on the server which means we need to extract the alias name from the table
set @vn_server_alias =  @@SERVERNAME


----------- VARIABLE VALIDATION -----------



	IF @vn_email_recipients IS NULL 
		BEGIN
			INSERT @errors_table SELECT 1
			SET @vn_log_event = ' @vn_email_recipients Invalid '
			GOTO ProcessFailed
		END
		





   
   
				-- get DBINFO for all dbs on server
				EXEC master.dbo.SP_MSFOREACHDB       
				 @Command1 = 'USE [?] INSERT INTO #tmp_dbinfo (parent_object,object,field,value) EXECUTE (''DBCC DBINFO WITH TABLERESULTS, no_infomsgs'')'
				, @Command2 = 'INSERT INTO #tmp_dbcc_results (database_name,last_clean_dbcc_date) SELECT  ''?'', value FROM #tmp_dbinfo WHERE field = ''dbi_dbccLastKnownGood'' '
				, @Command3 = 'TRUNCATE TABLE #tmp_dbinfo'   
	
		

 
			   
			--Delete duplicates due to a bug in SQL Server 2008 
			;WITH DBCC_CTE AS
			   
						(
								SELECT ROW_NUMBER() OVER (PARTITION BY server_name, database_name, last_clean_dbcc_date ORDER BY last_clean_dbcc_date) row_id 
								FROM #tmp_dbcc_results 
						)
						   
			DELETE FROM DBCC_CTE WHERE row_id > 1; 
			    
			 
			 
-- add data back to the monitoring server	
	BEGIN TRY 
		EXEC('
		
				INSERT '+@ps_monitoring_server+'.DBmonitor.databases.checkdb_verification (server_alias,database_name,last_clean_checkdb)
				SELECT        
				'''+@vn_server_alias+'''   
				, database_name        
				, CASE last_clean_dbcc_date  
						WHEN ''1900-01-01 00:00:00.000'' THEN ''Never ran DBCC CHECKDB'' ELSE CAST(last_clean_dbcc_date AS VARCHAR) 
				END AS last_clean_dbcc_date     
				FROM #tmp_dbcc_results    
		 ')
	END TRY
		BEGIN CATCH
					INSERT @errors_table SELECT 1
					SET @vn_log_event = ' unable to load dbcc checkdb data for ' + @vn_server_alias + ERROR_MESSAGE()
					GOTO ProcessFailed
		
		END CATCH
  
  
 -- CLEAN UP
DROP TABLE #tmp_dbinfo, #tmp_dbcc_results; 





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
		
		
		

