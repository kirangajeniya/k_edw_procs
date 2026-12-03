



CREATE VIEW tpc.fct_eav_technical_provisions
AS


SELECT [technical_provisions_key]
		,[process_period_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[year_of_account_key]
		,[original_currency_key]
		,[policy_key]
		,[solvency_class_mapping_key]
		,[assured_key] 
		,[segmental_class_mapping_key]  
		,[solvency_country_key]
		,[data_source_key]
		,[source_identity_key]
      
		,measure_type_key
		,measure_value
   
FROM (
		SELECT
			[technical_provisions_key]
			,[process_period_key]
			,[branch_key]
			,[department_year_of_account_key]
			,[year_of_account_key]
			,[original_currency_key]
			,[policy_key]
			,[solvency_class_mapping_key]
			,[assured_key] 
			,[segmental_class_mapping_key] 
			,[solvency_country_key]
			,[data_source_key]
			,[source_identity_key]

			,[Gross Premiums Written]
			,[Reinstatement Premium]
			,[Premiums Ceded]
			,[Premiums Ceded Group Quota Share]
			,[UEPR (Gross)]
			,[UEPR (Ceded)]
            ,[UEPR (Ceded) Group Quota Share]
			,[Gross Paid Losses]
			,[Paid Losses Ceded]
			,[Paid Losses Ceded Group Quota Share]
			,[Claims Handling Charge]
			,[Outstanding Losses (Gross)]
			,[Outstanding Losses (Ceded)]
			,[Outstanding Losses (Ceded) Group Quota Share]
			,[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
			,[DAC (Gross)]
			,[DAC (Ceded)]
			,[DAC (Ceded) Group Quota Share] 
			,[DAC (Ceded) Group Quota Share Bermuda]
			,[Gross Brokerage]
			,[Brokerage (Reinstatement)]
			,[Brokerage Ceded]
			,[Brokerage Ceded Group Quota Share]
			,[Brokerage Ceded Group Quota Share Bermuda]
			,[Gross Taxes Paid]
			,[Gross Taxes Paid (Reinstatement)]
			,[Taxes Paid (Ceded)]
			,[Miscellaneous Underwriting Adjustment]
			,[OSLR Gross (Closing Rate)]
			,[Externally Ceded OSLR (Closing Rate)]
			,[Internally Ceded OSLR (Closing Rate)]

	  FROM [tpc].[fct_technical_provisions]
     )  AS DataSource
  
  UNPIVOT ( measure_value FOR measure_type IN (
			[Gross Premiums Written]
			,[Reinstatement Premium]
			,[Premiums Ceded]
			,[Premiums Ceded Group Quota Share]
			,[UEPR (Gross)]
			,[UEPR (Ceded)]
            ,[UEPR (Ceded) Group Quota Share]
			,[Gross Paid Losses]
			,[Paid Losses Ceded]
			,[Paid Losses Ceded Group Quota Share]
			,[Claims Handling Charge]
			,[Outstanding Losses (Gross)]
			,[Outstanding Losses (Ceded)]
			,[Outstanding Losses (Ceded) Group Quota Share]
			
			,[IBNR (Gross)] 
			,[IBNR (Ceded)] 
			,[IBNR (Ceded) Group Quota Share]
			,[ULAE Reserve (Gross)]
			,[ULAE Reserve (Ceded)]
			
			,[DAC (Gross)]
			,[DAC (Ceded)]
			,[DAC (Ceded) Group Quota Share] 
			,[DAC (Ceded) Group Quota Share Bermuda]
			,[Gross Brokerage]
			,[Brokerage (Reinstatement)]
			,[Brokerage Ceded]
			,[Brokerage Ceded Group Quota Share]
			,[Brokerage Ceded Group Quota Share Bermuda]
			,[Gross Taxes Paid]
			,[Gross Taxes Paid (Reinstatement)]
			,[Taxes Paid (Ceded)]
			,[Miscellaneous Underwriting Adjustment]
			,[OSLR Gross (Closing Rate)]
			,[Externally Ceded OSLR (Closing Rate)]
			,[Internally Ceded OSLR (Closing Rate)]
      )) AS unpvt 
JOIN tpc.measure_type mt ON mt.measure_type_name = unpvt.measure_type AND mt.is_current = 1
