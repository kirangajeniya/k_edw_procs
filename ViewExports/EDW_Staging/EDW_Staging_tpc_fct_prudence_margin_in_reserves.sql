

CREATE VIEW tpc.fct_prudence_margin_in_reserves
AS
	SELECT	pmir.prudence_margin_in_reserves_key,
			detail.[data_source_key],
			detail.[source_identity_key],
			detail.[process_period_key],
			detail.[branch_key],
			detail.[department_year_of_account_key],
			detail.[year_of_account_key],
			detail.[original_currency_key],
			detail.[policy_key],
			detail.[solvency_class_mapping_key],
			detail.[assured_key],
			detail.[segmental_class_mapping_key],
			detail.[solvency_country_key],
		    detail.[distribution_channel_key],
			detail.[class_of_business_key],
			[1137 Gross Prudence Margin In Reserves] = pmir.gross_prudence_margin_in_reserves * (detail.[1136 Reserved Claims on EP]/NULLIF(agg.[1136 Reserved Claims on EP],0)),
			[1171 Ceded Prudence Margin In Reserves] = -(pmir.gross_prudence_margin_in_reserves-pmir.net_prudence_margin_in_reserves)*(detail.[1170 Reserves on Ceded Claims on EP]/NULLIF(agg.[1170 Reserves on Ceded Claims on EP],0))
	FROM tpc.prudence_margin_in_reserves pmir
	JOIN
	(
		SELECT	tp.process_period_key,
				tp.year_of_account_key,
				br.distribution_channel_key,
				dyoa.class_of_business_key,
				[1136 Reserved Claims on EP] = SUM(tp.[1136 Reserved Claims on EP]),
				[1170 Reserves on Ceded Claims on EP] = SUM(tp.[1170 Reserves on Ceded Claims on EP])
		FROM	tpc.fct_technical_provisions tp
		JOIN	tpc.branch br ON tp.branch_key = br.branch_key
		JOIN	tpc.department_year_of_account dyoa ON tp.department_year_of_account_key = dyoa.department_year_of_account_key
		GROUP BY tp.process_period_key,
				tp.year_of_account_key,
				br.distribution_channel_key,
				dyoa.class_of_business_key
	) agg ON	agg.process_period_key = pmir.process_period_key
			AND agg.year_of_account_key = pmir.year_of_account_key
			AND	agg.distribution_channel_key = pmir.distribution_channel_key
			AND	agg.class_of_business_key = pmir.class_of_business_key
	JOIN		
	(
		SELECT	tp.[data_source_key],
				tp.[source_identity_key],
				tp.[process_period_key],
				tp.[branch_key],
				tp.[department_year_of_account_key],
				tp.[year_of_account_key],
				tp.[original_currency_key],
				tp.[policy_key],
				tp.[solvency_class_mapping_key],
				tp.[assured_key],
				tp.[segmental_class_mapping_key],
				tp.[solvency_country_key],
			    br.[distribution_channel_key],
				dyoa.[class_of_business_key],
				tp.[1136 Reserved Claims on EP],
				tp.[1170 Reserves on Ceded Claims on EP]
		FROM	tpc.fct_technical_provisions tp
		JOIN	tpc.branch br ON tp.branch_key = br.branch_key
		JOIN	tpc.department_year_of_account dyoa ON tp.department_year_of_account_key = dyoa.department_year_of_account_key
	) detail ON agg.process_period_key = detail.process_period_key
			AND agg.year_of_account_key = detail.year_of_account_key
			AND	agg.distribution_channel_key = detail.distribution_channel_key
			AND	agg.class_of_business_key = detail.class_of_business_key
	WHERE pmir.is_current = 1;
		

