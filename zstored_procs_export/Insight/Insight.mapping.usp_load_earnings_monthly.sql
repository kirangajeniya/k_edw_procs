-- Database: Insight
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

	IF OBJECT_ID('tempdb..#e') IS NOT NULL
	BEGIN
		DROP TABLE #e
	END
	
	CREATE TABLE #e (
		earnings_key INT,
		policy_mapping_key INT NULL,
		policy_form_mapping_key INT NULL,
		policy_section_detail_mapping_key INT NULL,
		business_type_key INT NULL,
		risk_code_mapping_key INT NULL,
		days_total INT NULL,
		days_passed INT NULL,
		days_remaining INT NULL,
		accounting_period_key INT NULL,
		premium MONEY NULL,
		total_deferred_acquisition_costs MONEY NULL,		
		exchange_rate DECIMAL(10, 6) NULL,
		currency_mapping_key INT NULL,
		is_reversal INT NULL,
		source_key INT NULL,
		hash_value NVARCHAR(32)
	) 

	IF (@pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0)
	BEGIN
		SELECT @pi_accounting_period_key = accounting_period_key 
		FROM INSIGHT.dbo.accounting_periods
		WHERE GETDATE() BETWEEN accounting_period_start_date AND accounting_period_end_date
	END;

	WITH CTE_earnings (	
		policy_mapping_key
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
	)
	AS
	(
		SELECT policy_mapping_key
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
			, ISNULL(Premiums,0) premium
			, ISNULL(Premiums,0) - ISNULL(Deductions,0) total_deferred_acquisition_costs	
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
				FROM INSIGHT.mapping.openbox_underwriting_transactions obtxn
				INNER JOIN INSIGHT.mapping.policies p
					ON obtxn.policy_mapping_key = p.policy_mapping_key
				INNER JOIN INSIGHT.mapping.transaction_types tt
					ON obtxn.transaction_type_mapping_key = tt.transaction_type_mapping_key
				INNER JOIN INSIGHT.mapping.policy_sections ps
					ON obtxn.policy_section_mapping_key = ps.policy_section_mapping_key
				INNER JOIN [INSIGHT].[mapping].[section_statuses] s
					ON ps.section_status_mapping_key = s.section_status_mapping_key
				INNER JOIN INSIGHT.dbo.accounting_periods ap
					ON obtxn.accounting_period_key = ap.accounting_period_key
				INNER JOIN INSIGHT.mapping.policy_statuses polstat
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
	)

	INSERT INTO #e
			( earnings_key,
				policy_mapping_key,
				policy_form_mapping_key,
				policy_section_detail_mapping_key,
				business_type_key,
				risk_code_mapping_key,
				accounting_period_key,
				days_total,
				days_passed,
				days_remaining,
				premium,
				total_deferred_acquisition_costs,	
				exchange_rate,
				currency_mapping_key,
				is_reversal,
				source_key
			)
	SELECT earnings_key,
			policy_mapping_key,
			policy_form_mapping_key,
			policy_section_detail_mapping_key,
			business_type_key,
			risk_code_mapping_key,
			accounting_period_key,
			days_total,
			days_passed,
			days_remaining,
			premium,
			total_deferred_acquisition_costs,	
			exchange_rate,
			currency_mapping_key,
			is_reversal,
			source_key
	FROM 
	(
	MERGE INSIGHT.mapping.earnings e
	USING (
	SELECT policy_mapping_key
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
	FROM CTE_earnings) cte
	ON (e.policy_mapping_key = cte.policy_mapping_key
		AND e.policy_section_detail_mapping_key = cte.policy_section_detail_mapping_key
		AND e.risk_code_mapping_key = cte.risk_code_mapping_key	
		AND e.is_current = 1
		)
	WHEN MATCHED AND (
		e.is_current = 1
		AND (e.premium != cte.premium)
		
	) THEN 
		UPDATE SET e.is_current = 0
		
	WHEN NOT MATCHED THEN
		INSERT (policy_mapping_key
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
		VALUES (
			cte.policy_mapping_key
			, cte.policy_form_mapping_key
			, cte.policy_section_detail_mapping_key
			, cte.business_type_key
			, cte.risk_code_mapping_key
			, cte.accounting_period_key
			, cte.days_total
			, cte.days_passed
			, cte.days_remaining
			, cte.exchange_rate
			, cte.currency_mapping_key
			, cte.is_reversal
			, cte.source_key
			, cte.premium
			, cte.total_deferred_acquisition_costs
			, @vi_average_policy_term
			, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(cte.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(cte.premium, 0) AS VARCHAR(30))
					+ CAST(ISNULL(cte.total_deferred_acquisition_costs, 0) AS VARCHAR(30))
					+ CAST(ISNULL(cte.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(cte.currency_mapping_key,	0) AS VARCHAR(30)) ))),
				3, 32) 
		)
		OUTPUT DELETED.earnings_key
			, cte.policy_mapping_key
			, cte.policy_form_mapping_key
			, cte.policy_section_detail_mapping_key
			, cte.business_type_key
			, cte.risk_code_mapping_key
			, cte.accounting_period_key
			, cte.days_total
			, cte.days_passed
			, cte.days_remaining
			, cte.exchange_rate
			, cte.currency_mapping_key
			, cte.is_reversal
			, cte.source_key
			, cte.premium
			, cte.total_deferred_acquisition_costs			
	) AS merge_e
		WHERE earnings_key IS NOT NULL;

	------ CREATE A REVERSAL

	INSERT INTO INSIGHT.mapping.earnings (
		policy_mapping_key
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
		, is_current
		, cumulative_earned_premium
		, cumulative_unearned_premium
		, cumulative_deferred_acquisition_costs
		, earned_premium
		, unearned_premium
		, deferred_acquisition_costs
		, average_policy_term
		, hash_value)
	SELECT e1.policy_mapping_key
			, e1.policy_form_mapping_key
			, e1.policy_section_detail_mapping_key
			, e1.business_type_key
			, e1.risk_code_mapping_key
			, @pi_accounting_period_key
			, e1.days_total
			, e1.days_passed
			, e1.days_remaining
			, e1.exchange_rate
			, e1.currency_mapping_key
			, e1.is_reversal
			, e1.source_key
			, e1.premium * -1
			, e1.total_deferred_acquisition_costs * -1
			, 0
			, cumulative_earned_premium * -1
			, cumulative_unearned_premium * -1
			, cumulative_deferred_acquisition_costs * -1
			, earned_premium * -1
			, unearned_premium * -1
			, deferred_acquisition_costs * -1
			, @vi_average_policy_term
			, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(e1.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.premium, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.total_deferred_acquisition_costs, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.currency_mapping_key,	0) AS VARCHAR(30)) ))),
				3, 32) 
	FROM INSIGHT.mapping.earnings e1
	INNER JOIN #e e2
		ON e1.earnings_key = e2.earnings_key
		
	------ CREATE NEW RECORD

	INSERT INTO INSIGHT.mapping.earnings (
		policy_mapping_key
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
			, e1.accounting_period_key
			, e1.days_total
			, e1.days_passed
			, e1.days_remaining
			, e1.exchange_rate
			, e1.currency_mapping_key
			, e1.is_reversal
			, e1.source_key
			, e1.premium
			, e1.total_deferred_acquisition_costs
			, @vi_average_policy_term
			, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(e1.policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.premium, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.total_deferred_acquisition_costs, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(e1.currency_mapping_key,	0) AS VARCHAR(30)) ))),
				3, 32) 
	FROM #e e1

	------ CREATE RECORD WHERE THERE ARE NO TRANSACTION THIS ACCOUNTING PERIOD

	INSERT INTO INSIGHT.mapping.earnings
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
	SELECT policy_mapping_key
		, policy_form_mapping_key
		, policy_section_detail_mapping_key
		, business_type_key
		, risk_code_mapping_key
		, @pi_accounting_period_key
		, days_total
		, days_passed
		, days_remaining
		, exchange_rate
		, currency_mapping_key
		, is_reversal
		, source_key
		, premium
		, total_deferred_acquisition_costs
		, @vi_average_policy_term
		, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(premium, 0) AS VARCHAR(30))
					+ CAST(ISNULL(total_deferred_acquisition_costs, 0) AS VARCHAR(30))
					+ CAST(ISNULL(exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(currency_mapping_key,	0) AS VARCHAR(30)) ))),
				3, 32) 
	FROM INSIGHT.mapping.earnings
	WHERE is_current = 1
	AND accounting_period_key < @pi_accounting_period_key


	------ SET THE UEPR_RATIO WHERE REQUIRED

	UPDATE INSIGHT.mapping.earnings
	SET uepr_ratio =  
		CASE 
			-- Risk attaching 
			WHEN policy_form_mapping_key = 4 AND business_type_key = 1
				THEN [INSIGHT].[dbo].[get_risk_attaching_uepr] (days_total, days_passed)
			ELSE [INSIGHT].[dbo].[get_nonrisk_attaching_uepr] (days_total, days_passed)
		END
	WHERE accounting_period_key = @pi_accounting_period_key
	AND uepr_ratio IS NULL
	

	UPDATE e1
		SET e1.cumulative_unearned_premium = e1.premium * e1.uepr_ratio
		, e1.cumulative_earned_premium = e1.premium - (e1.premium * e1.uepr_ratio)
		, e1.cumulative_deferred_acquisition_costs = (1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs
		, e1.unearned_premium = COALESCE((e1.premium * e1.uepr_ratio) - e2.cumulative_unearned_premium, (e1.premium * e1.uepr_ratio))
		, e1.earned_premium = COALESCE((e1.premium - (e1.premium * e1.uepr_ratio)) - e2.cumulative_earned_premium, (e1.premium - (e1.premium * e1.uepr_ratio)))
		, e1.deferred_acquisition_costs = COALESCE(((1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs) - e2.cumulative_deferred_acquisition_costs, ((1 - e1.uepr_ratio) * e1.total_deferred_acquisition_costs))
	FROM INSIGHT.mapping.earnings e1
		LEFT JOIN #e
			ON e1.policy_mapping_key = #e.policy_mapping_key
			AND e1.policy_section_detail_mapping_key = #e.policy_section_detail_mapping_key
		LEFT JOIN INSIGHT.mapping.earnings e2
			ON e2.earnings_key = #e.earnings_key
	WHERE e1.is_current = 1		
	
	UPDATE INSIGHT.mapping.earnings
	SET is_current = 0
	WHERE is_current = 1
	AND accounting_period_key < @pi_accounting_period_key
	
	DROP TABLE #e
	

END



