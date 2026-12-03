	CREATE VIEW [dbo].[V_EDW_PRODUCERCONTACT_delta] AS 
            SELECT  *
            --INTO    SRC_DRW_DB.dbo.V_EDW_PRODUCERCONTACT_delta
            FROM    AW_SRC.[darwin].[V_EDW_PRODUCERCONTACT]

