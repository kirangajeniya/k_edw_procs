
CREATE VIEW LOOKUP_ASSMD_DIRECT
AS
    SELECT  be_id AS ASSMD_DIRECT_BE ,
            assumed_direct_name COLLATE Latin1_General_CI_AI AS [Assumed Direct Name] ,
            assumed_direct_code COLLATE Latin1_General_CI_AI AS [Assumed Direct Code]
    FROM    AW_EDW.legacy.assumed_direct WITH ( NOLOCK )

