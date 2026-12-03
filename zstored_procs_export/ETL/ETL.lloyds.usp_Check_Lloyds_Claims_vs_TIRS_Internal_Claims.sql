-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Claims_vs_TIRS_Internal_Claims


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Claims_vs_TIRS_Internal_Claims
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

	--reconcile tirs claims against _report only for internal claims
	;with newclaims as
	  (select 
	  policynumber COLLATE SQL_Latin1_General_CP1_CI_AS as policynumber,
	  OrigCurrCode COLLATE SQL_Latin1_General_CP1_CI_AS as ccy,
	  sum( TotalPaidOriginal) paid_orig,
	  sum( TotalOutstandingOriginal) os_orig,
	  sum( TotalPaidUSD) paid_usd,
	  sum( TotalOutstandingUSD) os_usd
	  from EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT where PolicySource='TIRS'
	  and ClaimMovementDate < @ap_start_next --changeme start next ap
	  and ClaimsProcessedFlag='N'
	  and paymenttypecode<>'FEE'
	  group by 
	  policynumber,OrigCurrCode),
  
	  tirs as
	  ( select
	  policynumber,
	  ccy,
	  sum(paid_orig) as paid_orig,
	  sum(paid_usd) as paid_usd,
	  sum(os_orig) as os_orig,
	  sum(os_usd) as os_usd
	  from
	  (select 
	  contract_no as policynumber,
	  original_ccy_code as ccy,
	  sum(losses_paid_orig) as paid_orig,
	  sum(losses_paid_usd) as paid_usd,
	  0 as os_orig,
	  0 as os_usd
	  from 
	  edw_preprod.dbo.LOOKUP_LLOYDS_TIRS_CASH a where  
	  document_type in ('Reported','Portfolio')
	  and registration_date <= @ap_start_current --changeme start current ap
	  group by
	  contract_no ,
	  original_ccy_code 
	  union
	  select 
	  a.contract_no as policynumber,
	  a.original_ccy_code as ccy,
	  0 as paid_orig,
	  0 as paid_usd,
	  sum(a.os_losses_orig) as os_orig,
	  sum(a.os_losses_usd) as os_usd
	  from 
	  edw_preprod.dbo.LOOKUP_LLOYDS_TIRS_CASH a inner join
		  (select 
			contract_no,
			original_ccy_code,
			max(accounted_to_date) as acc_date
			from edw_preprod.dbo.LOOKUP_LLOYDS_TIRS_CASH   
			where document_type in ('Reported','Portfolio')
			and registration_date <= @ap_start_current --changeme start current ap
			group by contract_no,original_ccy_code) maxdate
	  on a.contract_no=maxdate.contract_no and a.accounted_to_date=maxdate.acc_date and a.original_ccy_code=maxdate.original_ccy_code
	  where 
	  a.document_type in ('Reported','Portfolio')
	  and a.registration_date <= @ap_start_current --changeme start current ap
	  group by a.contract_no,a.original_ccy_code) c
	  group by
	  policynumber,
	  ccy)
  
	  SELECT @data = (SELECT
		  coalesce(newclaims.policynumber,tirs.policynumber) as policynumber,
		  coalesce(newclaims.ccy,tirs.ccy) as ccy,
		  isnull(newclaims.paid_orig,0) as new_claims_paid_orig,
		  isnull(tirs.paid_orig,0) as tirs_paid_orig,
		  isnull(newclaims.paid_orig,0) - isnull(tirs.paid_orig,0) as paid_diff_orig,
		  isnull(newclaims.os_orig,0) as new_claims_os_orig,
		  isnull(tirs.os_orig,0) as tirs_os_orig,
		  isnull(newclaims.os_orig,0) - isnull(tirs.os_orig,0) as os_diff_orig,
		  isnull(newclaims.paid_usd,0) as new_claims_paid_usd,
		  isnull(tirs.paid_usd,0) as tirs_paid_usd,
		  isnull(newclaims.paid_usd,0) - isnull(tirs.paid_usd,0) as paid_diff_usd,
		  isnull(newclaims.os_usd,0) as new_claims_os_usd,
		  isnull(tirs.os_usd,0) as tirs_os_usd,
		  isnull(newclaims.os_usd,0) - isnull(tirs.os_usd,0) as os_diff_usd
		  from
		  newclaims full outer join tirs
		  on newclaims.PolicyNumber = tirs.policynumber and newclaims.ccy=tirs.ccy
		  where
		  abs(isnull(newclaims.paid_orig,0) - isnull(tirs.paid_orig,0)) >5 or
		  abs(isnull(newclaims.os_orig,0) - isnull(tirs.os_orig,0)) > 5 or
		  abs(isnull(newclaims.paid_usd,0) - isnull(tirs.paid_usd,0)) > 5 or
		  abs(isnull(newclaims.os_usd,0) - isnull(tirs.os_usd,0)) > 5
		  order by 1,2
		  FOR XML PATH('policy'), ROOT ('policies')
		)
	

	SELECT @count = xml.value('count(/policies/policy)', 'float') 
	FROM  (SELECT @data AS XML) AS a
			
	INSERT INTO lloyds.LLoyds_EDW_Checks_Data
		(run_id, process_name, accounting_period_code, data)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, @data AS data


	SELECT @sum = xml.value('count(/policies/policy/paid_diff_orig)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'paid_diff_orig' AS diff_title
		, 'Compares the main Claims Reporting Table to the Lookup TIRS Cash view to validate Internally Handled TIRS Claims' AS diff_desc


	SELECT @sum = xml.value('count(/policies/policy/os_diff_orig)', 'float') 
	FROM  (SELECT @data AS XML) AS a

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'os_diff_orig' AS diff_title
		, 'Compares the main Claims Reporting Table to the Lookup TIRS Cash view to validate Internally Handled TIRS Claims os_diff_orig' AS diff_desc

	SELECT @sum = xml.value('count(/policies/policy/os_diff_usd)', 'float') 
	FROM  (SELECT @data AS XML) AS a

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'os_diff_usd' AS diff_title
		, 'Compares the main Claims Reporting Table to the Lookup TIRS Cash view to validate Internally Handled TIRS Claims os_diff_usd' AS diff_desc
	
	SELECT @sum = xml.value('count(/policies/policy/paid_diff_usd)', 'float') 
	FROM  (SELECT @data AS XML) AS a

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_title, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'paid_diff_usd' AS diff_title
		, 'Compares the main Claims Reporting Table to the Lookup TIRS Cash view to validate Internally Handled TIRS Claims paid_diff_usd' AS diff_desc


END
