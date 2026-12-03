-- Database: AW_EDW
-- Schema: mapping
-- Procedure: usp_load_earnings_transactions



CREATE PROCEDURE [mapping].[usp_load_earnings_transactions]
	@pi_accounting_period_key INT = 0
AS

	IF (@pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0)
	BEGIN
		SELECT @pi_accounting_period_key = accounting_period_key 
		FROM AW_EDW.dbo.accounting_periods
		WHERE GETDATE() BETWEEN accounting_period_start_date AND accounting_period_end_date
	END;

	SELECT @pi_accounting_period_key	

	INSERT INTO AW_EDW.mapping.openbox_underwriting_transactions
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
		, ETL.dbo.get_day_key(unpvt.insert_datetime)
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
		, insert_datetime
		, ETL.dbo.get_day_key(ap.accounting_period_start_date) start_day_key
		, ETL.dbo.get_day_key(ap.accounting_period_end_date) end_day_key
	FROM AW_EDW.mapping.earnings e
	INNER JOIN AW_EDW.dbo.accounting_periods ap
		ON e.accounting_period_key = ap.accounting_period_key
		) e
	UNPIVOT
	(transaction_amount FOR earnings_type IN ([earned_premium],[deferred_acquisition_costs])) AS unpvt
	INNER JOIN AW_EDW.mapping.transaction_types tt
		ON UPPER(unpvt.earnings_type) = UPPER(REPLACE(tt.transaction_type_name,' ','_'))
	WHERE tt.transaction_type_group = 'EARNINGS'
	AND unpvt.transaction_amount > 0

