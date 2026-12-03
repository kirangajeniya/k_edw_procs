-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Claims_vs_Openbox_Claims_Lookup


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Claims_vs_Openbox_Claims_Lookup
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
	DECLARE @paid_diff_count INT
	DECLARE @paid_diff_sum NUMERIC(38,18)
	DECLARE @os_diff_count INT
	DECLARE @os_diff_sum NUMERIC(38,18)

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

	--check claims table vs V5 report orig ccy
	;with newclaims as
	(select 
	policynumber COLLATE SQL_Latin1_General_CP1_CI_AS as policynumber,
	OrigCurrCode COLLATE SQL_Latin1_General_CP1_CI_AS as ccy,
	BusinessType COLLATE SQL_Latin1_General_CP1_CI_AS as BusinessType,
	sum( TotalPaidOriginal) paid_orig,
	sum( TotalOutstandingOriginal) os_orig
	from EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT where PolicySource='OPENBOX'
	and ClaimMovementDate < @ap_start_next --changeme start next accounting period
	group by 
	policynumber,OrigCurrCode,BusinessType),
  
	v5 as (
	select 
	left(SectionReference, 10) COLLATE SQL_Latin1_General_CP1_CI_AS AS policynumber, 
	OriginalCCY COLLATE SQL_Latin1_General_CP1_CI_AS as ccy, 
	BusinessType COLLATE SQL_Latin1_General_CP1_CI_AS as BusinessType,
	sum(OCSyndicatePaidtoDate) AS paid_orig, 
	sum(OCSyndicateOutstanding) AS os_orig
	from 
	EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM
	where
	SectionReference like 'P%' and ClaimMovementDate < @ap_start_next --changeme start next accounting period
	group by 
	left(SectionReference, 10), 
	OriginalCCY,BusinessType)
  
	SELECT @data = (select
		coalesce(newclaims.policynumber,v5.policynumber) as policynumber,
		coalesce(newclaims.ccy,v5.ccy) as ccy,
		coalesce(newclaims.BusinessType,v5.BusinessType) as BusinessType,
		isnull(newclaims.paid_orig,0) as new_claims_paid_orig,
		isnull(v5.paid_orig,0) as v5_paid_orig,
		isnull(newclaims.paid_orig,0) - isnull(v5.paid_orig,0) as paid_diff,
		isnull(newclaims.os_orig,0) as new_claims_os_orig,
		isnull(v5.os_orig,0) as v5_os_orig,
		isnull(newclaims.os_orig,0) - isnull(v5.os_orig,0) as os_diff
		from
		newclaims full outer join v5
		on newclaims.PolicyNumber = v5.policynumber and newclaims.ccy=v5.ccy
		where
		abs(isnull(newclaims.paid_orig,0) - isnull(v5.paid_orig,0)) <> 0 or
		abs(isnull(newclaims.os_orig,0) - isnull(v5.os_orig,0)) <> 0
		FOR XML PATH('policy'), ROOT ('policies')
	)

	SELECT @paid_diff_count = xml.value('count(/policies/policy/paid_diff)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @paid_diff_sum = xml.value('sum(/policies/policy/paid_diff)', 'float') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @os_diff_count = xml.value('count(/policies/policy/os_diff)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @os_diff_sum = xml.value('sum(/policies/policy/os_diff)', 'float') 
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
		, COALESCE(@paid_diff_count, 0) AS count_policy
		, COALESCE(@paid_diff_sum, 0) AS diff_amount
		, 'paid_diff' AS diff_title
		, 'Compares the main Claims Reporting Table to the Openbox Claims View' AS diff_desc
	UNION SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@os_diff_count, 0) AS count_policy
		, COALESCE(@os_diff_sum, 0) AS diff_amount
		, 'os_diff' AS diff_title
		, 'Compares the main Claims Reporting Table to the Openbox Claims View' AS diff_desc


END
