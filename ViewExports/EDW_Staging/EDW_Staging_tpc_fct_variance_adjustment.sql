

CREATE VIEW [tpc].[fct_variance_adjustment]
AS

SELECT	MIN(variance_adjustment_key) variance_adjustment_key
		--By aggregating up to avoid creating super-sparse records we cannot retain individual IDs
		--Retaining the minimum Id may be more useful than it is confusing
		,[data_source_key]
		,[process_period_key]
		,[year_of_account_key]
		,[distribution_channel_key]
		,[t9_property_casualty_split_key]
		,[t2_line_of_business_key]
		,[policy_key]
		,[original_currency_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[solvency_class_mapping_key]
		,[assured_key]
		,[segmental_class_mapping_key]
        ,[solvency_country_key]
		,CONVERT(numeric(19,4), SUM([Gross Premiums Written])) [Gross Premiums Written]
		,CONVERT(numeric(19,4), SUM([Reinstatement Premium])) [Reinstatement Premium]
		,CONVERT(numeric(19,4), SUM([Premiums Ceded])) [Premiums Ceded]
		,CONVERT(numeric(19,4), SUM([Premiums Ceded Group Quota Share])) [Premiums Ceded Group Quota Share]
		,CONVERT(numeric(19,4), SUM([UEPR (Gross)])) [UEPR (Gross)]
		,CONVERT(numeric(19,4), SUM([UEPR (Ceded)])) [UEPR (Ceded)]
		,CONVERT(numeric(19,4), SUM([UEPR (Ceded) Group Quota Share])) [UEPR (Ceded) Group Quota Share]
		,CONVERT(numeric(19,4), SUM([Gross Paid Losses])) [Gross Paid Losses]
		,CONVERT(numeric(19,4), SUM([Paid Losses Ceded])) [Paid Losses Ceded]
		,CONVERT(numeric(19,4), SUM([Paid Losses Ceded Group Quota Share])) [Paid Losses Ceded Group Quota Share]
		,CONVERT(numeric(19,4), SUM([Claims Handling Charge])) [Claims Handling Charge]
		,CONVERT(numeric(19,4), SUM([Outstanding Losses (Gross)])) [Outstanding Losses (Gross)]
		,CONVERT(numeric(19,4), SUM([Outstanding Losses (Ceded)])) [Outstanding Losses (Ceded)]
		,CONVERT(numeric(19,4), SUM([Outstanding Losses (Ceded) Group Quota Share])) [Outstanding Losses (Ceded) Group Quota Share]
		,CONVERT(numeric(19,4), SUM([IBNR (Gross)])) [IBNR (Gross) - Excl Major Loss] 
		,CONVERT(numeric(19,4), SUM([IBNR (Gross)])) [IBNR (Gross)] 
		,CONVERT(numeric(19,4), SUM([IBNR (Ceded)])) [IBNR (Ceded) - Excl Major Loss] 
		,CONVERT(numeric(19,4), SUM([IBNR (Ceded)])) [IBNR (Ceded)] 
		,CONVERT(numeric(19,4), SUM([IBNR (Ceded) Group Quota Share])) [IBNR (Ceded) Group Quota Share]
		,CONVERT(numeric(19,4), SUM([IBNR (Ceded) Group Quota Share])) [IBNR (Ceded) Group Quota Share - Excl Major Loss]
		,CONVERT(numeric(19,4), SUM([ULAE Reserve (Gross)])) [ULAE Reserve (Gross)]
		,CONVERT(numeric(19,4), SUM([ULAE Reserve (Ceded)])) [ULAE Reserve (Ceded)]
		,CONVERT(numeric(19,4), SUM([DAC (Gross)])) [DAC (Gross)]
		,CONVERT(numeric(19,4), SUM([DAC (Ceded)])) [DAC (Ceded)]
		,CONVERT(numeric(19,4), SUM([DAC (Ceded) Group Quota Share] )) [DAC (Ceded) Group Quota Share] 
		,CONVERT(numeric(19,4), SUM([DAC (Ceded) Group Quota Share Bermuda])) [DAC (Ceded) Group Quota Share Bermuda]
		,CONVERT(numeric(19,4), SUM([Gross Brokerage])) [Gross Brokerage]
		,CONVERT(numeric(19,4), SUM([Brokerage (Reinstatement)])) [Brokerage (Reinstatement)]
		,CONVERT(numeric(19,4), SUM([Brokerage Ceded])) [Brokerage Ceded]
		,CONVERT(numeric(19,4), SUM([Brokerage Ceded Group Quota Share])) [Brokerage Ceded Group Quota Share]
		,CONVERT(numeric(19,4), SUM([Brokerage Ceded Group Quota Share Bermuda])) [Brokerage Ceded Group Quota Share Bermuda]
		,CONVERT(numeric(19,4), SUM([Gross Taxes Paid])) [Gross Taxes Paid]
		,CONVERT(numeric(19,4), SUM([Gross Taxes Paid (Reinstatement)])) [Gross Taxes Paid (Reinstatement)]
		,CONVERT(numeric(19,4), SUM([Taxes Paid (Ceded)])) [Taxes Paid (Ceded)]
		,CONVERT(numeric(19,4), SUM([Miscellaneous Underwriting Adjustment])) [Miscellaneous Underwriting Adjustment]
		,CONVERT(numeric(19,4), SUM([OSLR Gross (Closing Rate)])) [OSLR Gross (Closing Rate)]
		,CONVERT(numeric(19,4), SUM([Externally Ceded OSLR (Closing Rate)])) [Externally Ceded OSLR (Closing Rate)]
		,CONVERT(numeric(19,4), SUM([Internally Ceded OSLR (Closing Rate)])) [Internally Ceded OSLR (Closing Rate)]
FROM (
	SELECT [variance_adjustment_key]
		  ,va.[data_source_key]
		  ,va.[process_period_key]
		  ,va.[year_of_account_key]
		  ,va.[distribution_channel_key]
		  ,va.[t9_property_casualty_split_key]
		  ,va.[t2_line_of_business_key]
		  ,apva.branch_key
		  ,apva.department_year_of_account_key
		  ,apva.original_currency_key
		  ,apva.policy_key
		  ,apva.solvency_class_mapping_key
		  ,apva.[assured_key]
		  ,apva.[segmental_class_mapping_key]
		  ,apva.[solvency_country_key]
		  ,va.[measure_value] * apva.allocation_percent [measure_value]
		  ,mt.[measure_type_name]
	FROM [tpc].[fct_eav_variance_adjustment] va
	JOIN [tpc].[measure_type] mt ON va.measure_type_key = mt.measure_type_key
	LEFT JOIN [tpc].[allocation_percent_variance_adjustment] apva 
			ON va.[measure_type_key] = apva.measure_type_key
		  AND va.[process_period_key] = apva.process_period_key
		  AND va.[year_of_account_key] = apva.year_of_account_key
		  AND va.[distribution_channel_key] = apva.distribution_channel_key
		  AND va.[t9_property_casualty_split_key] = apva.t9_property_casualty_split_key
		  AND va.[t2_line_of_business_key] = apva.t2_line_of_business_key
     )  AS DataSource
  
PIVOT	(	SUM(measure_value) FOR measure_type_name IN (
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
      )) AS pvt 
GROUP BY [data_source_key]
		,[process_period_key]
		,[year_of_account_key]
		,[distribution_channel_key]
		,[t2_line_of_business_key]
		,[t9_property_casualty_split_key] 
		,[policy_key]
		,[original_currency_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[solvency_class_mapping_key]
		,[assured_key]
		,[segmental_class_mapping_key]
        ,[solvency_country_key]



