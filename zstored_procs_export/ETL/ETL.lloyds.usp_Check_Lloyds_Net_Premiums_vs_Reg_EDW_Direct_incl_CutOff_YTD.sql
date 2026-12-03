-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_incl_CutOff_YTD


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_incl_CutOff_YTD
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

	--this sql checks that edw and the ob views net premiums match for YTD direct inc cut off

	;with ob as 
	(select 
	a.policynumber ,  
	sum(a.Written_Premium_Net_USD_Reporting_YTD ) as wp_net_usd
	from 
	edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY a with (nolock)
	where
	a.cutoff_reporting_period_numeric = @ap_numeric_current --changeme current ap numeric
	and a.BusinessType='Direct'
	AND a.PolicyStatus <> 'Submission Data Entry'
	group by
	a.policynumber),

	edw as
	(select "T1"."PLCY_NBR" AS "Policy_Number", 'Direct' AS "businesstype", sum("RS_Direct_Underwriting"."NETPREMIUMUSD") AS "Net_Premium_USD"
		 FROM (((((
		select *
		 from "EDW_PREPROD"."dbo"."ATT_PLCY_EDW"
		 where  NOT "ICP" is null) "ATT_PLCY" INNER JOIN (
		select "MAP_POLICY_DIRECT"."BE_ID" AS "BE_ID", "MAP_POLICY_DIRECT"."MSTR_PLCY_CD" AS "MSTR_PLCY_CD", "MAP_POLICY_DIRECT"."PLCY_NBR" AS "PLCY_NBR"
		 from "EDW_PREPROD"."dbo"."vw_MAP_POLICY_DIRECT_EDW" "MAP_POLICY_DIRECT", "EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "ATT_PLCY_SECT_DET_DIRECT", "EDW_PREPROD"."dbo"."ATT_COV_EDW" "ATT_PLCY_COV_DIRECT"
		 where "MAP_POLICY_DIRECT"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT"."BE_ID" and "MAP_POLICY_DIRECT"."COV" = "ATT_PLCY_COV_DIRECT"."BE_ID" and "ATT_PLCY_COV_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_COV_DIRECT"."END_DATE" > getdate() and "ATT_PLCY_SECT_DET_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_SECT_DET_DIRECT"."END_DATE" > getdate()) "T1" on "ATT_PLCY"."MSTR_PLCY_CD" = "T1"."MSTR_PLCY_CD") INNER JOIN "EDW_PREPROD"."WHSUSR"."RS_Direct_Underwriting" "RS_Direct_Underwriting" on "T1"."BE_ID" = "RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID") INNER JOIN (
		select *
		 from "EDW_PREPROD"."dbo"."MAP_TIME" "MAP_TIME"
		 where "MAP_TIME"."MONTH_" <> '$NOOID' and "MAP_TIME"."DAY_" = '$NOOID') "MAP_TIME_ADJ_ACCOUNTINGPERIOD" on "RS_Direct_Underwriting"."ADJ_ACCT_PERIOD_MONTH__OI" = "MAP_TIME_ADJ_ACCOUNTINGPERIOD"."BE_ID") INNER JOIN (
		select *
		 from "EDW_PREPROD"."dbo"."MAP_TRX_BRCH" "MAP_TRX_BRCH"
		 where "MAP_TRX_BRCH"."start_date" <= getdate() and "MAP_TRX_BRCH"."end_date" > getdate()) "MAP_TRANSACTION_BRANCH" on "MAP_TRANSACTION_BRANCH"."BE_ID" = "RS_Direct_Underwriting"."TXN_BRCH_OID") LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_AFFILIATE_EDW" "ATT_PLCY_AFFILIATE_EDW" on "T1"."PLCY_NBR" = "ATT_PLCY_AFFILIATE_EDW"."PLCY_NBR"
		 where case  when isnull("ATT_PLCY"."MasterAffiliateFlag", 'X') in ('A', 'S') then "ATT_PLCY_AFFILIATE_EDW"."AFFILIATE_BRANCH_NAME" else "MAP_TRANSACTION_BRANCH"."TXN_BRCH_NAME" end  like '%lloyds%' and 
		 replace("MAP_TIME_ADJ_ACCOUNTINGPERIOD"."MONTH_CODE", 'M', '/') <= @ap_code_current
		 and "MAP_TIME_ADJ_ACCOUNTINGPERIOD"."YEAR__NAME" = SUBSTRING(@ap_code_current,1,4) --changeme
		 and replace("MAP_TIME_ADJ_ACCOUNTINGPERIOD"."MONTH_CODE", 'M', '/') > '2001/11'
		 group by "T1"."PLCY_NBR"
	)

	SELECT @data = (SELECT
	coalesce(ob.policynumber,edw.policy_number) as policynumber,
	sum(isnull(ob.wp_net_usd,0)) as ob_view_nwp_usd,
	sum(isnull(edw.Net_Premium_USD,0)) as regedw_nwp_usd,
	sum(abs(isnull(ob.wp_net_usd,0) - isnull(edw.Net_Premium_USD,0))) as diff
	from 
	edw full outer join ob
	on ob.policynumber = edw.policy_number
	where
	abs(isnull(ob.wp_net_usd,0) - isnull(edw.Net_Premium_USD,0)) > 5
	group by
	coalesce(ob.policynumber,edw.policy_number)
	order by sum(abs(isnull(ob.wp_net_usd,0) - isnull(edw.Net_Premium_USD,0))) desc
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
		, 'Compares the main Lloyds Monthly Reporting Table with Reg EDW (RSDU) for YTD movements (includes CutOffs)' AS diff_desc


END
