-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_And_Assumed


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_And_Assumed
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

	--this sql checks that edw and the ob views net premiums match 

;WITH    ob
          AS ( SELECT   a.businesstype ,
                        a.policynumber ,
                        SUM(a.Written_Premium_Net_USD_Reporting) AS wp_net_usd
               FROM     edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_monthly a with (nolock)
			   --WHERE InceptionDate < '01-jan-2014'
         where reportingperiodnumeric=@ap_numeric_current
		 AND a.PolicyStatus <> 'Submission Data Entry'
               GROUP BY a.policynumber ,
                        a.businesstype
             ),
        edw
          AS ( 

select "T1"."PLCY_NBR" AS "Policy_Number", 'Direct' AS "businesstype", sum("RS_Direct_Underwriting"."NETPREMIUMUSD") AS "Net_Premium_USD"
 from (((((
select *
 from "EDW_PREPROD"."dbo"."ATT_PLCY_EDW"
 where  NOT "ICP" is null) "ATT_PLCY" INNER JOIN (
select "MAP_POLICY_DIRECT"."BE_ID" AS "BE_ID", "MAP_POLICY_DIRECT"."MSTR_PLCY_CD" AS "MSTR_PLCY_CD", "MAP_POLICY_DIRECT"."PLCY_NBR" AS "PLCY_NBR"
 from "EDW_PREPROD"."dbo"."vw_MAP_POLICY_DIRECT_EDW" "MAP_POLICY_DIRECT", "EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "ATT_PLCY_SECT_DET_DIRECT", "EDW_PREPROD"."dbo"."ATT_COV_EDW" "ATT_PLCY_COV_DIRECT"
 where "MAP_POLICY_DIRECT"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT"."BE_ID" and "MAP_POLICY_DIRECT"."COV" = "ATT_PLCY_COV_DIRECT"."BE_ID" and "ATT_PLCY_COV_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_COV_DIRECT"."END_DATE" > getdate() and "ATT_PLCY_SECT_DET_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_SECT_DET_DIRECT"."END_DATE" > getdate()) "T1" on "ATT_PLCY"."MSTR_PLCY_CD" = "T1"."MSTR_PLCY_CD") INNER JOIN "EDW_PREPROD"."WHSUSR"."RS_Direct_Underwriting" "RS_Direct_Underwriting" on "T1"."BE_ID" = "RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID") INNER JOIN (
select *
 from "EDW_PREPROD"."dbo"."MAP_TIME" "MAP_TIME"
 where "MAP_TIME"."MONTH_" <> '$NOOID' and "MAP_TIME"."DAY_" = '$NOOID') "MAP_TIME_ACCOUNTINGPERIOD" on "RS_Direct_Underwriting"."ACCOUNTING_PERIOD_MONTH__" = "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID") INNER JOIN (
select *
 from "EDW_PREPROD"."dbo"."MAP_TRX_BRCH" "MAP_TRX_BRCH"
 where "MAP_TRX_BRCH"."start_date" <= getdate() and "MAP_TRX_BRCH"."end_date" > getdate()) "MAP_TRANSACTION_BRANCH" on "MAP_TRANSACTION_BRANCH"."BE_ID" = "RS_Direct_Underwriting"."TXN_BRCH_OID") LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_AFFILIATE_EDW" "ATT_PLCY_AFFILIATE_EDW" on "T1"."PLCY_NBR" = "ATT_PLCY_AFFILIATE_EDW"."PLCY_NBR"
 where case  when isnull("ATT_PLCY"."MasterAffiliateFlag", 'X') in ('A', 'S') then "ATT_PLCY_AFFILIATE_EDW"."AFFILIATE_BRANCH_NAME" else "MAP_TRANSACTION_BRANCH"."TXN_BRCH_NAME" end  like '%lloyds%' and 
 replace("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE", 'M', '/') <= @ap_code_current --changeme
 and replace("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE", 'M', '/') > '2001/11'
 group by "T1"."PLCY_NBR"
               UNION
               
               SELECT   CASE WHEN mc.CONTRACT_REFERENCE <> ''
                             THEN mc.CONTRACT_REFERENCE
                             ELSE mc.CONTRACT_NBR
                        END AS Contract_Number ,
                        'Assumed' as businesstype,
                        SUM(WRTN_PREM_USD - COMM_USD - OVR_COMM_USD
                            - SLDNG_SCL_COMM_USD - TIRS_ACCT_BRKRG_USD
                            - OTHR_EXPNS_USD - PREM_TAX_USD --+ TAX_REFUND_USD 
                            - TAX_NON_REFUND_USD
                            ) AS Net_Premium_USD
               FROM     EDW_PREPROD.dbo.MAP_CONTRACT_edw mc ,
                        EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs ,
                        EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT ,
                        EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT
               WHERE    MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
                        AND mc.START_DATE <= GETDATE()
                        AND mc.END_DATE > GETDATE()
                        AND cs.START_DATE <= GETDATE()
                        AND cs.END_DATE > GETDATE()
                        AND cs.BE_ID = mc.CNTRCT_SEC
                        AND ( mc.RPT_OFF_NAME IN ( 'Lloyds',
                                                   'Miami Lloyds Coverholder',
												   'Lloyds China' )
                              OR mc.PLCY_SRC = 'OPENBOX'
                            )
						AND mc.TIRS_UW_ASSM_CEDED_CD = 'A'
                        AND FACT_ACCT.CONTRACT_OID = mc.BE_ID
      and MAP_REGT_DT.K2PERIOD_OF_TIME <= @ap_start_current --changeme
               GROUP BY CASE WHEN mc.CONTRACT_REFERENCE <> ''
                             THEN mc.CONTRACT_REFERENCE
                             ELSE mc.CONTRACT_NBR
                        END
             )
		
		SELECT @data = (SELECT  COALESCE(ob.policynumber, edw.policy_number) AS policynumber ,
					ob.businesstype ,
					SUM(ISNULL(ob.wp_net_usd, 0)) AS ob_view_nwp_usd ,
					SUM(ISNULL(edw.Net_Premium_USD, 0)) AS regedw_nwp_usd ,
					SUM(ABS(ISNULL(ob.wp_net_usd, 0) - ISNULL(edw.Net_Premium_USD, 0))) AS diff
				FROM    edw
						FULL OUTER JOIN ob ON ob.policynumber = edw.policy_number
				WHERE   ABS(ISNULL(ob.wp_net_usd, 0) - ISNULL(edw.Net_Premium_USD, 0)) > 5
				GROUP BY COALESCE(ob.policynumber, edw.policy_number) ,
						ob.BusinessType
				ORDER BY SUM(ABS(ISNULL(ob.wp_net_usd, 0) - ISNULL(edw.Net_Premium_USD, 0))) DESC
				FOR XML PATH('policy'), ROOT ('policies')
				) 


		SELECT @count = xml.value('count(/policies/policy/diff)', 'numeric') 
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
			, @count AS count_policy
			, @sum AS diff_amount
			, 'Compares the main Lloyds Monthly Reporting Table with Reg EDW (RSDU and RSRIAcct)' AS diff_desc


END
