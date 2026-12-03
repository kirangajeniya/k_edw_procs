


CREATE VIEW tpc.fct_eav_trial_balance
AS

SELECT [trial_balance_key]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[process_period_key]
      ,[ledger_account_key]
      ,[year_of_account_key]
      ,[distribution_channel_key]
      ,[t2_line_of_business_key]
      ,[t9_property_casualty_split_key]
      ,[data_source_key] = CONVERT(SMALLINT, 4)
      ,[measure_value]
  FROM [tpc].[trial_balance] tb
WHERE tb.is_current = 1


