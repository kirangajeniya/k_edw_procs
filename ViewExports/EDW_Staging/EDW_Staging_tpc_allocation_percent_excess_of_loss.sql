


CREATE VIEW [tpc].[allocation_percent_excess_of_loss]
AS

SELECT	detail.[process_period_key],
		detail.[distribution_channel_key],
		detail.[year_of_account_key],
		detail.[original_currency_key], 
		detail.[solvency_class_mapping_key],
		detail.[t2_line_of_business_key],
		detail.[t9_property_casualty_split_key],
		detail.[policy_key],
		detail.[branch_key],
		detail.[department_year_of_account_key],
		detail.[assured_key],
		detail.[segmental_class_mapping_key],
		detail.[solvency_country_key],
		premiums_ceded_allocation_percent = CASE agg.[Gross Premiums Written] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[Gross Premiums Written] / agg.[Gross Premiums Written]) END,
		change_in_uepr_ceded_allocation_percent = CASE agg.[UEPR (Gross)] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[UEPR (Gross)] / agg.[UEPR (Gross)]) END
FROM
	(
	SELECT fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,fdv.[solvency_class_mapping_key]
		  ,dyoa.[t2_line_of_business_key]
		  ,cob.[t9_property_casualty_split_key]
		  ,SUM(fdv.[Gross Premiums Written]) [Gross Premiums Written]
		  ,SUM(fdv.[UEPR (Gross)]) [UEPR (Gross)]
	FROM tpc.fct_finance_data_view fdv
	JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
	JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
	JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
	GROUP BY fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,fdv.[solvency_class_mapping_key]
		  ,dyoa.[t2_line_of_business_key]
		  ,cob.[t9_property_casualty_split_key]
      ) agg 
JOIN
	(
	SELECT fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,fdv.[solvency_class_mapping_key]
		  ,dyoa.[t2_line_of_business_key]
		  ,cob.[t9_property_casualty_split_key]
		  ,fdv.[policy_key]
		  ,fdv.[branch_key]
		  ,fdv.[department_year_of_account_key]
		  ,fdv.[Gross Premiums Written]
		  ,fdv.[UEPR (Gross)]
		  ,fdv.[assured_key]
		  ,fdv.[segmental_class_mapping_key]
		  ,fdv.[solvency_country_key]
	FROM tpc.fct_finance_data_view fdv
	JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
	JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
	JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
	) detail ON detail.[process_period_key] = agg.process_period_key
		  AND detail.[distribution_channel_key] = agg.distribution_channel_key
		  AND detail.[year_of_account_key] = agg.year_of_account_key
		  AND detail.[original_currency_key] = agg.original_currency_key
		  AND detail.[solvency_class_mapping_key] = agg.[solvency_class_mapping_key]
		  AND detail.[t2_line_of_business_key] = agg.t2_line_of_business_key
		  AND detail.[t9_property_casualty_split_key] = agg.[t9_property_casualty_split_key]


