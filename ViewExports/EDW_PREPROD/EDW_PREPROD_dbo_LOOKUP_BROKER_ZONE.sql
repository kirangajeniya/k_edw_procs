CREATE VIEW [dbo].[LOOKUP_BROKER_ZONE]
AS
    SELECT DISTINCT
            BrokerZone
    FROM    edw_staging.dbo.MAP_BROKER_ZONE WITH ( NOLOCK )

