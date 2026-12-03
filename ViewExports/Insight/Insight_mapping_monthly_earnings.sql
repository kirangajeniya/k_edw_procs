

	CREATE VIEW [mapping].[monthly_earnings]
	AS
	
	WITH cte_dates (policy_reference
		, policy_mapping_key
		, accounting_period_key
		, accounting_period_code
		, uepr_ratio
		, prev_uepr_ratio) AS 
	(
	SELECT DISTINCT pol.policy_reference
		, obtxn.policy_mapping_key
		, ap.accounting_period_key
		, ap.accounting_period_code
		, CASE
			WHEN pol.form_mapping_key = 4 AND pol.business_type_key = 1
				THEN [Insight].[dbo].[get_risk_attaching_uepr] (DATEDIFF(D, pol.inception_date, pol.expiry_date)+1, DATEDIFF(D, pol.inception_date, ap.accounting_period_end_date)+1)
				ELSE [Insight].[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(D, pol.inception_date, pol.expiry_date)+1, DATEDIFF(D, pol.inception_date, ap.accounting_period_end_date)+1)
			END uepr_ratio
		, CASE
			WHEN pol.form_mapping_key = 4 AND pol.business_type_key = 1 AND ap2.accounting_period_key = (ap.accounting_period_key - 1)
				THEN [Insight].[dbo].[get_risk_attaching_uepr] (DATEDIFF(D, pol.inception_date, pol.expiry_date)+1, DATEDIFF(D, pol.inception_date, ap2.accounting_period_end_date)+1)
			WHEN pol.business_type_key = 2 AND ap2.accounting_period_key = (ap.accounting_period_key - 1)
				THEN [Insight].[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(D, pol.inception_date, pol.expiry_date)+1, DATEDIFF(D, pol.inception_date, ap2.accounting_period_end_date)+1)
			ELSE 0
		END prev_uepr_ratio
	FROM Insight.mapping.openbox_underwriting_transactions obtxn
		INNER JOIN Insight.mapping.policies pol	
			ON obtxn.policy_mapping_key = pol.policy_mapping_key
		CROSS JOIN Insight.dbo.accounting_periods ap
		INNER JOIN Insight.dbo.accounting_periods ap2
			ON ap2.accounting_period_key = ap.accounting_period_key - 1
	WHERE ap.accounting_period_start_date >= pol.inception_date
	AND ap.accounting_period_end_date <= CASE 
											WHEN GETDATE() < pol.expiry_date
												THEN DATEADD(d,365, pol.expiry_date)
												ELSE DATEADD(d,365, GETDATE())
											END
	)

	,cte_txns (accounting_period_key
		, policy_mapping_key
		, inception_date
		, expiry_date
		, accounting_period_end_date
		, currency_code
		, currency_mapping_key
		, exchange_rate
		, premiums
		, deductions) 
	AS (
	SELECT accounting_period_key
		, policy_mapping_key
		, inception_date
		, expiry_date
		, accounting_period_end_date
		, currency_code
		, currency_mapping_key
		, exchange_rate
		, ISNULL(Premiums, 0) premiums
		, ISNULL(Deductions, 0) deductions
	FROM (	
	SELECT obtxn.accounting_period_key
		, obtxn.policy_mapping_key
		, CASE is_reversal
			WHEN 1 
				THEN obtxn.transaction_amount * -1
				ELSE obtxn.transaction_amount
			END transaction_amount
		, pol.inception_date
		, pol.expiry_date
		, tt.external_group
		, ap.accounting_period_end_date
		, c.currency_code
		, obtxn.currency_mapping_key
		, obtxn.exchange_rate
	FROM Insight.mapping.openbox_underwriting_transactions obtxn
		INNER JOIN Insight.mapping.transaction_types tt
			ON obtxn.transaction_type_mapping_key = tt.transaction_type_mapping_key
		INNER JOIN Insight.mapping.policies pol
			ON obtxn.policy_mapping_key = pol.policy_mapping_key
		INNER JOIN Insight.dbo.accounting_periods ap
			ON obtxn.accounting_period_key = ap.accounting_period_key
		INNER JOIN Insight.mapping.currencies c
			ON obtxn.currency_mapping_key = c.currency_mapping_key
		INNER JOIN Insight.dbo.accounting_periods ap2
			ON ap2.accounting_period_key = ap.accounting_period_key - 1
		INNER JOIN Insight.mapping.policy_sections ps
					ON obtxn.policy_section_mapping_key = ps.policy_section_mapping_key
		INNER JOIN [Insight].[mapping].[section_statuses] s
					ON ps.section_status_mapping_key = s.section_status_mapping_key
		INNER JOIN Insight.mapping.policy_statuses polstat
			ON pol.policy_status_mapping_key = polstat.policy_status_mapping_key	
	WHERE 1 = 1
	AND obtxn.accounting_period_key BETWEEN Insight.dbo.get_accounting_period_key_from_date(pol.inception_date) AND Insight.dbo.get_accounting_period_key_from_date(GETDATE())
	AND s.section_status_name IN ('Cancelled','Current','Endorsement Data Entry','Written')
	AND polstat.status_name IN  ('Booked','Cancelled','Endorsement Data Entry','Expired','Renewed','Written')
	AND obtxn.is_reversal = 0
	) rawdata
	PIVOT
	(
		SUM(rawdata.transaction_amount)
		FOR rawdata.external_group IN (Premiums
			, Deductions)
	) txn)

	, cte_ranges (from_accounting_period_key
		, to_accounting_period_key
		, policy_mapping_key
		, currency_mapping_key
		, exchange_rate
		, premiums
		, deductions)
	AS(
	SELECT t1.accounting_period_key
		, ISNULL(t2.accounting_period_key, t1.accounting_period_key + 25) - 1 to_accounting_period_key
		, t1.policy_mapping_key
		, t1.currency_mapping_key
		, t1.exchange_rate
		, t1.premiums
		, t1.deductions
	FROM (
	SELECT ROW_NUMBER() OVER (PARTITION BY cte_txns.policy_mapping_key ORDER BY cte_txns.accounting_period_key) rn
		, accounting_period_key
		, policy_mapping_key
		, currency_mapping_key
		, exchange_rate
		, premiums
		, deductions
	FROM cte_txns
	) t1
	LEFT OUTER JOIN 
		(SELECT ROW_NUMBER() OVER (PARTITION BY cte_txns.policy_mapping_key ORDER BY cte_txns.accounting_period_key) rn
		, accounting_period_key
		, policy_mapping_key
		, currency_mapping_key
		, exchange_rate
		, premiums
		, deductions
	FROM cte_txns) t2
	ON t1.policy_mapping_key = t2.policy_mapping_key
	AND t1.rn + 1 = t2.rn)


	SELECT d.policy_reference
		, d.policy_mapping_key
		, d.accounting_period_key
		, d.uepr_ratio
		, r.currency_mapping_key
		, r.exchange_rate
		, r.premiums
		, r.deductions
		, CASE 
			WHEN r.premiums = p.premiums 
				THEN 0		
			WHEN p.premiums IS NULL
				THEN r.premiums
			WHEN r.premiums <> p.premiums
				THEN r.premiums - p.premiums 
			ELSE 0
		END cumulative_premiums
		, CASE 
			WHEN r.deductions = p.deductions 
				THEN 0		
			WHEN p.deductions IS NULL
				THEN r.deductions
			WHEN r.deductions <> p.deductions
				THEN r.deductions - p.deductions 
			ELSE 0
		END cumulative_deductions
		, CASE 
			WHEN r.premiums = p.premiums 
				THEN (r.premiums * (1-d.uepr_ratio)) - (r.premiums * (1-p.uepr_ratio))			
			WHEN p.premiums IS NULL
				THEN (r.premiums * (1-d.uepr_ratio))
			ELSE (r.premiums * (1-d.uepr_ratio)) - (p.premiums * (1-p.uepr_ratio))
		END earned
		, CASE 
			WHEN r.premiums = p.premiums 
				THEN (r.premiums * (d.uepr_ratio)) - (r.premiums * (p.uepr_ratio))			
			WHEN p.premiums IS NULL
				THEN (r.premiums * (d.uepr_ratio))
			ELSE (r.premiums * (d.uepr_ratio)) - (p.premiums * (p.uepr_ratio))
		END unearned
		, CASE 
			WHEN r.deductions = p.deductions 
				THEN (r.deductions * (1 - d.uepr_ratio)) - (r.deductions * (1 - p.uepr_ratio))			
			WHEN p.premiums IS NULL
				THEN (r.deductions * (1 - d.uepr_ratio))
			ELSE (r.deductions * (1 - d.uepr_ratio)) - (p.deductions * (1 - p.uepr_ratio))
		END deferred_acquisition_costs
		, (r.premiums * (1-d.uepr_ratio)) cumulative_earned
		, (r.premiums * (d.uepr_ratio)) cumulative_unearned
		, (r.deductions * (1-d.uepr_ratio)) cumulative_deferred_acquisition_costs
		
	FROM cte_dates d
	INNER JOIN cte_ranges r
		ON r.policy_mapping_key = d.policy_mapping_key
	LEFT JOIN (
		SELECT d.policy_reference
			, d.policy_mapping_key
			, d.accounting_period_key
			, d.uepr_ratio
			, r.premiums
			, r.deductions
		FROM cte_dates d
		INNER JOIN cte_ranges r
			ON r.policy_mapping_key = d.policy_mapping_key
		WHERE d.accounting_period_key BETWEEN r.from_accounting_period_key AND r.to_accounting_period_key
	) p
		ON d.policy_mapping_key = p.policy_mapping_key
		AND d.accounting_period_key = p.accounting_period_key + 1	
	WHERE d.accounting_period_key BETWEEN r.from_accounting_period_key AND r.to_accounting_period_key;




