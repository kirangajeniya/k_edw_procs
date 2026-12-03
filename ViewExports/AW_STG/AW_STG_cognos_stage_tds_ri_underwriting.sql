
--SELECT * FROM [cognos].[stage_tds_ri_underwriting]


/************************************************************************************************************************************

**		Name:	[AW_STG].[cognos].[stage_tds_ri_underwriting]
**
**		Date:	      Author:				     Description:
**		----------	-----------------	 ---------------------------------------
**		20/01/2022  Robert Mc Gonigle  Initial creation for Phoenix project.
***************************************************************************************************************************************/

CREATE VIEW [cognos].[stage_tds_ri_underwriting]
AS

-- OPENBOX
SELECT 
CNTRCT_SEC_NBR, PREM_CURR_CD, ADJ_DT_FROM, ADJ_DT_TO, SUBJ_PREM, EST_PREM, DPST_PREM, FLAT_MIN_PREM, AWAC_EST_PREM
, INIT_EST_PREM, BRKRG_FEE, SUBJ_PREM_USD, EST_PREM_USD, DPST_PREM_USD, FLAT_MIN_PREM_USD, AWAC_EST_PREM_USD
, INIT_EST_PREM_USD, BRKRG_FEE_USD
--OB only fields:
, AWAC_BRKRG_FEE, AWAC_BRKRG_FEE_USD, AWAC_EST_NET_PREM, AWAC_EST_NET_PREM_USD, EST_NET_PREM, EST_NET_PREM_USD
, REV_CD_CD, REV_CD_DESC, REV_CD_PCT, WRTN_LN_PCT, EST_LN_PCT, ORIG_EXCHANGE_RATE, CURR_EXCHANGE_RATE, AUDIT_NBR
, AWAC_DPST_PREM, AWAC_FLAT_MIN_PREM, AWAC_DPST_PREM_USD, AWAC_FLAT_MIN_PREM_USD,	CNTRCT_PREM_CURR_CD, CNTRCT_EST_PREM
, CNTRCT_EST_NET_PREM, CNTRCT_AWAC_EST_PREM, CNTRCT_AWAC_EST_NET_PREM, CNTRCT_EXCHANGE_RATE, CNTRCT_BRKRG_FEE
, CNTRCT_AWAC_BRKRG_FEE, EXPOS_CNTRY_CD, EXPOS_CNTRY_NM, SGN_LN_PCT, ACTL_SGN_LN_PCT, ACTL_SGN_ORDER_PCT
, PS.dAWCombinedRatio AS AW_Combined_Ratio
--edw2 fields:
, concatenated_audit_string, hash_byte_audit_number, audit_number, edw_audit_number, source_key
FROM EDW_Staging.openbox.tds_ri_financials TDS
          INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps
          ON ps.lPolicySectionKey = TDS.lPolicySectionKey

--SELECT * FROM EDW_Staging.dbo.TIRS_STG_TDS_Contract_LLYDS TDS
--SELECT * FROM EDW_Staging.dbo.TIRS_STG_TDS_Contract

--, lPolicyLiabilityKey, lPolicyActivityKey, lPolicyLiabilityDeductionKey


/*
UNION ALL

-- PHOENIX

SELECT CNTRCT_SEC_NBR, PREM_CURR_CD, ADJ_DT_FROM, ADJ_DT_TO, SUBJ_PREM, EST_PREM, DPST_PREM, FLAT_MIN_PREM, AWAC_EST_PREM
, INIT_EST_PREM, BRKRG_FEE, SUBJ_PREM_USD, EST_PREM_USD, DPST_PREM_USD, FLAT_MIN_PREM_USD, AWAC_EST_PREM_USD
, INIT_EST_PREM_USD, BRKRG_FEE_USD

--OB only fields:
, NULL AS AWAC_BRKRG_FEE, NULL AS AWAC_BRKRG_FEE_USD, NULL AS AWAC_EST_NET_PREM, NULL AS AWAC_EST_NET_PREM_USD
, NULL AS EST_NET_PREM, NULL AS EST_NET_PREM_USD, NULL AS REV_CD_CD
, 'Premium' AS REV_CD_DESC  -- Hard coded for TIRS, set for OB only
, NULL AS REV_CD_PCT
, NULL AS WRTN_LN_PCT, NULL AS EST_LN_PCT, NULL AS ORIG_EXCHANGE_RATE, NULL AS CURR_EXCHANGE_RATE
, 0 AS AUDIT_NBR  -- decimal field, can't store edw2 audit number, also hard coded for TIRS, set for OB only
, NULL AS AWAC_DPST_PREM, NULL AS AWAC_FLAT_MIN_PREM, NULL AS AWAC_DPST_PREM_USD, NULL AS AWAC_FLAT_MIN_PREM_USD
,	NULL AS CNTRCT_PREM_CURR_CD, NULL AS CNTRCT_EST_PREM, NULL AS CNTRCT_EST_NET_PREM, NULL AS CNTRCT_AWAC_EST_PREM
, NULL AS CNTRCT_AWAC_EST_NET_PREM, NULL AS CNTRCT_EXCHANGE_RATE, NULL AS CNTRCT_BRKRG_FEE, NULL AS CNTRCT_AWAC_BRKRG_FEE
, NULL AS EXPOS_CNTRY_CD, NULL AS EXPOS_CNTRY_NM, NULL AS SGN_LN_PCT, NULL AS ACTL_SGN_LN_PCT, NULL AS ACTL_SGN_ORDER_PCT
, 0.00 AS AW_Combined_Ratio

--edw2 fields:
, concatenated_audit_string, hash_byte_audit_number, audit_number, edw_audit_number, source_key
FROM EDW_Staging.[phoenix].tds_ri_underwriting
*/

