
CREATE VIEW tpc.dim_process_period
AS
SELECT	[process_period_key]
      ,[process_period]
      ,[process_period_name]
      ,[month_number]
      ,[first_day_of_month]
      ,[last_day_of_month]
      ,[quarter_number]
      ,[quarter_name]
      ,[year]
      ,[year_quarter_number]
      ,[year_quarter_name]
FROM tpc.process_period pp
WHERE [process_period_key] <= (SELECT MAX(process_period_key) process_period_key FROM tpc.finance_data_view )
