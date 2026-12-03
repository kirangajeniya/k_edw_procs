
CREATE VIEW [dbo].[LOOKUP_BROKER_GROUP]
AS
    SELECT  broker_group_code COLLATE Latin1_General_CI_AI AS BrokerGroupCode ,
            broker_group COLLATE Latin1_General_CI_AI AS BrokerGroup ,
            high_level_broker_group COLLATE Latin1_General_CI_AI AS HighLevelBrokerGroup
    FROM    AW_EDW.legacy.broker_groups WITH ( NOLOCK )


