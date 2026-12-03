-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Earned_Unearned


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Earned_Unearned
	@accounting_period_offset INT = 0,
	@run_id BIGINT = NULL
AS
BEGIN
	
	SET NOCOUNT ON;
	DECLARE @ap_start_current DATETIME 
	DECLARE @ap_start_next DATETIME 
	DECLARE @ap_code_current NVARCHAR(7)
	DECLARE @ap_code_next NVARCHAR(7)
	DECLARE @ap_numeric_current INT
	DECLARE @ap_numeric_next INT
	DECLARE @process_name NVARCHAR(255)
	DECLARE @data XML
	DECLARE @count INT
	DECLARE @sum NUMERIC(38,18)
	DECLARE @data2 XML
	DECLARE @count2 INT
	DECLARE @sum2 NUMERIC(38,18)

	SELECT @ap_start_current = ap1.accounting_period_start_date
		, @ap_code_current = ap1.accounting_period_code
		, @ap_numeric_current = REPLACE(ap1.accounting_period_code, '/', '')
		, @ap_start_next = ap2.accounting_period_start_date
		, @ap_code_next = ap2.accounting_period_code
		, @ap_numeric_next = REPLACE(ap2.accounting_period_code, '/', '')
	FROM Insight.dbo.accounting_periods ap1
	CROSS JOIN Insight.dbo.accounting_periods ap2
	CROSS JOIN Insight.dbo.accounting_periods ap3
	WHERE ap3.is_current_openbox_period = 1
	AND ap1.accounting_period_key = ap3.accounting_period_key + @accounting_period_offset
	AND ap2.accounting_period_key = ap1.accounting_period_key + 1

	SET @process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)


	--this sql checks ep_gp_llyds to make sure net ep + net uep = net p
	SELECT @data = (SELECT 
	policynumber,
	SUM (a.NetWrittenPremiumUSD ) AS prem_USD,
	sum(a.NetWrittenPremiumUSDEarned) as prem_usd_earn,
	sum(a.NetWrittenPremiumUSDUnEarned) as prem_usd_unearn,
	sum(a.NetWrittenPremiumUSDEarned) + sum(a.NetWrittenPremiumUSDUnEarned) - SUM (a.NetWrittenPremiumUSD ) as diff
	from edw_preprod.lloyds.TBL_EP_GP_LLYDS a
	where
	a.AccountingDate <= @ap_start_current --changeme current ap start
	GROUP BY 
	policynumber
	having
	abs(sum(a.NetWrittenPremiumUSDEarned) + sum(a.NetWrittenPremiumUSDUnEarned) - SUM (a.NetWrittenPremiumUSD )) > 5
	order by
	abs(sum(a.NetWrittenPremiumUSDEarned) + sum(a.NetWrittenPremiumUSDUnEarned) - SUM (a.NetWrittenPremiumUSD )) desc
	FOR XML PATH('policy'), ROOT ('policies')
	)

	SELECT @count = xml.value('count(/policies/policy)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @sum = xml.value('sum(/policies/policy/diff)', 'float') 
	FROM  (SELECT @data AS XML) AS a

	INSERT INTO lloyds.LLoyds_EDW_Checks_Data
		(run_id, process_name, accounting_period_code, data)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, @data AS data

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'net ep + net uep = net p' AS diff_title
		, 'Validates that Gross and Net Premiums Earned + Unearned totals correctly' AS diff_desc

	--this sql checks ep_gp_llyds to make sure gross ep + gross uep = gross p
	SELECT @data2 = (SELECT 
	a.PolicyNumber,
	sum(a.GrossWrittenPremiumUSDEarned) as GrossWrittenPremiumUSDEarned,
	sum(a.TotalDeductionsUSDEarned) as TotalDeductionsUSDEarned,
	sum(a.NetWrittenPremiumUSDEarned) as NetWrittenPremiumUSDEarned,
	sum(a.GrossWrittenPremiumUSDEarned + a.TotalDeductionsUSDEarned - a.NetWrittenPremiumUSDEarned) as diff
	from 
	edw_preprod.lloyds.TBL_EP_GP_LLYDS a 
	where 
	a.AccountingDate <= @ap_start_current --changeme current ap start
	group by
	PolicyNumber
	having 
	abs(sum(a.GrossWrittenPremiumUSDEarned + a.TotalDeductionsUSDEarned) - sum(a.NetWrittenPremiumUSDEarned)) > 5
	order by
	abs(sum(a.GrossWrittenPremiumUSDEarned + a.TotalDeductionsUSDEarned) - sum(a.NetWrittenPremiumUSDEarned)) desc
		FOR XML PATH('policy'), ROOT ('policies')
	)

	SELECT @count2 = xml.value('count(/policies/policy)', 'numeric') 
	FROM  (SELECT @data2 AS XML) AS a

	SELECT @sum2 = xml.value('sum(/policies/policy/diff)', 'float') 
	FROM  (SELECT @data2 AS XML) AS a

		
	INSERT INTO lloyds.LLoyds_EDW_Checks_Data
		(run_id, process_name, accounting_period_code, data)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, @data2 AS data

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count2, 0) AS count_policy
		, COALESCE(@sum2, 0) AS diff_amount
		, 'gross ep + gross uep = gross p' AS diff_title
		, 'Validates that Gross and Net Premiums Earned + Unearned totals correctly' AS diff_desc


END
