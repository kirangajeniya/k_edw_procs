





CREATE  VIEW [dbo].[accounting_periods]

 AS 
SELECT [accounting_period_key]
      ,[accounting_period_code]
      ,[accounting_period_name]
      ,[accounting_period_date]
      ,[accounting_period_start_date]
      ,[accounting_period_end_date]
      ,[days_in_period]
      ,[is_current_openbox_period]
      ,[is_current_tirs_period]
      ,[is_current_genius_period]
      ,[is_current_dragon_period]
      ,[accounting_period_close_date]
      ,[kalido_join_date]
      ,[Procede_start_date]
      ,[BE_ID]
  FROM EDW_PREPROD.[dbo].[accounting_periods]

