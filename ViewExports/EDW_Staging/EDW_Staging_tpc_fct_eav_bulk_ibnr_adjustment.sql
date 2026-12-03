


CREATE VIEW tpc.fct_eav_bulk_ibnr_adjustment
AS


SELECT [bulk_ibnr_adjustment_key]
	,[process_period_key]
	,[distribution_channel_key]
	,[original_currency_key]
	,[class_of_business_key]
	,[t2_line_of_business_key]
	,[year_of_account_key]
	,[measure_type_key]
	,[measure_value]
	,data_source_key 
   
FROM (
		SELECT
			[bulk_ibnr_adjustment_key]
			,[process_period_key]
			,[distribution_channel_key]
			,[original_currency_key]
			,[class_of_business_key]
			,[t2_line_of_business_key]
			,[year_of_account_key]
			,data_source_key 

			,[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
	  FROM [tpc].[fct_bulk_ibnr_adjustment]
     )  AS DataSource
  
  UNPIVOT ( measure_value FOR measure_type IN (
			
			[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
      )) AS unpvt 
JOIN tpc.measure_type mt ON mt.measure_type_name = unpvt.measure_type
