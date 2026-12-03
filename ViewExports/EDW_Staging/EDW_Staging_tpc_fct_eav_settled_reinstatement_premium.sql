

CREATE VIEW tpc.fct_eav_settled_reinstatement_premium
AS

SELECT  
		 [settled_reinstatement_premium_key]
		,[process_period_key]
		,[original_currency_key]
		,[solvency_class_mapping_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[policy_key]
		,[year_of_account_key]
		,[assured_key] 
		,[segmental_class_mapping_key]  
		,[solvency_country_key]
		,[measure_type_key]
		,[measure_value]	
		,[data_source_key]
   
FROM (
		SELECT
			 [settled_reinstatement_premium_key]
			,[process_period_key]
			,[original_currency_key]
			,[solvency_class_mapping_key]
			,[branch_key]
			,[department_year_of_account_key]
			,[policy_key]
			,[year_of_account_key]	
			,[assured_key] 
			,[segmental_class_mapping_key] 
			,[solvency_country_key]
			,[data_source_key]

			,[Gross Premiums Written]
			,[Reinstatement Premium]
			,[IBNR (Gross)] 
			,[IBNR (Ceded)]
		    ,[IBNR (Ceded) Group Quota Share] 
			,[ULAE Reserve (Gross)] 
			,[ULAE Reserve (Ceded)]

		FROM [tpc].[fct_settled_reinstatement_premium]
     )  AS DataSource
  
  UNPIVOT ( measure_value FOR measure_type IN (
			
			[Gross Premiums Written]
			,[Reinstatement Premium]
			,[IBNR (Gross)] 
			,[IBNR (Ceded)]
		    ,[IBNR (Ceded) Group Quota Share] 
			,[ULAE Reserve (Gross)] 
			,[ULAE Reserve (Ceded)]
			
      )) AS unpvt 
JOIN tpc.measure_type mt ON mt.measure_type_name = unpvt.measure_type AND mt.is_current = 1
