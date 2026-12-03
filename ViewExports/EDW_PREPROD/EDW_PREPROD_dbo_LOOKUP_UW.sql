
CREATE VIEW [dbo].[LOOKUP_UW]
AS
    SELECT  be_id AS UW_BE ,
            underwriter_full_name COLLATE Latin1_General_CI_AI AS [Underwriter Name] ,
            underwriter_code COLLATE Latin1_General_CI_AI AS [Underwriter Code]
    FROM    AW_EDW.legacy.underwriters WITH ( NOLOCK )


