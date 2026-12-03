-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Premium_Progression_excl_CutOff_YTD


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Premium_Progression_excl_CutOff_YTD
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

	-- this sql checks OB monthly to see if last months ytd figures + this months mtd figures = this months ytd figures excluding cut off records
	;with previousmonth as 
	(select 
	policynumber,
	SUM (a.Written_Premium_USD_Reporting_YTD) AS SUM_WP_USD_Rep_YTD
	from edw_preprod.dbo.lookup_lloyds_openbox_monthly a with (nolock)
	where
	reportingperiodnumeric = (@ap_numeric_current - 1) --changeme previous ap numeric
	AND a.PolicyStatus <> 'Submission Data Entry'
	GROUP BY 
	policynumber),

	currentmonth as 
	(select 
	policynumber,
	SUM (a.Written_Premium_USD_Reporting_YTD) AS SUM_WP_USD_Rep_YTD,
	SUM (a.Written_Premium_USD_Reporting_Monthly_Movement) AS SUM_WP_USD_REP_MTD
	from edw_preprod.dbo.lookup_lloyds_openbox_monthly a with (nolock)
	where
	reportingperiodnumeric = @ap_numeric_current --changeme current ap numeric
	AND a.PolicyStatus <> 'Submission Data Entry'
	GROUP BY 
	policynumber)

	SELECT @data = (SELECT
	coalesce(currentmonth.policynumber,previousmonth.policynumber) as policynumber,
	previousmonth.SUM_WP_USD_Rep_YTD as previousmonth_wp_ytd,
	currentmonth.SUM_WP_USD_Rep_YTD as currentmonth_wp_ytd,
	currentmonth.SUM_WP_USD_REP_MTD as currentmonth_wp_mtd,
	isnull(previousmonth.SUM_WP_USD_Rep_YTD,0) + isnull(currentmonth.SUM_WP_USD_REP_MTD,0) - isnull(currentmonth.SUM_WP_USD_Rep_YTD,0) as diff
	from
	currentmonth full outer join previousmonth on previousmonth.policynumber=currentmonth.policynumber
	where abs(isnull(previousmonth.SUM_WP_USD_Rep_YTD,0) + isnull(currentmonth.SUM_WP_USD_REP_MTD,0) - isnull(currentmonth.SUM_WP_USD_Rep_YTD,0)) > 5
	order by abs(isnull(previousmonth.SUM_WP_USD_Rep_YTD,0) + isnull(currentmonth.SUM_WP_USD_REP_MTD,0) - isnull(currentmonth.SUM_WP_USD_Rep_YTD,0)) desc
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
		, 'Validates that the YTD position for the Prior Month plus the MTD movement of the Current Month Totals correctly. NOTE: This check will not work across a Year End' AS diff_desc


END
