-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Claims_vs_Reg_EDW_Direct_Claims


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Claims_vs_Reg_EDW_Direct_Claims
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
	DECLARE @paid_diff_orig NUMERIC(38,18)
	DECLARE @os_diff_orig NUMERIC(38,18)
	DECLARE @paid_diff_usd NUMERIC(38,18)
	DECLARE @os_diff_usd NUMERIC(38,18)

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

	;with newclaims as
	  (select 
	  policynumber COLLATE SQL_Latin1_General_CP1_CI_AS as policynumber,
	  OrigCurrCode COLLATE SQL_Latin1_General_CP1_CI_AS as ccy,
	  sum( TotalPaidOriginal) paid_orig,
	  sum( TotalOutstandingOriginal) os_orig,
	  sum( TotalPaidUSD) paid_usd,
	  sum( TotalOutstandingUSD) os_usd
	  from EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT where PolicySource='OPENBOX'
	  and BusinessType='Direct'
	  and accounting_period_date  <= @ap_start_current --changeme
	  group by 
	  policynumber,OrigCurrCode),
  
	edw as  
	  (select 
	  LTRIM(RTRIM(coguda00.PLCY_NBR)) COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicyNumber, 
	  MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS AS ccy, 
	  sum(RS_Direct_Claims.CLM_PD_ORIG) paid_orig, 
	  sum(RS_Direct_Claims.CLM_RES_ORIG) os_orig, 
	  sum(RS_Direct_Claims.CLM_PD_USD) paid_usd, 
	  sum(RS_Direct_Claims.CLM_RES_USD) os_usd
	  from
	  EDW_PREPROD.dbo.MAP_POLICY_DIRECT coguda00, 
	  EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW coguda01, 
	  EDW_PREPROD.dbo.ATT_COV_EDW coguda02, 
	  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY, 
	  EDW_PREPROD.dbo.MAP_TIME MAP_TIME_REPORTINGDATE, 
	  EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims, 
	  EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY,
	  EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
	  where 
	  MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID and
	  coguda01.START_DATE <= getdate() and coguda01.END_DATE > getdate() and 
	  coguda02.START_DATE <= getdate() and coguda02.END_DATE > getdate() and 
	  coguda00.PLCY_SECT_DET = coguda01.BE_ID and 
	  coguda00.COV = coguda02.BE_ID and 
	  MAP_ORIGINAL_CURRENCY.START_DATE <= getdate() and MAP_ORIGINAL_CURRENCY.END_DATE > getdate() and  
	  NOT ATT_PLCY.ICP is null and 
	  ATT_PLCY.POLICY_SOURCE in ('OPENBOX') and
	  coguda00.BE_ID = RS_Direct_Claims.DIRECT_MSTR_PLCY_OID and 
	  RS_Direct_Claims.REPORTING_DAY__OID = MAP_TIME_REPORTINGDATE.BE_ID and 
	  RS_Direct_Claims.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID and 
	  ATT_PLCY.MSTR_PLCY_CD = coguda00.MSTR_PLCY_CD
	  and MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME < @ap_start_next --changeme
	  group by
	  LTRIM(RTRIM(coguda00.PLCY_NBR)) , 
	  MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD)	
  
	  SELECT @data = (select
	  coalesce(newclaims.policynumber,edw.policynumber) as policynumber,
	  coalesce(newclaims.ccy,edw.ccy) as ccy,
	  isnull(newclaims.paid_orig,0) as new_claims_paid_orig,
	  isnull(edw.paid_orig,0) as edw_paid_orig,
	  isnull(newclaims.paid_orig,0) - isnull(edw.paid_orig,0) as paid_diff_orig,
	  isnull(newclaims.os_orig,0) as new_claims_os_orig,
	  isnull(edw.os_orig,0) as edw_os_orig,
	  isnull(newclaims.os_orig,0) - isnull(edw.os_orig,0) as os_diff_orig,
	  isnull(newclaims.paid_usd,0) as new_claims_paid_usd,
	  isnull(edw.paid_usd,0) as edw_paid_usd,
	  isnull(newclaims.paid_usd,0) - isnull(edw.paid_usd,0) as paid_diff_usd,
	  isnull(newclaims.os_usd,0) as new_claims_os_usd,
	  isnull(edw.os_usd,0) as edw_os_usd,
	  isnull(newclaims.os_usd,0) - isnull(edw.os_usd,0) as os_diff_usd
	  from
	  newclaims full outer join edw
	  on newclaims.PolicyNumber = edw.policynumber and newclaims.ccy=edw.ccy
	  where
	  abs(isnull(newclaims.paid_orig,0) - isnull(edw.paid_orig,0)) >5 or
	  abs(isnull(newclaims.os_orig,0) - isnull(edw.os_orig,0)) > 5 or
	  abs(isnull(newclaims.paid_usd,0) - isnull(edw.paid_usd,0)) > 5 or
	  abs(isnull(newclaims.os_usd,0) - isnull(edw.os_usd,0)) > 5
	  order by 1,2
  			FOR XML PATH('policy'), ROOT ('policies')
		)

	SELECT @count = xml.value('count(/policies/policy)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a

	SELECT @paid_diff_orig = xml.value('sum(/policies/policy/paid_diff_orig)', 'float') 
	FROM  (SELECT @data AS XML) AS a
	SELECT @os_diff_orig = xml.value('sum(/policies/policy/os_diff_orig)', 'float') 
	FROM  (SELECT @data AS XML) AS a
	SELECT @paid_diff_usd = xml.value('sum(/policies/policy/paid_diff_usd)', 'float') 
	FROM  (SELECT @data AS XML) AS a
	SELECT @os_diff_usd = xml.value('sum(/policies/policy/os_diff_usd)', 'float') 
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
		, COALESCE(@paid_diff_orig, 0) AS diff_amount
		, 'paid_diff_orig' AS diff_title
		, 'Compares the main Claims Reporting Table to the Claims in Reg EDW' AS diff_desc
	UNION
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@os_diff_orig, 0) AS diff_amount
		, 'os_diff_orig' AS diff_title
		, 'Compares the main Claims Reporting Table to the Claims in Reg EDW' AS diff_desc
	UNION
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@paid_diff_usd, 0) AS diff_amount
		, 'paid_diff_usd' AS diff_title
		, 'Compares the main Claims Reporting Table to the Claims in Reg EDW' AS diff_desc
	UNION
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@os_diff_usd, 0) AS diff_amount
		, 'os_diff_usd' AS diff_title
		, 'Compares the main Claims Reporting Table to the Claims in Reg EDW' AS diff_des


END
