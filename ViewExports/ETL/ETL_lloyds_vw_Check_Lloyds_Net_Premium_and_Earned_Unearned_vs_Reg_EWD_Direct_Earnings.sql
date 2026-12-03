
CREATE VIEW lloyds.vw_Check_Lloyds_Net_Premium_and_Earned_Unearned_vs_Reg_EWD_Direct_Earnings
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(llyds_net_prem_usd/text())[1]', 'NUMERIC(38,18)') AS llyds_net_prem_usd,
		policy.value('(llyds_net_prem_earn_usd/text())[1]', 'NUMERIC(38,18)') AS llyds_net_prem_earn_usd,
		policy.value('(llyds_net_prem_unearn_usd/text())[1]', 'NUMERIC(38,18)') AS llyds_net_prem_unearn_usd,
		policy.value('(epgp_net_prem_usd/text())[1]', 'NUMERIC(38,18)') AS epgp_net_prem_usd,
		policy.value('(epgp_earned_net_premium_usd/text())[1]', 'NUMERIC(38,18)') AS epgp_earned_net_premium_usd,
		policy.value('(epgp_unearned_net_premium_usd/text())[1]', 'NUMERIC(38,18)') AS epgp_unearned_net_premium_usd,
		policy.value('(net_prem_diff/text())[1]', 'NUMERIC(38,18)') AS net_prem_diff,
		policy.value('(earned_net_prem_diff/text())[1]', 'NUMERIC(38,18)') AS earned_net_prem_diff,
		policy.value('(unearned_net_prem_diff/text())[1]', 'NUMERIC(38,18)') AS unearned_net_prem_diff

	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Net_Premium_and_Earned_Unearned_vs_Reg_EWD_Direct_Earnings'


