-- Database: Dashboard
-- Schema: dbo
-- Procedure: get_dashboard_reload_status


CREATE PROC dbo.get_dashboard_reload_status 
AS
    BEGIN
    
        DECLARE @status AS BIT

        --set status to be 0 (Dashboard database refresh running) or 1 (refresh not running)
        SELECT @status = etlData FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'Allow_Dashboard_QV_Reload'
        
        RETURN @status

END



GRANT EXEC ON dbo.get_dashboard_reload_status TO dashboard_webapp 
