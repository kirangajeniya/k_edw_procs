
CREATE VIEW [dbo].[LOOKUP_UA]
AS
    SELECT  be_id AS UA_BE ,
            underwriting_assistant_full_name COLLATE Latin1_General_CI_AI AS [UA Name] ,
            underwriting_assistant_code COLLATE Latin1_General_CI_AI AS [UA Code]
    FROM    AW_EDW.legacy.underwriting_assistants WITH ( NOLOCK )


