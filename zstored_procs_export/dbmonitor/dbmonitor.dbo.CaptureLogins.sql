-- Database: dbmonitor
-- Schema: dbo
-- Procedure: CaptureLogins



CREATE   PROCEDURE [dbo].[CaptureLogins]
AS
BEGIN
    SET NOCOUNT ON;

    -- Insert only NEW login details (avoid duplicates)
    INSERT INTO dbo.LoginsInfo (
        LoginTime, LoginName, HostName, ApplicationName, SessionID, 
        DatabaseName, ProgramName, ClientInterfaceName, NTDomain, NTUsername, AuthScheme
    )
    SELECT 
        login_time AS LoginTime,
        s.login_name AS LoginName,
        s.host_name AS HostName,
        s.program_name AS ApplicationName,
        s.session_id AS SessionID,
        DB_NAME(s.database_id) AS DatabaseName,
        s.program_name AS ProgramName,
        s.client_interface_name AS ClientInterfaceName,
        s.nt_domain AS NTDomain,
        s.nt_user_name AS NTUsername,
        c.auth_scheme AS AuthScheme
    FROM sys.dm_exec_sessions s
    JOIN sys.dm_exec_connections c ON s.session_id = c.session_id
    WHERE 
        s.is_user_process = 1  -- Filter for user processes (ignore system processes)
        AND s.host_name IS NOT NULL  -- Ensure the host name is not null
        AND s.login_name NOT LIKE 'NT %'  -- Exclude system logins
        AND s.login_name NOT IN ('sa')  -- Exclude specific login names (like 'sa')
        AND s.login_name NOT LIKE '%admin-%'  -- Exclude Admin logins
        AND s.login_name NOT LIKE '%srv-%' 
		AND s.login_name NOT LIKE '%StatRepUATEDWUser%'
        AND s.host_name NOT LIKE 'AW%'
        -- Ensure duplicates are not inserted
        AND NOT EXISTS (
            SELECT 1 FROM dbo.LoginsInfo li
            WHERE li.LoginName = s.login_name
              AND li.HostName = s.host_name
              AND li.ApplicationName = s.program_name
              AND li.SessionID = s.session_id
              AND li.DatabaseName = DB_NAME(s.database_id)
              AND li.ProgramName = s.program_name
              AND li.ClientInterfaceName = s.client_interface_name
              AND li.NTDomain = s.nt_domain
              AND li.NTUsername = s.nt_user_name
              AND li.AuthScheme = c.auth_scheme
        );

END;
