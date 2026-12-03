-- Database: ETL
-- Schema: dbo
-- Procedure: usp_Clear_Non_EDW_Processes





CREATE PROCEDURE [dbo].[usp_Clear_Non_EDW_Processes]

AS


/**********************************************
Created by: rmotiani
Created on: 01/21/2010
Purpose: Clear Non-EDW Procs. This proc is used in a seperate job
scheduled to run at regular intervals to clear non edw procs

***********************************************/

BEGIN

/****************************
whusr: Used by Kalido
sa: Used by datastage
srv-edw: Used by SQL Agent
****************************/

DECLARE @blocker varchar(75)
DECLARE blocker_cursor CURSOR FOR select DISTINCT spid from sys.sysprocesses where loginame NOT LIKE 'srv-edw%' and loginame NOT IN ('sa','whsusr') AND spid > 50 AND status <> 'sleeping' AND spid <> @@SPID


BEGIN TRY
OPEN blocker_cursor

  FETCH NEXT FROM blocker_cursor INTO @blocker

  WHILE (@@fetch_status <> -1)
  BEGIN
      IF (@@fetch_status = -2)
        BEGIN
				FETCH NEXT FROM blocker_cursor INTO @blocker
				CONTINUE
        END
 

   print 'killing head blocker, spid #' + @blocker + ' who is blocking connections with this command: '
   print ''
   exec ('dbcc inputbuffer (' + @blocker + ')')
   exec ('kill ' + @blocker ) -- kill
   FETCH NEXT FROM blocker_cursor INTO @blocker

   -- Display Remaining Blocking Spids
   waitfor delay '00:00:03' --wait three seconds for the blocks to clear, then display status
   
  FETCH NEXT FROM blocker_cursor INTO @blocker
END
DEALLOCATE blocker_cursor
print 'Process Complete...'
 

END TRY

BEGIN CATCH


END CATCH

END


