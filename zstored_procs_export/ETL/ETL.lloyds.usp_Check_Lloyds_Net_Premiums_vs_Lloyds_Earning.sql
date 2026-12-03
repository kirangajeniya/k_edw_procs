-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Net_Premiums_vs_Lloyds_Earning


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Net_Premiums_vs_Lloyds_Earning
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


	--this sql checks written premiums in ep_gp_llyds vs the lloyds monthly view
	;WITH earnings AS (
		SELECT policynumber,
			SUM (a.NetWrittenPremiumUSD ) AS earn_WP_USD
		FROM edw_preprod.lloyds.TBL_EP_GP_LLYDS a
		WHERE a.AccountingDate <= @ap_start_current --changeme
		GROUP BY policynumber),

	ob as (
		SELECT policynumber,
			SUM (a.Written_Premium_Net_USD_Reporting) AS ob_WP_USD_Rep
		FROM edw_preprod.dbo.lookup_lloyds_openbox_monthly a with (nolock)
		WHERE ReportingPeriodNumeric=@ap_numeric_current --changeme
		AND a.PolicyStatus <> 'Submission Data Entry'
		GROUP BY policynumber),

	aww AS (	
		SELECT DISTINCT mpd.PLCY_NBR AS Policy_Number
			, (COALESCE(att.AwwFlag, 'N')) AS AWW_Flag
			, (COALESCE(att.MasterAffiliateFlag, '')) AS Master_Affiliate_Flag
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att
				ON mpd.MSTR_PLCY_CD = att.MSTR_PLCY_CD
		WHERE 1 = 1
			AND NOT att.ICP is NULL
			AND (COALESCE(att.AwwFlag, 'N')) = 'N'
	)

	SELECT @data = (
		SELECT COALESCE(earnings.policynumber,ob.policynumber) AS policynumber
			, earnings.earn_WP_USD as earnings_nwp_usd
			, ob.ob_WP_USD_Rep as ob_nwp_usd
			, ISNULL(earnings.earn_WP_USD,0) - ISNULL(ob.ob_WP_USD_Rep,0) AS diff
		FROM ob 
			FULL OUTER JOIN earnings
				ON ob.policynumber=earnings.policynumber
			INNER JOIN aww
				ON ob.PolicyNumber = aww.Policy_Number
		WHERE ABS(ISNULL(earnings.earn_WP_USD,0) - ISNULL(ob.ob_WP_USD_Rep,0)) > 5
		ORDER BY ABS(ISNULL(earnings.earn_WP_USD,0) - ISNULL(ob.ob_WP_USD_Rep,0)) desc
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
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'Compares Net Premiums between the main Lloyds Monthly Reporting Table and Lloyds Earnings to ensure they match' AS diff_desc


END
