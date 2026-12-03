
CREATE VIEW [dbo].[LOOKUP_ACCT_CODE]
AS
    SELECT  account_code COLLATE Latin1_General_CI_AI AS [Account Code]
    FROM    AW_EDW.legacy.account_codes WITH ( NOLOCK )


