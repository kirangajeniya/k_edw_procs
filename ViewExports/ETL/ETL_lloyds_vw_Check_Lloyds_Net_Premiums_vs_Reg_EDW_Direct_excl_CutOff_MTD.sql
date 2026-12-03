
CREATE VIEW lloyds.vw_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_excl_CutOff_MTD
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(previousmonth_wp_ytd/text())[1]', 'NVARCHAR(10)') AS previousmonth_wp_ytd,
		policy.value('(diff/text())[1]', 'NUMERIC(38,18)') AS diff
	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_excl_CutOff_MTD'


