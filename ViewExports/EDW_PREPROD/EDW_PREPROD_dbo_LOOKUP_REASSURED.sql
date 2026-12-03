
CREATE VIEW [dbo].[LOOKUP_REASSURED]
AS
    SELECT  be_id AS REASSRD_BE ,
            reassured_name COLLATE Latin1_General_CI_AI AS [Reassured Name] ,
            reassured_code COLLATE Latin1_General_CI_AI AS [Reassured Code] ,
            reassured_state COLLATE Latin1_General_CI_AI AS [Reassured State]
    FROM    AW_EDW.legacy.reassureds WITH ( NOLOCK )


