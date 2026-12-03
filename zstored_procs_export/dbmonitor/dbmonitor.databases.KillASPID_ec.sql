-- Database: dbmonitor
-- Schema: databases
-- Procedure: KillASPID_ec



CREATE PROC [databases].[KillASPID_ec]
	(@spid SMALLINT,				-- spid to be killed
	@reason VARCHAR(500))			-- reason for the killing	
	
AS

-- vars
DECLARE @killStatement NVARCHAR(25)
DECLARE @sqlhandle VARBINARY(128)
DECLARE @sqltext VARCHAR(MAX)
DECLARE @notice VARCHAR(500)

-- format kill statement
SET @killStatement = N'KILL ' + CONVERT(VARCHAR(5),@spid)

-- get sql handle
SELECT @sqlhandle = sql_handle FROM sys.sysprocesses WHERE spid = @spid

-- get sql text from sql handle
SELECT @sqltext = TEXT FROM sys.dm_exec_sql_text(@sqlhandle)

-- execute kill statement
EXEC (@killStatement)

-- logging
INSERT INTO DBMonitor.dbo.kill_a_spid (login, spid, sql_text, [datetime], [date], [time], reason, kill_statement)
SELECT ORIGINAL_LOGIN(), @spid, @sqltext, GETDATE(), CONVERT(DATE,GETDATE()), CONVERT(TIME,GETDATE()), @reason, @killStatement

-- notification
SET @notice = 'Spid #' + CONVERT(VARCHAR(4),@spid) + ' has been killed by ' + ORIGINAL_LOGIN() + ' due to: ' + @reason
EXEC msdb.dbo.sp_send_dbmail
    @profile_name = 'AWACGBL_EDW',
    --@recipients = 'EDW-DBA@awacgbl.com',
	@recipients = 'elaine.coyne@awacservices.com',
    @body = @notice,
    @subject = 'Killed SPID Notification' ;
/*
	databases.KillASPID 144, 'Long running - over 90 minutes'	
	sp_who3 active
	kill 106
	SELECT * FROM DBMonitor.dbo.kill_a_spid order by [datetime] desc
*/




