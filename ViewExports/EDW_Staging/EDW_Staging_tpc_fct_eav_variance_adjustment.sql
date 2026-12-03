


CREATE VIEW tpc.fct_eav_variance_adjustment
AS

SELECT va.[variance_adjustment_key]
      ,va.[etl_log_id]
      ,va.[insert_datetime]
      ,va.[process_period_key]
      ,va.[measure_type_key]
      ,va.[year_of_account_key]
      ,va.[distribution_channel_key]
      ,va.[t2_line_of_business_key]
      ,va.[t9_property_casualty_split_key]
      ,[data_source_key] = CONVERT(SMALLINT, 8)
      ,va.[measure_value]
  FROM [tpc].[variance_adjustment] va
WHERE va.is_current = 1
