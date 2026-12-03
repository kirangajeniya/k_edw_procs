CREATE VIEW LOOKUP_BROKER
AS
    SELECT  be_id AS [BRKR_BE] ,
            broker_name AS [Broker Name] ,
            broker_code AS [Broker Code] ,
            broker_state AS [Broker State] ,
            broker_legal_name AS [Broker Legal Name] ,
            broker_address AS [Broker Address]
    FROM    AW_EDW.legacy.broker WITH ( NOLOCK )

