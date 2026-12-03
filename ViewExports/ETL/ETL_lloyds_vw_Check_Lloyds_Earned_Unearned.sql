
CREATE VIEW lloyds.vw_Check_Lloyds_Earned_Unearned
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(GrossWrittenPremiumUSDEarned/text())[1]', 'NUMERIC(38,18)') AS GrossWrittenPremiumUSDEarned,
		policy.value('(TotalDeductionsUSDEarned/text())[1]', 'NUMERIC(38,18)') AS TotalDeductionsUSDEarned,
		policy.value('(NetWrittenPremiumUSDEarned/text())[1]', 'NUMERIC(38,18)') AS NetWrittenPremiumUSDEarned,
		policy.value('(diff/text())[1]', 'NUMERIC(38,18)') AS diff

	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Earned_Unearned'


