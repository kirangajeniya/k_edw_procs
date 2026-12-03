
CREATE VIEW tpc.allocation_percent_variance_adjustment
AS

SELECT	detail.[process_period_key],
		detail.[measure_type_key],
		detail.[distribution_channel_key],
		detail.[year_of_account_key], 
		detail.[t9_property_casualty_split_key],
		detail.[t2_line_of_business_key],
		detail.[policy_key],
		detail.[original_currency_key],
		detail.[branch_key],
		detail.[department_year_of_account_key],
		detail.[solvency_class_mapping_key],
		detail.[assured_key],
		detail.[segmental_class_mapping_key],
		detail.[solvency_country_key],
		allocation_percent =	CASE agg.agg_measure_value
								WHEN 0
								THEN CONVERT(DECIMAL(19,11), detail.gwp / agg.agg_gwp)
								ELSE CONVERT(DECIMAL(19,11), detail.measure_value / agg.agg_measure_value)
								END
FROM
	(
	SELECT edw.[process_period_key]
		  ,edw.[measure_type_key]
		  ,edw.[distribution_channel_key]
		  ,edw.[year_of_account_key]
		  ,edw.[t9_property_casualty_split_key]
		  ,edw.[t2_line_of_business_key]
		  ,SUM(edw.[gwp]) [agg_gwp]
		  ,SUM(edw.[measure_value]) [agg_measure_value]
		  ,SUM(edw.[row_count]) [agg_row_count]
	FROM
		(
		SELECT fdv.[process_period_key]
			  ,fdv.[measure_type_key]
			  ,brn.[distribution_channel_key]
			  ,fdv.[year_of_account_key]
			  ,cob.[t9_property_casualty_split_key]
			  ,dyoa.[t2_line_of_business_key]
			  ,fdv.gwp
			  ,fdv.[measure_value]
			  ,1 [row_count]
		FROM tpc.fct_eav_finance_data_view fdv
		JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
		JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
		JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
		UNION ALL
		SELECT esia.[process_period_key]
			  ,esia.[measure_type_key]
			  ,brn.[distribution_channel_key]
			  ,esia.[year_of_account_key]
			  ,cob.[t9_property_casualty_split_key]
			  ,dyoa.[t2_line_of_business_key]
			  ,CONVERT(DECIMAL(19,4), 0.0)
			  ,(esia.[measure_value]) [agg_measure_value]
			  ,0 [agg_row_count]
		FROM tpc.fct_eav_event_specific_ibnr_adjustment esia
		JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = esia.department_year_of_account_key
		JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
		JOIN tpc.branch brn ON brn.branch_key = esia.branch_key
		) edw
		GROUP BY edw.[process_period_key]
			  ,edw.[measure_type_key]
			  ,edw.[distribution_channel_key]
			  ,edw.[year_of_account_key]
			  ,edw.[t9_property_casualty_split_key]
			  ,edw.[t2_line_of_business_key]
	) agg
JOIN
	(
	SELECT edw.[process_period_key]
			  ,edw.[measure_type_key]
			  ,edw.[distribution_channel_key]
			  ,edw.[year_of_account_key]
			  ,edw.[original_currency_key]
			  ,edw.[t9_property_casualty_split_key]
			  ,edw.[t2_line_of_business_key]
			  ,edw.[policy_key]
			  ,edw.[branch_key]
			  ,edw.[department_year_of_account_key]
			  ,edw.[solvency_class_mapping_key]
			  ,edw.[assured_key]
			  ,edw.[segmental_class_mapping_key]
			  ,edw.[solvency_country_key]
			  ,CONVERT(DECIMAL(19,4), SUM(edw.[gwp])) [gwp]
			  ,CONVERT(DECIMAL(19,4), SUM(edw.[measure_value])) [measure_value]
	FROM 
		(
		SELECT fdv.[process_period_key]
			  ,fdv.[measure_type_key]
			  ,brn.[distribution_channel_key]
			  ,fdv.[year_of_account_key]
			  ,fdv.[original_currency_key]
			  ,cob.[t9_property_casualty_split_key]
			  ,dyoa.[t2_line_of_business_key]
			  ,fdv.[policy_key]
			  ,fdv.[branch_key]
			  ,fdv.[department_year_of_account_key]
			  ,fdv.[solvency_class_mapping_key]
			  ,fdv.[assured_key]
			  ,fdv.[segmental_class_mapping_key]
			  ,fdv.[solvency_country_key]
			  ,fdv.[gwp]
			  ,fdv.[measure_value]
		FROM tpc.fct_eav_finance_data_view fdv
		JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
		JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
		JOIN tpc.branch brn ON brn.branch_key = fdv.branch_key
		UNION ALL
		SELECT esia.[process_period_key]
			  ,esia.[measure_type_key]
			  ,brn.[distribution_channel_key]
			  ,esia.[year_of_account_key]
			  ,esia.[original_currency_key]
			  ,cob.[t9_property_casualty_split_key]
			  ,dyoa.[t2_line_of_business_key]
			  ,esia.[policy_key]
			  ,esia.[branch_key]
			  ,esia.[department_year_of_account_key]
			  ,esia.[solvency_class_mapping_key]
			  ,esia.[assured_key]
			  ,esia.[segmental_class_mapping_key]
			  ,esia.[solvency_country_key]
			  ,CONVERT(DECIMAL(19,4), 0.0)
			  ,esia.[measure_value]
		FROM tpc.fct_eav_event_specific_ibnr_adjustment esia
		JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = esia.department_year_of_account_key
		JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
		JOIN tpc.branch brn ON brn.branch_key = esia.branch_key
		) edw
		GROUP BY edw.[process_period_key]
			  ,edw.[measure_type_key]
			  ,edw.[distribution_channel_key]
			  ,edw.[year_of_account_key]
			  ,edw.[original_currency_key]
			  ,edw.[t9_property_casualty_split_key]
			  ,edw.[t2_line_of_business_key]
			  ,edw.[policy_key]
			  ,edw.[branch_key]
			  ,edw.[department_year_of_account_key]
			  ,edw.[solvency_class_mapping_key]
			  ,edw.[assured_key]
			  ,edw.[segmental_class_mapping_key]
			  ,edw.[solvency_country_key]
	  ) detail ON detail.[process_period_key] = agg.process_period_key
		  AND detail.[measure_type_key] = agg.measure_type_key
		  AND detail.[distribution_channel_key] = agg.distribution_channel_key
		  AND detail.[year_of_account_key] = agg.year_of_account_key
		  AND detail.[t9_property_casualty_split_key] = agg.[t9_property_casualty_split_key]
		  AND detail.[t2_line_of_business_key] = agg.t2_line_of_business_key
--WHERE agg.agg_measure_value = 0 OR detail.measure_value != 0
WHERE not (detail.gwp = 0 AND detail.measure_value = 0)
