


CREATE VIEW tpc.fct_eav_trial_balance_adjustment
AS

SELECT tba.[trial_balance_adjustment_key]
      ,tba.[etl_log_id]
      ,tba.[insert_datetime]
      ,tba.[process_period_key]
      ,tba.[ledger_account_key]
      ,tba.[year_of_account_key]
      ,tba.[distribution_channel_key]
      ,tba.[t2_line_of_business_key]
      ,tba.[t9_property_casualty_split_key]
      ,[data_source_key] = CONVERT(SMALLINT, 9)
      ,tba.[measure_value]
  FROM [tpc].[trial_balance_adjustment] tba
 WHERE tba.is_current = 1




