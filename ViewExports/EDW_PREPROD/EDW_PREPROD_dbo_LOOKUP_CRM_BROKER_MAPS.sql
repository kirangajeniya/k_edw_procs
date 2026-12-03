CREATE VIEW [dbo].[LOOKUP_CRM_BROKER_MAPS]
AS
    SELECT DISTINCT
            t1.BrokerCode COLLATE Latin1_General_CI_AI AS BrokerCode ,
            t1.MapsTo COLLATE Latin1_General_CI_AI AS MapsTo
            --INTO    EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS
    FROM    ( SELECT    *
              FROM      EDW_Staging.dbo.MAP_CRM_DRW_BROKERDUPES WITH ( NOLOCK )
              UNION ALL
              SELECT    *
              FROM      EDW_Staging.dbo.MAP_CRM_DRW_TO_GNS_BROKERDUPES WITH ( NOLOCK )
              UNION ALL
              SELECT    *
              FROM      EDW_Staging.dbo.MAP_CRM_GNS_BROKERDUPES WITH ( NOLOCK )
            ) t1

