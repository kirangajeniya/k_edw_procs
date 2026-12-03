CREATE VIEW LOOKUP_BRKGRP_BRKNM
AS
    SELECT  broker_name AS BrokerName,
            broker_legal_name AS BrokerLegalName,
            broker_code AS BrokerCode,
            broker_group_code AS BrokerGroupCode,
            broker_group AS BrokerGroup,
            high_level_broker_group AS HighLevelBrokerGroup
    FROM    AW_EDW.legacy.lookup_broker_group_broker_name WITH ( NOLOCK )

