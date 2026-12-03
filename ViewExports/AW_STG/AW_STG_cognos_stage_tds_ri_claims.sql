
--SELECT * FROM [cognos].[stage_tds_ri_claims]


/************************************************************************************************************************************

**		Name:	[AW_STG].[cognos].[stage_tds_ri_claims]
**
**		Date:	      Author:				     Description:
**		----------	-----------------	 ---------------------------------------
**		26/11/2021  Robert Mc Gonigle  Initial creation for Phoenix project.
***************************************************************************************************************************************/

CREATE VIEW [cognos].[stage_tds_ri_claims]
AS

--we don't want to do a lot of work in this view, leave that to the edw_preprod.tds proc
--get exchange rate in tds/rs proc?

-- OPENBOX
SELECT
       CLM_TXN_CD
     , TXN_CURR_CD
     , STLMT_CURR_CD
     , CLM_CURR_CD
     , CNTRCT_SEC_NBR
     , ACCNT_YR
     , REGT_DT
	   , PYMNT_REQ_DT
	   , LAST_MOD_TCH_DT
     , SUN_EXPRT_DT
     , ENTR_DT
     , LOSS_DT
     , RPRT_DT
     , DSP_DT
     , CDNT_CLSD_DT
     , PLCY_PRD_FRM
     , PLCY_PRD_TO
     , LAST_MOD_DT
     , TRANSACTION_DATE  -- this is important - should be the date the transaction arrived in EDW I think - add to proc that loads this table
     , TRANSACTION_REFERENCE
     , CLM_CD
     , AWAC_EXPNS_UNITS
     , CHNG_AC_RES_UNITS
     , CHNG_LAE_UNITS
     , CHNG_RES_UNITS
     , CHNG_RES_FGU_UNITS
     , EXPNS_AMT_UNITS
     , EXPNS_FGU_UNITS
     , IDMNT_AMT_UNITS
     , IDMNT_FGU_UNITS
     , REC_AMT_UNITS
     , RINST_PREM_UNITS
     , STLMT_AMT_UNITS
     , TAX_UNITS
     , BRKRG_UNITS
     , CHG_TOTAL_INCURRED_UNITS
     , CLAIM_TOTAL_PAID_UNITS
     , TOT_PAID
     , CHG_TOT_INCURRED
     , AWAC_EXPNS
     , CHNG_AC_RESRV
     , CHNG_LAE
     , CHNG_RESRV
     , CHNG_RES_FGU
     , EXPNS_AMT
     , EXP_FGU
     , IDMNT_AMT
     , IDMNT_FGU
     , REC_AMT
     , RINST_PREM
     , STLMT_AMT
     , TAX
     , BRKRG
     ,concatenated_audit_string
     ,[audit_number]
     ,[source_key]
--SELECT * 
FROM edw_staging.openbox.tds_ri_claims stg
LEFT JOIN EDW_PREPROD..MAP_TIME mtap_ENTR_DT
ON stg.ENTR_DT COLLATE DATABASE_DEFAULT = mtap_ENTR_DT.DAY__NAME


UNION ALL

-- TIRS
SELECT
       CLM_TXN_CD
     , TXN_CURR_CD
     , STLMT_CURR_CD
     , CLM_CURR_CD
     , CNTRCT_SEC_NBR
     , ACCNT_YR
     , REGT_DT
	   , PYMNT_REQ_DT
	   , LAST_MOD_TCH_DT
     , SUN_EXPRT_DT
     , ENTR_DT
     , LOSS_DT
     , RPRT_DT
     , DSP_DT
     , CDNT_CLSD_DT
     , PLCY_PRD_FRM
     , PLCY_PRD_TO
     , LAST_MOD_DT
     , TRANSACTION_DATE  -- this is important - should be the date the transaction arrived in EDW I think - add to proc that loads this table
     , TRANSACTION_REFERENCE
     , CLM_CD
     , AWAC_EXPNS_UNITS
     , CHNG_AC_RES_UNITS
     , CHNG_LAE_UNITS
     , CHNG_RES_UNITS
     , CHNG_RES_FGU_UNITS
     , EXPNS_AMT_UNITS
     , EXPNS_FGU_UNITS
     , IDMNT_AMT_UNITS
     , IDMNT_FGU_UNITS
     , REC_AMT_UNITS
     , RINST_PREM_UNITS
     , STLMT_AMT_UNITS
     , TAX_UNITS
     , BRKRG_UNITS
     , CHG_TOTAL_INCURRED_UNITS
     , CLAIM_TOTAL_PAID_UNITS
     , TOT_PAID
     , CHG_TOT_INCURRED
     , AWAC_EXPNS
     , CHNG_AC_RESRV
     , CHNG_LAE
     , CHNG_RESRV
     , CHNG_RES_FGU
     , EXPNS_AMT
     , EXP_FGU
     , IDMNT_AMT
     , IDMNT_FGU
     , REC_AMT
     , RINST_PREM
     , STLMT_AMT
     , TAX
     , BRKRG
     ,concatenated_audit_string
     ,[audit_number]
     ,[source_key]
FROM EDW_Staging.tirs.tds_ri_claims

