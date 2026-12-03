-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_earnings_transactions


CREATE PROCEDURE mapping.usp_load_earnings_transactions
AS

	DECLARE @vi_max_accounting_period_key INT

	SELECT @vi_max_accounting_period_key = MAX(accounting_period_key)
	FROM INSIGHT.dbo.earnings


	IF NOT EXISTS (
		SELECT 1
		FROM INSIGHT.mapping.openbox_underwriting_transactions obtxn
			INNER JOIN INSIGHT.mapping.transaction_types tt
				ON obtxn.transaction_type_mapping_key = tt.transaction_type_mapping_key
		WHERE tt.transaction_type_group = 'EARNINGS'
		AND obtxn.accounting_period_key = @vi_max_accounting_period_key
		)
	BEGIN	

		INSERT INTO INSIGHT.mapping.openbox_underwriting_transactions
			   (policy_mapping_key
				, policy_section_detail_key
				, policy_section_detail_mapping_key
				, source_key
				, external_key
				, deduction_external_key
				, accounting_period_key
				, transaction_amount
				, transaction_type_mapping_key
				, exchange_rate
				, currency_mapping_key
				, transaction_day_key
				, start_day_key
				, end_day_key
				, hash_value)
		SELECT 
			  policy_mapping_key
			, policy_section_detail_mapping_key  
			, policy_section_detail_mapping_key  
			, unpvt.source_key  
			, -1
			, -1
			, accounting_period_key
			, transaction_amount
			, tt.transaction_type_mapping_key
			, exchange_rate
			, currency_mapping_key
			, insert_datetime_key
			, start_day_key
			, end_day_key
			, SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES(
				'SHA1',
					( CAST(ISNULL(policy_section_detail_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(tt.transaction_type_mapping_key, 0) AS VARCHAR(30))
					+ CAST(ISNULL(transaction_amount, 0) AS VARCHAR(30))
					+ CAST(ISNULL(exchange_rate, 0) AS VARCHAR(30))
					+ CAST(ISNULL(currency_mapping_key,	0) AS VARCHAR(30)) ))),
				3, 32) 
		FROM
		(SELECT 
			  policy_mapping_key
			, policy_section_detail_mapping_key  
			, source_key 
			, e.accounting_period_key
			, earned_premium
			, deferred_acquisition_costs
			, exchange_rate
			, currency_mapping_key
			, insert_datetime_key
			, ETL.dbo.get_day_key(ap.accounting_period_start_date) start_day_key
			, ETL.dbo.get_day_key(ap.accounting_period_end_date) end_day_key
		FROM INSIGHT.dbo.earnings e
		INNER JOIN INSIGHT.dbo.accounting_periods ap
			ON e.accounting_period_key = ap.accounting_period_key
			) e
		UNPIVOT
		(transaction_amount FOR earnings_type IN ([earned_premium],[deferred_acquisition_costs])) AS unpvt
		INNER JOIN INSIGHT.mapping.transaction_types tt
			ON UPPER(unpvt.earnings_type) = UPPER(REPLACE(tt.transaction_type_name,' ','_'))
		WHERE tt.transaction_type_group = 'EARNINGS'
		AND unpvt.transaction_amount > 0

	END 
