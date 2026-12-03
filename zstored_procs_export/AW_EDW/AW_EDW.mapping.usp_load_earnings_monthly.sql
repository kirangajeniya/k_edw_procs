-- Database: AW_EDW
-- Schema: mapping
-- Procedure: usp_load_earnings_monthly


CREATE PROCEDURE [mapping].[usp_load_earnings_monthly]
	@pi_accounting_period_key INT = 0
AS
BEGIN
	
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	
	DECLARE @vi_average_policy_term INT = 365

	IF (@pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0)
	BEGIN
		SELECT @pi_accounting_period_key = accounting_period_key 
		FROM AW_EDW.dbo.accounting_periods
		WHERE GETDATE() BETWEEN accounting_period_start_date AND accounting_period_end_date
	END;

	INSERT INTO AW_EDW.mapping.earnings
			(policy_mapping_key
			, policy_form_mapping_key
			, policy_section_detail_mapping_key
			, business_type_key
			, risk_code_mapping_key
			, accounting_period_key
			, days_total
			, days_passed
			, days_remaining
			, exchange_rate
			, currency_mapping_key
			, is_reversal
			, source_key
			, premium
			, total_deferred_acquisition_costs
			, average_policy_term
			, hash_value)
	SELECT txn.policy_mapping_key
			, txn.policy_form_mapping_key
			, txn.policy_section_detail_mapping_key
			, txn.business_type_key
			, txn.risk_code_mapping_key
			, txn.accounting_period_key
			, txn.days_total
			, txn.days_passed
			, txn.days_remaining
			, txn.exchange_rate
			, txn.currency_mapping_key
			, txn.is_reversal
			, txn.source_key
			, ISNULL(Premiums,0) premium
			, ISNULL(Deductions,0) total_deferred_acquisition_costs
			, @vi_average_policy_term
			, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(txn.policy_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.Premiums, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.currency_mapping_key,	0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.accounting_period_key,	0) AS VARCHAR(30))
					 ))),
				3, 32) has_value
	FROM ( 
		SELECT obtxn.policy_mapping_key
			, p.form_mapping_key AS policy_form_mapping_key
			, obtxn.policy_section_detail_mapping_key
			, p.business_type_key
			, obtxn.risk_code_mapping_key
			, obtxn.accounting_period_key
			, DATEDIFF(D, p.inception_date, p.expiry_date)+1 days_total
			, DATEDIFF(D, p.inception_date, ap.accounting_period_end_date)+1 days_passed
			, DATEDIFF(D, ap.accounting_period_end_date, p.expiry_date)+1 days_remaining
			, obtxn.exchange_rate
			, obtxn.currency_mapping_key
			, obtxn.is_reversal
			, obtxn.source_key
			, obtxn.transaction_amount
			, tt.external_group
		FROM AW_EDW.mapping.openbox_underwriting_transactions obtxn
			INNER JOIN AW_EDW.mapping.policies p
				ON obtxn.policy_mapping_key = p.policy_mapping_key
			INNER JOIN AW_EDW.mapping.transaction_types tt
				ON obtxn.transaction_type_mapping_key = tt.transaction_type_mapping_key
			INNER JOIN AW_EDW.mapping.policy_sections ps
				ON obtxn.policy_section_mapping_key = ps.policy_section_mapping_key
			INNER JOIN [AW_EDW].[mapping].[section_statuses] s
				ON ps.section_status_mapping_key = s.section_status_mapping_key
			INNER JOIN AW_EDW.dbo.accounting_periods ap
				ON obtxn.accounting_period_key = ap.accounting_period_key
			INNER JOIN AW_EDW.mapping.policy_statuses polstat
		ON p.policy_status_mapping_key = polstat.policy_status_mapping_key
			WHERE 1 = 1
			AND obtxn.accounting_period_key = @pi_accounting_period_key
			AND s.section_status_name IN ('Cancelled','Current','Endorsement Data Entry','Written')
			AND polstat.status_name IN  ('Booked','Cancelled','Endorsement Data Entry','Expired','Renewed','Written')
	) rawdata
	PIVOT
	(
		SUM(rawdata.transaction_amount)
		FOR rawdata.external_group IN (Premiums
			, Deductions)
	) txn
	LEFT JOIN AW_EDW.mapping.earnings e
		ON SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(txn.policy_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.Premiums, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.currency_mapping_key,	0) AS VARCHAR(30))
					+ CAST(ISNULL(txn.accounting_period_key,	0) AS VARCHAR(30))
					 ))),
				3, 32) = e.hash_value
				AND e.is_current = 1
	WHERE e.earnings_key IS NULL

		
	-- Create a record where there is none for this accounting period
	INSERT INTO AW_EDW.mapping.earnings
		(policy_mapping_key
		, policy_form_mapping_key
		, policy_section_detail_mapping_key
		, business_type_key
		, risk_code_mapping_key
		, accounting_period_key
		, days_total
		, days_passed
		, days_remaining
		, exchange_rate
		, currency_mapping_key
		, is_reversal
		, source_key
		, premium
		, total_deferred_acquisition_costs
		, average_policy_term
		, hash_value)
	SELECT e1.policy_mapping_key
		, e1.policy_form_mapping_key
		, e1.policy_section_detail_mapping_key
		, e1.business_type_key
		, e1.risk_code_mapping_key
		, @pi_accounting_period_key
		, DATEDIFF(D, p.inception_date, p.expiry_date)+1 days_total
		, DATEDIFF(D, p.inception_date, ap.accounting_period_end_date)+1 days_passed
		, DATEDIFF(D, ap.accounting_period_end_date, p.expiry_date)+1 days_remaining
		, e1.exchange_rate
		, e1.currency_mapping_key
		, e1.is_reversal
		, e1.source_key
		, e1.premium
		, e1.total_deferred_acquisition_costs
		, @vi_average_policy_term
		, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(e1.policy_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.premium, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.currency_mapping_key,	0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.accounting_period_key,	0) AS VARCHAR(30))
				))),
				3, 32)
	FROM AW_EDW.mapping.earnings e1
		INNER JOIN AW_EDW.mapping.policies p
			ON e1.policy_mapping_key = p.policy_mapping_key		
		LEFT JOIN AW_EDW.mapping.earnings e2
			ON e1.policy_mapping_key = e2.policy_mapping_key
			AND e1.policy_section_detail_mapping_key = e2.policy_section_detail_mapping_key
			AND e2.accounting_period_key = @pi_accounting_period_key
		INNER JOIN AW_EDW.dbo.accounting_periods ap
			ON ap.accounting_period_key = @pi_accounting_period_key
	WHERE e1.is_current = 1
	AND e2.accounting_period_key IS NULL
	
	------ SET THE UEPR_RATIO WHERE REQUIRED

	UPDATE AW_EDW.mapping.earnings
	SET uepr_ratio =  
		CASE 
			-- Risk attaching 
			WHEN policy_form_mapping_key = 4 AND business_type_key = 1
				THEN [AW_EDW].[dbo].[get_risk_attaching_uepr] (days_total, days_passed)
			ELSE [AW_EDW].[dbo].[get_nonrisk_attaching_uepr] (days_total, days_passed)
		END
	WHERE accounting_period_key = @pi_accounting_period_key
	AND uepr_ratio IS NULL

	-- Set the UEPR and associated values

	UPDATE e1
		SET e1.cumulative_unearned_premium = e1.premium * e1.uepr_ratio
		, e1.cumulative_earned_premium = e1.premium - (e1.premium * e1.uepr_ratio)
		, e1.cumulative_deferred_acquisition_costs = (1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs
		, e1.unearned_premium = CASE 
									WHEN COALESCE(e2.policy_mapping_key, 0) = 0 OR COALESCE(r1.policy_mapping_key, 0) != 0
										THEN e1.premium * e1.uepr_ratio
									ELSE (e2.cumulative_unearned_premium - (e1.premium * e1.uepr_ratio)) * -1
								END
		, e1.earned_premium = CASE 
									WHEN COALESCE(e2.policy_mapping_key, 0) = 0 OR COALESCE(r1.policy_mapping_key, 0) != 0
										THEN e1.premium - (e1.premium * e1.uepr_ratio)
									ELSE (e1.premium - (e1.premium * e1.uepr_ratio)) - e2.cumulative_earned_premium
								END
		, e1.deferred_acquisition_costs = CASE 
									WHEN COALESCE(e2.policy_mapping_key, 0) = 0 OR COALESCE(r1.policy_mapping_key, 0) != 0
										THEN (1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs
									ELSE ((1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs) - e2.cumulative_deferred_acquisition_costs
								END										
	FROM AW_EDW.mapping.earnings e1
		LEFT JOIN AW_EDW.mapping.earnings e2
			ON e1.policy_mapping_key = e2.policy_mapping_key
			AND e1.policy_section_detail_mapping_key = e2.policy_section_detail_mapping_key
			AND e1.risk_code_mapping_key = e2.risk_code_mapping_key
			AND e2.accounting_period_key = @pi_accounting_period_key - 1
			AND e2.is_current = 1
		LEFT JOIN AW_EDW.mapping.earnings r1
			ON e1.policy_mapping_key = r1.policy_mapping_key
			AND e1.policy_section_detail_mapping_key = r1.policy_section_detail_mapping_key
			AND e1.risk_code_mapping_key = r1.risk_code_mapping_key
			AND e1.accounting_period_key = r1.accounting_period_key
			AND r1.is_reversal = 1
	WHERE e1.accounting_period_key = @pi_accounting_period_key

	-- Set reversal values

	UPDATE r1
		SET r1.premium = CASE COALESCE(e1.cumulative_earned_premium,0)
							WHEN 0
								THEN 0
							ELSE r1.premium
						END
		, r1.cumulative_unearned_premium = COALESCE(e1.cumulative_unearned_premium,0)
		, r1.cumulative_earned_premium = COALESCE(e1.cumulative_earned_premium,0)
		, r1.cumulative_deferred_acquisition_costs = COALESCE(e1.cumulative_deferred_acquisition_costs,0)
		, r1.unearned_premium = COALESCE(e1.cumulative_unearned_premium,0) * -1
		, r1.earned_premium = COALESCE(e1.cumulative_earned_premium,0) * -1
		, r1.deferred_acquisition_costs = COALESCE(e1.cumulative_deferred_acquisition_costs,0) * -1
	FROM AW_EDW.mapping.earnings r1
		LEFT JOIN AW_EDW.mapping.earnings e1
			ON e1.policy_mapping_key = r1.policy_mapping_key
			AND e1.policy_section_detail_mapping_key = r1.policy_section_detail_mapping_key
			AND e1.risk_code_mapping_key = r1.risk_code_mapping_key
			AND e1.accounting_period_key = @pi_accounting_period_key - 1
			AND e1.is_current = 1
	WHERE r1.accounting_period_key = @pi_accounting_period_key
	AND r1.is_reversal = 1
	
	IF EXISTS (SELECT * FROM AW_EDW.mapping.earnings WHERE accounting_period_key = @pi_accounting_period_key)
	BEGIN
		UPDATE AW_EDW.mapping.earnings
		SET is_current = 0
		WHERE is_current = 1
		AND accounting_period_key < @pi_accounting_period_key
		OR is_reversal = 1
		AND accounting_period_key = @pi_accounting_period_key
	END 
	
	

END



