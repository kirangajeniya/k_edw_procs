

CREATE VIEW tpc.fct_bad_debt_provision
AS

SELECT
		[etl_log_id]
		,[insert_datetime]
		,[bad_debt_provision_key]
		,[data_source_key]
		,[source_identity_key]
		,[process_period_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[year_of_account_key]
		,[original_currency_key]
		,[policy_key]
		,[solvency_class_mapping_key]
		,[assured_key] 
		,[segmental_class_mapping_key]  
		,[solvency_country_key]
		,[participant_key]
		
		,[Externally Ceded OSLR] = [Externally Ceded OSLR (Closing Rate)] * participation_percent 
		,[Internally Ceded OSLR] = [Internally Ceded OSLR (Closing Rate)] * participation_percent
		,[Externally Ceded IBNR] = [IBNR (Ceded)] * participation_percent 
		,[Internally Ceded IBNR] = [IBNR (Ceded) Group Quota Share] * participation_percent
		
		,[Bad Debt Provision - Externally Ceded OSLR] = [Externally Ceded OSLR (Closing Rate)] * participation_percent * bad_debt_provision_percent
		,[Bad Debt Provision - Internally Ceded OSLR] = [Internally Ceded OSLR (Closing Rate)] * participation_percent * bad_debt_provision_percent
		,[Bad Debt Provision - Externally Ceded IBNR] = [IBNR (Ceded)] * participation_percent * bad_debt_provision_percent
		,[Bad Debt Provision - Internally Ceded IBNR] = [IBNR (Ceded) Group Quota Share] * participation_percent * bad_debt_provision_percent
		
FROM [tpc].[bad_debt_provision]
WHERE is_current = 1






