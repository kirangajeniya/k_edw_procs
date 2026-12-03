-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Net_Premium_and_Earned_Unearned_vs_Reg_EWD_Direct_Earnings


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Net_Premium_and_Earned_Unearned_vs_Reg_EWD_Direct_Earnings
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
	DECLARE @net_prem_diff NUMERIC(38,18)
	DECLARE @earned_net_prem_diff NUMERIC(38,18)
	DECLARE @unearned_net_prem_diff NUMERIC(38,18)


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

	--this sql checks direct earnings ep_gp vs ep_gp_llyds. it checks net prem, earned, unearned
	;with epgp_llyds as
	(select 
	policynumber COLLATE SQL_Latin1_General_CP1_CI_AI as policynumber,
	SUM(a.NetWrittenPremiumUSD) AS prem_USD,
	sum(a.NetWrittenPremiumUSDEarned) as prem_usd_earn,
	sum(a.NetWrittenPremiumUSDUnEarned) as prem_usd_unearn
	from edw_preprod.lloyds.TBL_EP_GP_LLYDS a
	where
	a.AccountingDate <= @ap_start_current --changeme current ap start
	and a.BusinessType='Direct'
	GROUP BY 
	policynumber),

	epgp as(
	select
	[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AI as policynumber ,
	sum([Net Premium (USD)]) as net_prem_usd,
	sum([Earned Premium (USD)] + [Earned Acquisition Cost (USD)]) as earned_net_premium_usd,
	sum([Net Premium (USD)] - ([Earned Premium (USD)] + [Earned Acquisition Cost (USD)])) as unearned_net_premium_usd
	from
	earnings.dbo.tbl_ep_gp epgp
	LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW att
		ON epgp.[Policy Number] = att.PLCY_NBR COLLATE DATABASE_DEFAULT
	where
	[Accounting Period Date] <= @ap_start_current --changeme curretn ap start
		AND (branch in ('AWAC Singapore Lloyds','AWAC London Lloyds','AWAC Singapore Lloyds Delta','AWAC Miami Lloyds','AWAC Bermuda Lloyds')
			AND (epgp.AFFILIATE_BRANCH_CD IN ('LLY','LLYMIA','LLYSING','SNGLYD') 
				OR epgp.AFFILIATE_BRANCH_CD is NULL))
		OR [Policy Number] IN ('C024268/001','C025206/001','C027260/001','P12831K16A')
		-- KB 20160330 This code commented out as untested for month end checks for Gns AWW policies. Pol#s hardcoded 'C024268/001','C025206/001','C027260/001'.
		--OR (att.AFFILIATE_BRANCH_NAME in ('AWAC Singapore Lloyds','AWAC London Lloyds','AWAC Singapore Lloyds Delta','AWAC Miami Lloyds')
		--	AND (att.AFFILIATE_BRANCH_CD IN ('LLY','LLYMIA','LLYSING','SNGLYD') 
		--		OR att.AFFILIATE_BRANCH_CD is NULL))
	
	group by
	[Policy Number])

	SELECT @data = (SELECT
	coalesce(epgp_llyds.policynumber,epgp.policynumber) as policynumber,
	epgp_llyds.prem_usd as llyds_net_prem_usd,
	epgp_llyds.prem_usd_earn as llyds_net_prem_earn_usd,
	epgp_llyds.prem_usd_unearn as llyds_net_prem_unearn_usd,
	epgp.net_prem_usd as epgp_net_prem_usd,
	epgp.earned_net_premium_usd as epgp_earned_net_premium_usd,
	epgp.unearned_net_premium_usd as epgp_unearned_net_premium_usd,
	isnull(epgp_llyds.prem_usd,0) - isnull(epgp.net_prem_usd,0) as net_prem_diff,
	isnull(epgp_llyds.prem_usd_earn,0) - isnull(epgp.earned_net_premium_usd,0) as earned_net_prem_diff,
	isnull(epgp.unearned_net_premium_usd,0) - isnull(epgp.unearned_net_premium_usd,0) as unearned_net_prem_diff
	from
	epgp_llyds full outer join epgp on epgp_llyds.policynumber = epgp.policynumber 
	where
	abs(isnull(epgp_llyds.prem_usd,0) - isnull(epgp.net_prem_usd,0)) > 5
	or
	abs(isnull(epgp_llyds.prem_usd_earn,0) - isnull(epgp.earned_net_premium_usd,0)) > 5
	or
	abs(isnull(epgp.unearned_net_premium_usd,0) - isnull(epgp.unearned_net_premium_usd,0)) > 5
	order by 1
		FOR XML PATH('policy'), ROOT ('policies')
	)


	SELECT @count = xml.value('count(/policies/policy)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @net_prem_diff = xml.value('sum(/policies/policy/net_prem_diff)', 'float') 
	FROM  (SELECT @data AS XML) AS a
	SELECT @earned_net_prem_diff = xml.value('sum(/policies/policy/earned_net_prem_diff)', 'float') 
	FROM  (SELECT @data AS XML) AS a
	SELECT @unearned_net_prem_diff = xml.value('sum(/policies/policy/unearned_net_prem_diff)', 'float') 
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
		, COALESCE(@net_prem_diff, 0) AS diff_amount
		, 'net_prem_diff' AS diff_title
		, 'Compares the Net Premiums and the Sum of Net Earned + Unearned matches to Reg EDW Direct earnings (EP GP)' AS diff_desc
	UNION SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@earned_net_prem_diff, 0) AS diff_amount
		, 'earned_net_prem_diff' AS diff_title
		, 'Compares the Net Premiums and the Sum of Net Earned + Unearned matches to Reg EDW Direct earnings (EP GP)' AS diff_desc
	UNION SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@unearned_net_prem_diff, 0) AS diff_amount
		, 'unearned_net_prem_diff' AS diff_title
		, 'Compares the Net Premiums and the Sum of Net Earned + Unearned matches to Reg EDW Direct earnings (EP GP)' AS diff_desc


END
