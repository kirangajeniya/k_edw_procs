CREATE VIEW restores AS 
SELECT  mc.database_name 
FROM    [DBMonitor].[Global].[monitor_configurations] mc
        INNER JOIN [DBMonitor].[Global].[lookup_monitor_configurations] lu ON lu.configuration_id = mc.configuration_id
WHERE   mc.configuration_id = 20

