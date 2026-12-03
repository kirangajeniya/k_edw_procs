-- Database: dbmonitor
-- Schema: databases
-- Procedure: update_stats

CREATE procedure [databases].[update_stats]

AS
	
IF DATENAME(HOUR,GETDATE()) IN (8) -- 08:00 >> 08:59
	BEGIN
		EXEC ('USE AW_EDW; exec sp_updatestats')
	END

		
IF DATENAME(HOUR,GETDATE()) IN (19) -- 19:00 >> 19:59
	BEGIN
		DECLARE @SQL NVARCHAR(1000) 
		DECLARE @DB sysname 

		DECLARE curDB CURSOR FORWARD_ONLY STATIC FOR 
		   SELECT [name]
		   FROM sys.databases
		   WHERE [name] NOT IN ('model', 'tempdb') and  is_read_only <> 1 and state_desc <> 'offline'
		    
		OPEN curDB 
		FETCH NEXT FROM curDB INTO @DB 
		WHILE @@FETCH_STATUS = 0 
		   BEGIN 
			   SELECT @SQL = 'USE [' + @DB +']' + CHAR(13) + 'EXEC sp_updatestats' + CHAR(13) 
			   EXEC sp_executesql @SQL
			   --PRINT @SQL 
			   FETCH NEXT FROM curDB INTO @DB 
		   END 
		   
		CLOSE curDB 
		DEALLOCATE curDB
	END