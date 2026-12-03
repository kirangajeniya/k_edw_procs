-- Database: Dashboard
-- Schema: dbo
-- Procedure: get_dashboard_refresh_status


CREATE PROC dbo.get_dashboard_refresh_status 
AS
    BEGIN
    
        DECLARE @status AS BIT

        --set status to be 0 (build running) or 1 (build not running)
        SELECT @status = etlData FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'Allow_Dashboard_Refresh'
        
        --override the status if the refresh type is not FULL
        SELECT @status = case when ParameterValue <> 'FULL' then 1 else @status end FROM Dashboard.admin.BuildParameters WHERE ParameterName = 'BuildType'

        RETURN @status

END



GRANT EXEC ON dbo.get_dashboard_refresh_status TO dashboard_webapp 
