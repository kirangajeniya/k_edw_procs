



CREATE VIEW tpc.fct_eav_event_specific_ibnr_adjustment
AS


SELECT [event_specific_ibnr_adjustment_key]
		,[process_period_key]
		,[original_currency_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[year_of_account_key]
		,[policy_key]
		,[solvency_class_mapping_key]
		,[assured_key] 
		,[segmental_class_mapping_key]  
		,[solvency_country_key]
		,data_source_key 

		,measure_type_key
		,measure_value
   
FROM (
		SELECT
			[event_specific_ibnr_adjustment_key]
			,[process_period_key]
			,[original_currency_key]
			,[branch_key]
			,[department_year_of_account_key]
			,[year_of_account_key]
			,[policy_key]
			,[solvency_class_mapping_key]
			,[assured_key] 
			,[segmental_class_mapping_key] 
			,[solvency_country_key]
			,data_source_key

			,[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
	  FROM [tpc].[fct_event_specific_ibnr_adjustment] esia
     )  AS DataSource
  
  UNPIVOT ( measure_value FOR measure_type IN (
			
			[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
      )) AS unpvt 
JOIN tpc.measure_type mt ON mt.measure_type_name = unpvt.measure_type AND mt.is_current = 1
