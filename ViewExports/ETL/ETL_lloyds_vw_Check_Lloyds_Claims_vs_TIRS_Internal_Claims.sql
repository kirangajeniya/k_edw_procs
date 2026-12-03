
CREATE VIEW lloyds.vw_Check_Lloyds_Claims_vs_TIRS_Internal_Claims
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(ccy/text())[1]', 'NVARCHAR(10)') AS currency,
		policy.value('(new_claims_paid_orig/text())[1]', 'NUMERIC(38,18)') AS new_claims_paid_orig,
		policy.value('(tirs_paid_orig/text())[1]', 'NUMERIC(38,18)') AS tirs_paid_orig,
		policy.value('(paid_diff_orig/text())[1]', 'NUMERIC(38,18)') AS paid_diff_orig,
		policy.value('(new_claims_os_orig/text())[1]', 'NUMERIC(38,18)') AS new_claims_os_orig,
		policy.value('(tirs_os_orig/text())[1]', 'NUMERIC(38,18)') AS tirs_os_orig,
		policy.value('(os_diff_orig/text())[1]', 'NUMERIC(38,18)') AS os_diff_orig,

		policy.value('(new_claims_paid_usd/text())[1]', 'NUMERIC(38,18)') AS new_claims_paid_usd,
		policy.value('(tirs_paid_usd/text())[1]', 'NUMERIC(38,18)') AS tirs_paid_usd,
		policy.value('(paid_diff_usd/text())[1]', 'NUMERIC(38,18)') AS paid_diff_usd,
		policy.value('(new_claims_os_usd/text())[1]', 'NUMERIC(38,18)') AS new_claims_os_usd,
		policy.value('(tirs_os_usd/text())[1]', 'NUMERIC(38,18)') AS tirs_os_usd,
		policy.value('(os_diff_usd/text())[1]', 'NUMERIC(38,18)') AS os_diff_usd
	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Claims_vs_TIRS_Internal_Claims'


