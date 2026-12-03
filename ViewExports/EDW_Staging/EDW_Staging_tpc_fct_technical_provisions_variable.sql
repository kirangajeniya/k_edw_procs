
CREATE VIEW [tpc].[fct_technical_provisions_variable]
AS

SELECT [technical_provisions_variable_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	,[distribution_channel_key]
    ,[class_of_business_key] 
    ,[t2_line_of_business_key]
    ,[t9_property_casualty_split_key] 
    ,[year_of_account_key] 
    ,[Paid_ULAE_Pcnt]
    ,[Gross_Ult_Loss_Ratio]
    ,[ULAE_Pcnt]
FROM [tpc].[technical_provisions_variable]
WHERE is_current = 1


