
CREATE VIEW LOOKUP_BROKER
AS
    SELECT  be_id AS [BRKR_BE] ,
            broker_name COLLATE Latin1_General_CI_AI AS [Broker Name] ,
            broker_code COLLATE Latin1_General_CI_AI AS [Broker Code] ,
            broker_state COLLATE Latin1_General_CI_AI AS [Broker State] ,
            broker_legal_name COLLATE Latin1_General_CI_AI AS [Broker Legal Name] ,
            broker_address COLLATE Latin1_General_CI_AI AS [Broker Address]
    FROM    AW_EDW.legacy.brokers WITH ( NOLOCK )

