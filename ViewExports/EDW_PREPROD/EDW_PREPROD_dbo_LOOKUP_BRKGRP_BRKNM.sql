
CREATE VIEW [dbo].[LOOKUP_BRKGRP_BRKNM]
AS
    SELECT  broker_name COLLATE Latin1_General_CI_AI AS BrokerName ,
            broker_legal_name COLLATE Latin1_General_CI_AI AS BrokerLegalName ,
            broker_code COLLATE Latin1_General_CI_AI AS BrokerCode ,
            broker_group_code COLLATE Latin1_General_CI_AI AS BrokerGroupCode ,
            broker_group COLLATE Latin1_General_CI_AI AS BrokerGroup ,
            high_level_broker_group COLLATE Latin1_General_CI_AI AS HighLevelBrokerGroup
    FROM    AW_EDW.legacy.broker_group_broker_names WITH ( NOLOCK )


