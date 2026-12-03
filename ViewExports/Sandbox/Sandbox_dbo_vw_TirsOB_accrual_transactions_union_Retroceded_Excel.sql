

CREATE   VIEW [dbo].[vw_TirsOB_accrual_transactions_union_Retroceded_Excel]
AS
WITH RetrocededUnion
AS (
    SELECT CONVERT(varchar(50), [policy_number]) COLLATE SQL_Latin1_General_CP1_CI_AS  AS [policy_number]
        ,CONVERT(varchar(50), [ceded_policy_number])COLLATE SQL_Latin1_General_CP1_CI_AS   AS [ceded_policy_number]
        ,CONVERT(varchar(50), [participant_code] ) COLLATE SQL_Latin1_General_CP1_CI_AS AS [participant_code]
        ,[original_currency_code] COLLATE SQL_Latin1_General_CP1_CI_AS AS [original_currency_code]
        ,[l01] COLLATE SQL_Latin1_General_CP1_CI_AS AS [l01]
        ,[l02] COLLATE SQL_Latin1_General_CP1_CI_AS AS [l02]
        ,[l03] COLLATE SQL_Latin1_General_CP1_CI_AS AS [l03]
        ,[l04] COLLATE SQL_Latin1_General_CP1_CI_AS AS [l04]
        ,[revenue_code] COLLATE SQL_Latin1_General_CP1_CI_AS AS [revenue_code]
        ,CONVERT(MONEY, [transaction_amount_orig]) AS [transaction_amount_orig]
        ,[claim_section_code] COLLATE SQL_Latin1_General_CP1_CI_AS AS [claim_section_code]
        ,convert(date, [due_date]) AS [due_date]
        ,CONVERT(varchar(50),  [txn_reference]) COLLATE SQL_Latin1_General_CP1_CI_AS  AS [txn_reference]
        ,[measure_code] COLLATE SQL_Latin1_General_CP1_CI_AS AS [measure_code]
        ,convert(date, [accounting_from_date]) AS [accounting_from_date]
        ,convert(date, [accounting_to_date]) AS [accounting_to_date]
        ,[line_of_business] COLLATE SQL_Latin1_General_CP1_CI_AS AS [line_of_business]
        ,[invoice_number] COLLATE SQL_Latin1_General_CP1_CI_AS AS [invoice_number]
        ,convert(DATETIME2, [payment_authorized_date]) AS [payment_authorized_date]
        ,[authorizer_name] COLLATE SQL_Latin1_General_CP1_CI_AS AS [authorizer_name]
        ,[txn_reference2] AS [txn_reference2]
        ,CONVERT(MONEY, [trans amount 2]) AS  [trans amount 2]
		,[open]
        ,'RetrocededXLS' [Source]
    FROM [Sandbox].[dbo].[csv_retroceded_062026]
	WHERE NULLIF([policy_number], '') IS NOT NULL
    
    UNION ALL
    
    SELECT [policy_number] COLLATE DATABASE_DEFAULT
        ,[ceded_policy_number] COLLATE  DATABASE_DEFAULT
        ,[participant_code]
        ,[original_currency_code] COLLATE DATABASE_DEFAULT
        ,[l01] COLLATE DATABASE_DEFAULT
        ,[l02] COLLATE DATABASE_DEFAULT
        ,[l03] COLLATE DATABASE_DEFAULT
        ,[l04] COLLATE DATABASE_DEFAULT
        ,[revenue_code] COLLATE DATABASE_DEFAULT
        ,[transaction_amount_orig]
        ,[claim_section_code] COLLATE DATABASE_DEFAULT
        ,[due_date]
        ,[txn_reference] COLLATE DATABASE_DEFAULT
        ,[measure_code] COLLATE DATABASE_DEFAULT
        ,[accounting_from_date]
        ,[accounting_to_date]
        ,[line_of_business] COLLATE DATABASE_DEFAULT
        ,[invoice_number] COLLATE DATABASE_DEFAULT
        ,[payment_authorized_date] 
        ,[authorizer_name] COLLATE DATABASE_DEFAULT
        ,[txn_reference2] COLLATE DATABASE_DEFAULT
		,null as [trans_amount2]
		,'N/A' as [open]
        ,'Sandbox.dbo.vw_TirsOB_accrual_transactions' [Source]
    FROM Sandbox.dbo.vw_TirsOB_accrual_transactions
)
SELECT *
FROM RetrocededUnion

