
CREATE VIEW [tpc].[fct_expense_currency_split]
AS

SELECT [expense_currency_split_key]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[process_period_key]
      ,[currency_key]
      ,[expense_currency_split_percent_ulae]
      ,[expense_currency_split_percent_non_ulae]
  FROM [tpc].[expense_currency_split]
WHERE is_current = 1



