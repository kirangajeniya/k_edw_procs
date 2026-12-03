CREATE VIEW LOOKUP_BROKER_GROUP
AS
    SELECT  broker_group_code AS BrokerGroupCode ,
            broker_group AS BrokerGroup ,
            high_level_broker_group AS HighLevelBrokerGroup
    FROM    AW_EDW.legacy.lookup_broker_group WITH ( NOLOCK )

