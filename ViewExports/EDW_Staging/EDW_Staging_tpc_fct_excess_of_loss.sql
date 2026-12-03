
CREATE VIEW [tpc].[fct_excess_of_loss]
AS

SELECT xol.[excess_of_loss_key]
      ,xol.[etl_log_id]
      ,xol.[insert_datetime]
      ,xol.[process_period_key]
      ,xol.[distribution_channel_key]
      ,xol.[year_of_account_key]
      ,xol.[original_currency_key]
      ,xol.[solvency_class_mapping_key]
      ,xol.[t2_line_of_business_key]
      ,xol.[t9_property_casualty_split_key]
      ,[data_source_key] = CONVERT(SMALLINT, 6)

      ,[Premiums Ceded] = xol.[Externally_Ceded_Written_Premium]
      ,[UEPR (Ceded)] = xol.[Externally_Ceded_UEPR]

 FROM [tpc].[excess_of_loss] xol
WHERE xol.is_current = 1


