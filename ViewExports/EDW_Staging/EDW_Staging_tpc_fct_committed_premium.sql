



CREATE VIEW tpc.fct_committed_premium
AS

SELECT
		[committed_premium_key]
		,CONVERT(SMALLINT, 7) [data_source_key]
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
		,[gross_ult_loss_ratio]
		,[ulae_percent]
		,[Committed Gross Written Premium] = [Gross_Written_Premium_USD] 
		,[Committed RI Written Premium] = CONVERT(NUMERIC(19,4), NULLIF(
				ISNULL(-[Gross_Written_Premium_USD]*[External_RI_Percent],0) 
				+ ISNULL(-(([Gross_Written_Premium_USD]*(1-[External_RI_Percent]))*[Internal_Cession_Percent]),0) ,0))
		,[Committed Brokerage and Commission Written] = CONVERT(NUMERIC(19,4), NULLIF(
				ISNULL([Brokerage_USD_Reporting]+[Commission_USD_Reporting],0) 
				+ ISNULL([Tax_USD_Reporting],0) 
				+ ISNULL([Miscellaneous_Expenses_USD_Reporting],0) ,0))
		,[Committed RI Brokerage Written] = CONVERT(NUMERIC(19,4), NULLIF(
				ISNULL((Fac_Commission_Percent * Fac_Percent * Gross_Written_Premium_USD)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent * Gross_Written_Premium_USD)+(Tax_USD_Reporting*Treaty_Percent),0) 
				+ ISNULL(-Internal_Cession_Percent*((Fac_Commission_Percent * Fac_Percent * Gross_Written_Premium_USD)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent * Gross_Written_Premium_USD)),0) 
				+ ISNULL(([Gross_Written_Premium_USD])*[Internal_Cession_Percent]*Internal_Ceding_Commission_Percent,0) ,0))
		
FROM [tpc].[committed_premium]
WHERE is_current = 1


