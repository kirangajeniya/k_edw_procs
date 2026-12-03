
CREATE VIEW lloyds.vw_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_And_Assumed
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(businesstype/text())[1]', 'NVARCHAR(10)') AS businesstype,
		policy.value('(ob_view_nwp_usd/text())[1]', 'NUMERIC(38,18)') AS ob_view_nwp_usd,
		policy.value('(regedw_nwp_usd/text())[1]', 'NUMERIC(38,18)') AS regedw_nwp_usd,
		policy.value('(diff/text())[1]', 'NUMERIC(38,18)') AS diff
	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_And_Assumed'


