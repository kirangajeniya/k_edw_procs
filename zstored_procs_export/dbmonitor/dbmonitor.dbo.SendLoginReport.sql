-- Database: dbmonitor
-- Schema: dbo
-- Procedure: SendLoginReport


CREATE   PROCEDURE dbo.SendLoginReport
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @EmailBody NVARCHAR(MAX), @EmailSubject NVARCHAR(255);
    DECLARE @EmailRecipients NVARCHAR(500) = 'dbaalerts@awacgbl.com';  -- Change as needed
    DECLARE @HTMLBody NVARCHAR(MAX);
    DECLARE @SQLInstance NVARCHAR(128);
    DECLARE @Error INT = 0;

    -- Get the current SQL Server instance name
    SET @SQLInstance = @@SERVERNAME;

    BEGIN TRANSACTION;

    BEGIN TRY
        -- Step 1: Build Email Body with DISTINCT LoginName and HostName from past 7 days
        SET @HTMLBody = N'<html><body><h3>Non-AD Logins Report (Past 7 Days)</h3><table border="1">
                          <tr><th>Login Name</th><th>Host Name</th></tr>';

        -- Append distinct login data to email
        SELECT @HTMLBody += N'<tr><td>' + LoginName + N'</td>'
                                  + N'<td>' + HostName + N'</td></tr>'
        FROM (SELECT DISTINCT LoginName, HostName
              FROM dbo.LoginsInfo
              WHERE LoginTime >= DATEADD(DAY, -7, GETDATE())
        ) AS DistinctLogins
        ORDER BY LoginName;

        -- Close HTML table
        SET @HTMLBody += N'</table></body></html>';
        
        -- Set dynamic email subject with SQL Server instance name
        SET @EmailSubject = 'Non-Admin SQL Logins Detected: ' + @SQLInstance + ' for Past 7 Days';

        -- Step 2: Send Email
        EXEC msdb.dbo.sp_send_dbmail
            @profile_name = 'DBA',  -- Change this to your valid mail profile
            @recipients = @EmailRecipients,
            @subject = @EmailSubject,
            @body = @HTMLBody,
            @body_format = 'HTML';

        -- Step 3: Move records older than 7 days to archive table
        INSERT INTO dbo.LoginsInfo_archive (LoginTime, LoginName, HostName, ApplicationName, SessionID, 
                                            DatabaseName, ProgramName, ClientInterfaceName, NTDomain, NTUsername, AuthScheme)
        SELECT LoginTime, LoginName, HostName, ApplicationName, SessionID, 
               DatabaseName, ProgramName, ClientInterfaceName, NTDomain, NTUsername, AuthScheme
        FROM dbo.LoginsInfo
        WHERE LoginTime < DATEADD(DAY, -7, GETDATE());

        -- Step 4: Delete archived records only if previous steps were successful
        DELETE FROM dbo.LoginsInfo
        WHERE LoginTime < DATEADD(DAY, -7, GETDATE());

        -- Commit transaction if everything is successful
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        -- Rollback if any error occurs
        ROLLBACK TRANSACTION;

        -- Capture the error for debugging
        SET @Error = ERROR_NUMBER();
        PRINT 'Error Occurred: ' + CAST(@Error AS NVARCHAR(10));
    END CATCH;
END;