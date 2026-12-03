



CREATE VIEW tpc.allocation_percent_bulk_ibnr_adjustment
AS

SELECT	detail.[process_period_key],
		detail.[distribution_channel_key],
		detail.[year_of_account_key],
		detail.[original_currency_key], 
		detail.[class_of_business_key],
		detail.[t2_line_of_business_key],
		detail.[policy_key],
		detail.[branch_key],
		detail.[department_year_of_account_key],
		detail.[solvency_class_mapping_key],
		detail.[assured_key],
		detail.[segmental_class_mapping_key],
		detail.[solvency_country_key],
		change_in_ibnr_gross_allocation_percent = CASE agg.[IBNR (Gross)] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[IBNR (Gross)] / agg.[IBNR (Gross)]) END,
		change_in_ibnr_ceded_allocation_percent = CASE agg.[IBNR (Ceded)] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[IBNR (Ceded)] / agg.[IBNR (Ceded)]) END,
		change_in_ibnr_ceded_group_quota_share_allocation_percent = CASE agg.[IBNR (Ceded) Group Quota Share] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[IBNR (Ceded) Group Quota Share] / agg.[IBNR (Ceded) Group Quota Share]) END,
		change_in_ulae_reserve_gross_allocation_percent = CASE agg.[ULAE Reserve (Gross)] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[ULAE Reserve (Gross)] / agg.[ULAE Reserve (Gross)]) END,
		change_in_ulae_reserve_ceded_allocation_percent = CASE agg.[ULAE Reserve (Ceded)] WHEN 0 THEN 0 ELSE CONVERT(DECIMAL(19,11), detail.[ULAE Reserve (Ceded)] / agg.[ULAE Reserve (Ceded)]) END
FROM
	(
	SELECT fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,cob.[class_of_business_key]
		  ,dyoa.[t2_line_of_business_key]
	  	  ,SUM(fdv.[IBNR (Gross)]) [IBNR (Gross)]
		  ,SUM(fdv.[IBNR (Ceded)]) [IBNR (Ceded)]
		  ,SUM(fdv.[IBNR (Ceded) Group Quota Share]) [IBNR (Ceded) Group Quota Share]
		  ,SUM(fdv.[ULAE Reserve (Gross)]) [ULAE Reserve (Gross)]
		  ,SUM(fdv.[ULAE Reserve (Ceded)]) [ULAE Reserve (Ceded)]
	FROM tpc.fct_finance_data_view fdv
	JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
	JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
	JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
	GROUP BY fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,cob.[class_of_business_key]
		  ,dyoa.[t2_line_of_business_key]
      ) agg 
JOIN
	(
	SELECT fdv.[process_period_key]
		  ,brn.[distribution_channel_key]
		  ,fdv.[year_of_account_key]
		  ,fdv.[original_currency_key]
		  ,cob.[class_of_business_key]
		  ,dyoa.[t2_line_of_business_key]
		  ,fdv.[policy_key]
		  ,fdv.[branch_key]
		  ,fdv.[department_year_of_account_key]
		  ,fdv.[solvency_class_mapping_key]
		  ,fdv.[assured_key]
		  ,fdv.[segmental_class_mapping_key]
		  ,fdv.[solvency_country_key]
		  ,fdv.[IBNR (Gross)]
		  ,fdv.[IBNR (Ceded)]
		  ,fdv.[IBNR (Ceded) Group Quota Share]
		  ,fdv.[ULAE Reserve (Gross)]
		  ,fdv.[ULAE Reserve (Ceded)]
	FROM tpc.fct_finance_data_view fdv
	JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
	JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
	JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
	) detail ON detail.[process_period_key] = agg.process_period_key
		  AND detail.[distribution_channel_key] = agg.distribution_channel_key
		  AND detail.[year_of_account_key] = agg.year_of_account_key
		  AND detail.[original_currency_key] = agg.original_currency_key
		  AND detail.[class_of_business_key] = agg.[class_of_business_key]
		  AND detail.[t2_line_of_business_key] = agg.t2_line_of_business_key
