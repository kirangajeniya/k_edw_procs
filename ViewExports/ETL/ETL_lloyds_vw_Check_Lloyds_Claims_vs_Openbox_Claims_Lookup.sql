
CREATE VIEW lloyds.vw_Check_Lloyds_Claims_vs_Openbox_Claims_Lookup
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		policy.value('(policynumber/text())[1]', 'NVARCHAR(10)') AS policynumber,
		policy.value('(ccy/text())[1]', 'NVARCHAR(10)') AS currency,
		policy.value('(BusinessType/text())[1]', 'NVARCHAR(20)') AS BusinessType,
		policy.value('(new_claims_paid_orig/text())[1]', 'NUMERIC(38,18)') AS new_claims_paid_orig,
		policy.value('(v5_paid_orig/text())[1]', 'NUMERIC(38,18)') AS v5_paid_orig,
		policy.value('(paid_diff/text())[1]', 'NUMERIC(38,18)') AS paid_diff,
		policy.value('(new_claims_os_orig/text())[1]', 'NUMERIC(38,18)') AS new_claims_os_orig,
		policy.value('(v5_os_orig/text())[1]', 'NUMERIC(38,18)') AS v5_os_orig,
		policy.value('(os_diff/text())[1]', 'NUMERIC(38,18)') AS os_diff
	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/policies/policy') AS Policies(policy)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Claims_vs_Openbox_Claims_Lookup'


