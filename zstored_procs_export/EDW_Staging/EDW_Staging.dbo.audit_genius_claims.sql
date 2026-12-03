-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_genius_claims



/*
SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1

SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1

*/

--exec edw_staging.dbo.audit_genius_claims

CREATE PROCEDURE dbo.audit_genius_claims
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_genius_claims
	**		Desc:	Writes the edw and genius claims values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/24/2015  Robert Mc Gonigle  Updated to log correctly in etl_controller.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Updated so that both values have the same sign.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.
	**	2018-11-24	Gray Eastaugh	Syntax error in Genius Gross Paid loss was preventing it from updating (for a long time).
	**  2019-12-16	Gray Eastaugh	Temporary inclusion of loading Dec 2019 Claim transactions/missing MPD rows through EDW2
		2020-01-09	Gray Eastaugh	Extend the window to include transactions past Dec 2019 until a permanent EDW2 solution is developed
		2020-03-28	Gray Eastaugh	Update the Genius logic for EDW to reflect the change made to Genius source audit by Colin Daley
		2020-10-19	Gray Eastaugh	Update the EDW2 Genius insert logic to all SD level items when populating MPD for Cov rows
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        	  

-- Temp EDW2 data patch for Genius missing coverages and claims
IF EXISTS(SELECT 1 FROM EDW_PREPROD.dbo.map_policy_direct_GNS_EDW_CLM)
BEGIN
		INSERT INTO EDW_PREPROD.dbo.MAP_POLICY_DIRECT
		(
			BE_ID,
			START_DATE,
			END_DATE,
			UL,
			BRCH_GRP,
			BRCH_GRP_NAME,
			BRCHGRP_CD,
			HIGHLVL_BRKRGRP,
			HIGHLVL_BRKRGRP_NAME,
			HIGHLVL_BRKRGRP_CD,
			SKELETON_RISK_FLG,
			SKELETON_RISK_FLG_NAME,
			SKELETON_RISK_FLG_CD,
			AUTHORIZED_FLG,
			AUTHORIZED_FLG_NAME,
			AUTHORIZED_FLG_CD,
			MASTERCLASS1,
			MASTERCLASS1_NAME,
			MASTERCLASS1_CD,
			RENEW_BUS,
			RENEW_BUS_NAME,
			RENEW_BUS_CD,
			ASSMD_DIRECT,
			ASSMD_DIRECT_NAME,
			ASSMD_DIRECT_CD,
			RISK_LOC_REG,
			RISK_LOC_REG_NAME,
			RISK_LOC_REG_CD,
			RISK_LOC_CTRY,
			RISK_LOC_CTRY_NAME,
			RISK_LOC_CTRY_CD,
			RISK_LOC_ST,
			RISK_LOC_ST_NAME,
			RISK_LOC_ST_CD,
			GEO_CLASS,
			GEO_CLASS_NAME,
			GEO_CLASS_CD,
			CONST,
			CONST_NAME,
			CONST_CD,
			PLCY_INTRNL_STAT,
			PLCY_INTRNL_STAT_NAME,
			PLCY_INTRNL_STAT_CD,
			PLCY_COV_TYPE,
			PLCY_COV_TYPE_NAME,
			PLCY_COV_TYPE_CD,
			INWD_OTWD,
			INWD_OTWD_NAME,
			INWD_OTWD_CD,
			PLCY_TYPE,
			PLCY_TYPE_NAME,
			PLCY_TYPE_CD,
			NEW_RENEW,
			NEW_RENEW_NAME,
			NEW_RENEW_CD,
			PLCY_FORM,
			PLCY_FORM_NAME,
			PLCY_FORM_CD,
			PLCY_TERM,
			PLCY_TERM_NAME,
			PLCY_TERM_CD,
			PROD,
			PROD_NAME,
			PROD_CD,
			CANC_TERM,
			CANC_TERM_NAME,
			CANC_TERM_CD,
			REASON,
			REASON_NAME,
			REASON_CD,
			INST_FREQ,
			INST_FREQ_NAME,
			INST_FREQ_CD,
			PLCY_STAT,
			PLCY_STAT_NAME,
			PLCY_STAT_CD,
			PLCY_REC_TYPE,
			PLCY_REC_TYPE_NAME,
			PLCY_REC_TYPE_CD,
			CTRY_OF_ORIG,
			CTRY_OF_ORIG_NAME,
			CTRY_OF_ORIG_CD,
			NBR_OF_INST,
			NBR_OF_INST_NAME,
			NBR_OF_INST_CD,
			LOB,
			LOB_NAME,
			LOB_CD,
			PUC,
			PUC_NAME,
			PUC_CD,
			PROD_GRP,
			PROD_GRP_NAME,
			PROD_GRP_CD,
			UW,
			UW_NAME,
			UW_FIRST_NM,
			UW_LAST_NM,
			UW_CD,
			U_A,
			U_A_NAME,
			U_A_FIRST_NM,
			U_A_LAST_NM,
			U_A_CD,
			INSRD,
			INSRD_NAME,
			INSRD_REG,
			INSRD_CTRY,
			INSRD_ST,
			INSRD_NAIC,
			INSRD_LEGAL_NM,
			INSRD_ADDR_NM,
			INSRD_ADDR,
			INSRED_POSTAL_CD,
			INSRD_FORTUNE_500,
			INSRD_MKT_CAP,
			INSRD_ANN_REV,
			INSRD_D_AND_B,
			INSRD_PHONE_NBR,
			INSRD_FAX_NBR,
			INSRD_CD,
			ASSRD,
			ASSRD_NAME,
			ASSRD_ADDR_1,
			ASSRD_ADDR_2,
			ASSRD_ADDR_3,
			ASSRD_ADDR_4,
			ASSRD_ADDR_5,
			ASSRD_REG,
			ASSRD_CTRY,
			ASSRD_ST,
			ASSRD_NAIC,
			ASSRD_LEGAL_NM,
			ASSRD_ADDR_NM,
			ASSRD_ADDR,
			ASSRD_POSTAL_CD,
			ASSRD_FORTUNE_500,
			ASSRD_MKT_CAP,
			ASSRD_ANN_REV,
			ASSRD_D_AND_B,
			ASSRD_PHONE_NBR,
			ASSRD_NFP_FLG,
			ASSRD_FAX_NBR,
			ASSRD_CD,
			ASSR_RPII_FLG,
			ASSURED_TOTAL_REVENUE,
			ASSURED_GENERAL_2,
			ASSURED_GENERAL_1,
			REASSRD,
			REASSRD_NAME,
			REASSRD_REG,
			REASSRD_CTRY,
			REASSRD_ST,
			REASSRD_NAIC,
			REASSRD_LEGAL_NM,
			REASSRD_ADDR_NM,
			REASSRD_ADDR,
			REASSRD_POSTAL_CD,
			REASSRD_FORTUNE_500,
			REASSRD_MKT_CAP,
			REASSRD_ANN_REV,
			REASSRD_D_AND_B,
			REASSRD_PHONE_NBR,
			REASSRD_FAX_NBR,
			REASSRD_NFP_FLG,
			REASSRD_CODE,
			REASSURED_RPII_FLAG,
			REASSURED_GENERAL_1,
			REASSURED_GENERAL_2,
			REASSURED_TOTAL_REVENUE,
			RSC,
			RSC_NAME,
			RSC_REG,
			RSC_OTRY,
			RSC_ST,
			RSC_NAIC,
			RSC_LEGAL_NM,
			RSC_ADDR_NM,
			RSC_ADDR,
			RSC_POSTAL_CD,
			RSC__FORTUNE_500,
			RSC_MKT_CAP,
			RSC_ANN_REV,
			RSC_D_AND_B,
			RSC_PHONE_NBR,
			RSC_FAX_NBR,
			RSC_CD,
			ORIG_BRKR,
			ORIG_BRKR_NAME,
			ORIG_BRKR_ADDR_1,
			ORIG_BRKR_ADDR_2,
			ORIG_BRKR_CITY,
			ORIG_BRKR_POSTAL_CD,
			ORIG_BRKR_CTRY,
			ORIG_BRKR_PHONE_NBR,
			ORIG_BRKR_FAX_NBR,
			ORIG_BRKR_CD,
			CAPTIVE,
			CAPTIVE_NAME,
			CAPTIVE_STREET_1,
			CAPTIVE_STREET_2,
			CAPTIVE_CITY,
			CAPTIVE_ST,
			CAPTIVE_POSTAL_CD,
			CAPTIVE_CTRY,
			CAPTIVE_CD,
			BRKR_CONT,
			BRKR_CONT_NAME,
			BRKR_CONT_COMP_CD,
			BRKR_CONT_COMP_NM,
			BRKR_CONT_CD,
			ORIG_BRKR_CONT_CD,
			MSTR_PLCY,
			MSTR_PLCY_NAME,
			MSTR_PLCY_CD,
			MSTR_PLCY_TYPE,
			MSTR_PLCY_MTYPES,
			MSTR_PLCY_1,
			MSTR_PLCY_NAME_1,
			MSTR_PLCY_CD_1,
			MSTR_PLCY_TYPE_1,
			MSTR_PLCY_MTYPES_1,
			MSTR_PLCY_2,
			MSTR_PLCY_NAME_2,
			MSTR_PLCY_CD_2,
			MSTR_PLCY_TYPE_2,
			MSTR_PLCY_MTYPES_2,
			MSTR_PLCY_3,
			MSTR_PLCY_NAME_3,
			MSTR_PLCY_CD_3,
			MSTR_PLCY_TYPE_3,
			MSTR_PLCY_MTYPES_3,
			PLCY_SECT_DET,
			PLCY,
			PLCY_NAME,
			PLCY_ENDRSMNT_NUM,
			PLCY_NBR,
			PLCY_RENEW_OF,
			LAST_UPDT_DT,
			AWAC_PCT_SHARE,
			COMM_P_1,
			INCEPT__1,
			EXP__1,
			WRTTN_DT,
			RECVD_DT,
			BOUND_DT,
			QUOTE_DT,
			PENDLIT_DT,
			PLCY_CD,
			UW__1,
			PLCY_ADMITTED_FLAG,
			PLCY_SECT,
			PLCY_SECT_NAME,
			SECT_STAT,
			SECT_TYPE,
			PLCY_SECT_CD,
			COV,
			BRKRGRP,
			BRKRGRP_NAME,
			BRKRGRP_CD,
			BRANCH,
			BRANCH_NAME,
			BRANCH_CD,
			PROD_DEPT,
			PROD_DEPT_NAME,
			PROD_DEPT_CD,
			ASLOB,
			ASLOB_NAME,
			ASLOB_CODE,
			NYFTZ,
			BRKR,
			BRKR_NAME,
			BRKR_ADDR_LN_5,
			BRKR_ADDR_LN_1,
			BRKR_RPII_FLG,
			BRKR_ADDR_LN_2,
			BRKR_ADDR_LN_3,
			BRKR_ADDR_LN_4,
			BRKR_REG,
			BRKR_CTRY,
			BRKR_LEGAL_NM,
			BRKR_ADDR,
			BRKR_POSTAL_CD,
			BRKR_PHONE_NBR,
			BRKR_FAX_NBR,
			BRKR_FORTUNE_500,
			BRKR_MKT_CAP,
			BRKR_ANN_REV,
			BRKR_D_AND_B,
			BRKR_ST,
			BRKR_ADDR_NM,
			BRKR_CD,
			BRKR_NAIC,
			BROKER_GENERAL_1,
			BROKER_GENERAL_2,
			BROKER_TOTAL_REVENUE,
			SECT,
			SECT_NAME,
			SECT_CD,
			WRDNG,
			LOSSADJUSTER,
			SUBJ,
			PLCY_LOB,
			PLCY_LOB_NAME,
			PLCY_LOB_CD,
			PLCY_PUC,
			PLCY_PUC_NAME,
			PLCY_PUC_CD,
			PLCY_PROD_GRP,
			PLCY_PROD_GRP_NAME,
			PLCY_PROD_GRP_CD,
			PLCY_PROD_DEPT,
			PLCY_PROD_DEPT_NAME,
			PLCY_PROD_DEPT_CD,
			PLCY_PROD_SECT,
			PLCY_PROD_SECT_NAME,
			PLCY_PROD_SECT_CD,
			RISK_LOC_CTRY_PARENT,
			RISK_LOC_ST_PARENT,
			RISK_LOC_REG_PARENT,
			BROKER_EMAIL,
			ASSRD_TICKER,
			policy_source,
			modify_datetime,
			source_key,
			INCLUDE_in_view
		)
	SELECT 
			CovEdw2.BE_ID,
			mpd.START_DATE,
			mpd.END_DATE,
			mpd.UL,
			mpd.BRCH_GRP,
			mpd.BRCH_GRP_NAME,
			mpd.BRCHGRP_CD,
			mpd.HIGHLVL_BRKRGRP,
			mpd.HIGHLVL_BRKRGRP_NAME,
			mpd.HIGHLVL_BRKRGRP_CD,
			mpd.SKELETON_RISK_FLG,
			mpd.SKELETON_RISK_FLG_NAME,
			mpd.SKELETON_RISK_FLG_CD,
			mpd.AUTHORIZED_FLG,
			mpd.AUTHORIZED_FLG_NAME,
			mpd.AUTHORIZED_FLG_CD,
			mpd.MASTERCLASS1,
			mpd.MASTERCLASS1_NAME,
			mpd.MASTERCLASS1_CD,
			mpd.RENEW_BUS,
			mpd.RENEW_BUS_NAME,
			mpd.RENEW_BUS_CD,
			mpd.ASSMD_DIRECT,
			mpd.ASSMD_DIRECT_NAME,
			mpd.ASSMD_DIRECT_CD,
			mpd.RISK_LOC_REG,
			mpd.RISK_LOC_REG_NAME,
			mpd.RISK_LOC_REG_CD,
			mpd.RISK_LOC_CTRY,
			mpd.RISK_LOC_CTRY_NAME,
			mpd.RISK_LOC_CTRY_CD,
			mpd.RISK_LOC_ST,
			mpd.RISK_LOC_ST_NAME,
			mpd.RISK_LOC_ST_CD,
			mpd.GEO_CLASS,
			mpd.GEO_CLASS_NAME,
			mpd.GEO_CLASS_CD,
			mpd.CONST,
			mpd.CONST_NAME,
			mpd.CONST_CD,
			mpd.PLCY_INTRNL_STAT,
			mpd.PLCY_INTRNL_STAT_NAME,
			mpd.PLCY_INTRNL_STAT_CD,
			mpd.PLCY_COV_TYPE,
			mpd.PLCY_COV_TYPE_NAME,
			mpd.PLCY_COV_TYPE_CD,
			mpd.INWD_OTWD,
			mpd.INWD_OTWD_NAME,
			mpd.INWD_OTWD_CD,
			mpd.PLCY_TYPE,
			mpd.PLCY_TYPE_NAME,
			mpd.PLCY_TYPE_CD,
			mpd.NEW_RENEW,
			mpd.NEW_RENEW_NAME,
			mpd.NEW_RENEW_CD,
			mpd.PLCY_FORM,
			mpd.PLCY_FORM_NAME,
			mpd.PLCY_FORM_CD,
			mpd.PLCY_TERM,
			mpd.PLCY_TERM_NAME,
			mpd.PLCY_TERM_CD,
			mpd.PROD,
			mpd.PROD_NAME,
			mpd.PROD_CD,
			mpd.CANC_TERM,
			mpd.CANC_TERM_NAME,
			mpd.CANC_TERM_CD,
			mpd.REASON,
			mpd.REASON_NAME,
			mpd.REASON_CD,
			mpd.INST_FREQ,
			mpd.INST_FREQ_NAME,
			mpd.INST_FREQ_CD,
			mpd.PLCY_STAT,
			mpd.PLCY_STAT_NAME,
			mpd.PLCY_STAT_CD,
			mpd.PLCY_REC_TYPE,
			mpd.PLCY_REC_TYPE_NAME,
			mpd.PLCY_REC_TYPE_CD,
			mpd.CTRY_OF_ORIG,
			mpd.CTRY_OF_ORIG_NAME,
			mpd.CTRY_OF_ORIG_CD,
			mpd.NBR_OF_INST,
			mpd.NBR_OF_INST_NAME,
			mpd.NBR_OF_INST_CD,
			mpd.LOB,
			mpd.LOB_NAME,
			mpd.LOB_CD,
			mpd.PUC,
			mpd.PUC_NAME,
			mpd.PUC_CD,
			mpd.PROD_GRP,
			mpd.PROD_GRP_NAME,
			mpd.PROD_GRP_CD,
			mpd.UW,
			mpd.UW_NAME,
			mpd.UW_FIRST_NM,
			mpd.UW_LAST_NM,
			mpd.UW_CD,
			mpd.U_A,
			mpd.U_A_NAME,
			mpd.U_A_FIRST_NM,
			mpd.U_A_LAST_NM,
			mpd.U_A_CD,
			mpd.INSRD,
			mpd.INSRD_NAME,
			mpd.INSRD_REG,
			mpd.INSRD_CTRY,
			mpd.INSRD_ST,
			mpd.INSRD_NAIC,
			mpd.INSRD_LEGAL_NM,
			mpd.INSRD_ADDR_NM,
			mpd.INSRD_ADDR,
			mpd.INSRED_POSTAL_CD,
			mpd.INSRD_FORTUNE_500,
			mpd.INSRD_MKT_CAP,
			mpd.INSRD_ANN_REV,
			mpd.INSRD_D_AND_B,
			mpd.INSRD_PHONE_NBR,
			mpd.INSRD_FAX_NBR,
			mpd.INSRD_CD,
			mpd.ASSRD,
			mpd.ASSRD_NAME,
			mpd.ASSRD_ADDR_1,
			mpd.ASSRD_ADDR_2,
			mpd.ASSRD_ADDR_3,
			mpd.ASSRD_ADDR_4,
			mpd.ASSRD_ADDR_5,
			mpd.ASSRD_REG,
			mpd.ASSRD_CTRY,
			mpd.ASSRD_ST,
			mpd.ASSRD_NAIC,
			mpd.ASSRD_LEGAL_NM,
			mpd.ASSRD_ADDR_NM,
			mpd.ASSRD_ADDR,
			mpd.ASSRD_POSTAL_CD,
			mpd.ASSRD_FORTUNE_500,
			mpd.ASSRD_MKT_CAP,
			mpd.ASSRD_ANN_REV,
			mpd.ASSRD_D_AND_B,
			mpd.ASSRD_PHONE_NBR,
			mpd.ASSRD_NFP_FLG,
			mpd.ASSRD_FAX_NBR,
			mpd.ASSRD_CD,
			mpd.ASSR_RPII_FLG,
			mpd.ASSURED_TOTAL_REVENUE,
			mpd.ASSURED_GENERAL_2,
			mpd.ASSURED_GENERAL_1,
			mpd.REASSRD,
			mpd.REASSRD_NAME,
			mpd.REASSRD_REG,
			mpd.REASSRD_CTRY,
			mpd.REASSRD_ST,
			mpd.REASSRD_NAIC,
			mpd.REASSRD_LEGAL_NM,
			mpd.REASSRD_ADDR_NM,
			mpd.REASSRD_ADDR,
			mpd.REASSRD_POSTAL_CD,
			mpd.REASSRD_FORTUNE_500,
			mpd.REASSRD_MKT_CAP,
			mpd.REASSRD_ANN_REV,
			mpd.REASSRD_D_AND_B,
			mpd.REASSRD_PHONE_NBR,
			mpd.REASSRD_FAX_NBR,
			mpd.REASSRD_NFP_FLG,
			mpd.REASSRD_CODE,
			mpd.REASSURED_RPII_FLAG,
			mpd.REASSURED_GENERAL_1,
			mpd.REASSURED_GENERAL_2,
			mpd.REASSURED_TOTAL_REVENUE,
			mpd.RSC,
			mpd.RSC_NAME,
			mpd.RSC_REG,
			mpd.RSC_OTRY,
			mpd.RSC_ST,
			mpd.RSC_NAIC,
			mpd.RSC_LEGAL_NM,
			mpd.RSC_ADDR_NM,
			mpd.RSC_ADDR,
			mpd.RSC_POSTAL_CD,
			mpd.RSC__FORTUNE_500,
			mpd.RSC_MKT_CAP,
			mpd.RSC_ANN_REV,
			mpd.RSC_D_AND_B,
			mpd.RSC_PHONE_NBR,
			mpd.RSC_FAX_NBR,
			mpd.RSC_CD,
			mpd.ORIG_BRKR,
			mpd.ORIG_BRKR_NAME,
			mpd.ORIG_BRKR_ADDR_1,
			mpd.ORIG_BRKR_ADDR_2,
			mpd.ORIG_BRKR_CITY,
			mpd.ORIG_BRKR_POSTAL_CD,
			mpd.ORIG_BRKR_CTRY,
			mpd.ORIG_BRKR_PHONE_NBR,
			mpd.ORIG_BRKR_FAX_NBR,
			mpd.ORIG_BRKR_CD,
			mpd.CAPTIVE,
			mpd.CAPTIVE_NAME,
			mpd.CAPTIVE_STREET_1,
			mpd.CAPTIVE_STREET_2,
			mpd.CAPTIVE_CITY,
			mpd.CAPTIVE_ST,
			mpd.CAPTIVE_POSTAL_CD,
			mpd.CAPTIVE_CTRY,
			mpd.CAPTIVE_CD,
			mpd.BRKR_CONT,
			mpd.BRKR_CONT_NAME,
			mpd.BRKR_CONT_COMP_CD,
			mpd.BRKR_CONT_COMP_NM,
			mpd.BRKR_CONT_CD,
			mpd.ORIG_BRKR_CONT_CD,
			mpd.MSTR_PLCY,
			mpd.MSTR_PLCY_NAME,
			mpd.MSTR_PLCY_CD,
			mpd.MSTR_PLCY_TYPE,
			mpd.MSTR_PLCY_MTYPES,
			mpd.MSTR_PLCY_1,
			mpd.MSTR_PLCY_NAME_1,
			mpd.MSTR_PLCY_CD_1,
			mpd.MSTR_PLCY_TYPE_1,
			mpd.MSTR_PLCY_MTYPES_1,
			mpd.MSTR_PLCY_2,
			mpd.MSTR_PLCY_NAME_2,
			mpd.MSTR_PLCY_CD_2,
			mpd.MSTR_PLCY_TYPE_2,
			mpd.MSTR_PLCY_MTYPES_2,
			mpd.MSTR_PLCY_3,
			mpd.MSTR_PLCY_NAME_3,
			CovEdw2.MSTR_PLCY_CD_3,
			mpd.MSTR_PLCY_TYPE_3,
			mpd.MSTR_PLCY_MTYPES_3,
			mpd.PLCY_SECT_DET,
			mpd.PLCY,
			mpd.PLCY_NAME,
			mpd.PLCY_ENDRSMNT_NUM,
			mpd.PLCY_NBR,
			mpd.PLCY_RENEW_OF,
			mpd.LAST_UPDT_DT,
			mpd.AWAC_PCT_SHARE,
			mpd.COMM_P_1,
			mpd.INCEPT__1,
			mpd.EXP__1,
			mpd.WRTTN_DT,
			mpd.RECVD_DT,
			mpd.BOUND_DT,
			mpd.QUOTE_DT,
			mpd.PENDLIT_DT,
			mpd.PLCY_CD,
			mpd.UW__1,
			mpd.PLCY_ADMITTED_FLAG,
			mpd.PLCY_SECT,
			mpd.PLCY_SECT_NAME,
			mpd.SECT_STAT,
			mpd.SECT_TYPE,
			mpd.PLCY_SECT_CD,
			CovEdw2.COV,
			mpd.BRKRGRP,
			mpd.BRKRGRP_NAME,
			mpd.BRKRGRP_CD,
			mpd.BRANCH,
			mpd.BRANCH_NAME,
			mpd.BRANCH_CD,
			mpd.PROD_DEPT,
			mpd.PROD_DEPT_NAME,
			mpd.PROD_DEPT_CD,
			mpd.ASLOB,
			mpd.ASLOB_NAME,
			mpd.ASLOB_CODE,
			mpd.NYFTZ,
			mpd.BRKR,
			mpd.BRKR_NAME,
			mpd.BRKR_ADDR_LN_5,
			mpd.BRKR_ADDR_LN_1,
			mpd.BRKR_RPII_FLG,
			mpd.BRKR_ADDR_LN_2,
			mpd.BRKR_ADDR_LN_3,
			mpd.BRKR_ADDR_LN_4,
			mpd.BRKR_REG,
			mpd.BRKR_CTRY,
			mpd.BRKR_LEGAL_NM,
			mpd.BRKR_ADDR,
			mpd.BRKR_POSTAL_CD,
			mpd.BRKR_PHONE_NBR,
			mpd.BRKR_FAX_NBR,
			mpd.BRKR_FORTUNE_500,
			mpd.BRKR_MKT_CAP,
			mpd.BRKR_ANN_REV,
			mpd.BRKR_D_AND_B,
			mpd.BRKR_ST,
			mpd.BRKR_ADDR_NM,
			mpd.BRKR_CD,
			mpd.BRKR_NAIC,
			mpd.BROKER_GENERAL_1,
			mpd.BROKER_GENERAL_2,
			mpd.BROKER_TOTAL_REVENUE,
			mpd.SECT,
			mpd.SECT_NAME,
			mpd.SECT_CD,
			mpd.WRDNG,
			mpd.LOSSADJUSTER,
			mpd.SUBJ,
			mpd.PLCY_LOB,
			mpd.PLCY_LOB_NAME,
			mpd.PLCY_LOB_CD,
			mpd.PLCY_PUC,
			mpd.PLCY_PUC_NAME,
			mpd.PLCY_PUC_CD,
			mpd.PLCY_PROD_GRP,
			mpd.PLCY_PROD_GRP_NAME,
			mpd.PLCY_PROD_GRP_CD,
			mpd.PLCY_PROD_DEPT,
			mpd.PLCY_PROD_DEPT_NAME,
			mpd.PLCY_PROD_DEPT_CD,
			mpd.PLCY_PROD_SECT,
			mpd.PLCY_PROD_SECT_NAME,
			mpd.PLCY_PROD_SECT_CD,
			mpd.RISK_LOC_CTRY_PARENT,
			mpd.RISK_LOC_ST_PARENT,
			mpd.RISK_LOC_REG_PARENT,
			mpd.BROKER_EMAIL,
			mpd.ASSRD_TICKER,
			mpd.policy_source,
			mpd.modify_datetime,
			mpd.source_key,
			mpd.INCLUDE_in_view-- select count(0)
	FROM 
		EDW_PREPROD.dbo.map_policy_direct_GNS_EDW_CLM CovEdw2
		JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd (NOLOCK)
		ON mpd.MSTR_PLCY_CD_2 = CovEdw2.mstr_plcy_cd_2 collate database_default
		AND mpd.mstr_PLCy_CD_3='Not classified at this level'
		AND mpd.policy_source='GENIUS'
	WHERE 
		CovEdw2.BE_ID NOT IN (SELECT BE_ID FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE POLICY_SOURCE='GENIUS')

END	


IF EXISTS(SELECT 1 FROM EDW_PREPROD.dbo.RS_DIRECT_CLAIM_GNS_EDW_CLM)
BEGIN
	INSERT INTO EDW_PREPROD.whsusr.RS_DIRECT_CLAIM
	(
	    DIRECT_MSTR_PLCY_OID,
	    CEDED_MSTR_PLCY_OID,
	    CLAIM_MVMT_TYPE_2_OID,
	    CLM_SECT_OID,
	    CLM_PAID_FROM_DAY__OID,
	    CLM_PAID_TO_DAY__OID,
	    ENTRY_DATE_DAY__OID,
	    FGU_AMOUNT_OID,
	    GGN_OUTSTANDING_TYPE_OID,
	    ORIG_ORIG_CURR_OID,
	    OUTSTANDING_PAYMENT_OID,
	    RI_ATTACHMENT_SEQUENCE_OI,
	    PAYMENT_DAY__OID,
	    PAYEE_OID,
	    OS_STATUS_OID,
	    POSTING_DAY__OID,
	    REPORTING_DAY__OID,
	    TRANSACTION_DATE_DAY__OID,
	    AUTH_STATUS_OID,
	    CLM_USR_OID,
	    AMOUNT_RETAINED_FLAG_OID,
	    CLAIM_PAYMENT_AUTH_OID,
	    TRANSACTION_REFERENCE,
	    TRANSACTION_DATE,
	    PAYMENT_AUTH_DATE,
	    PAYMENT_AUTH_TIME,
	    CLM_TXN_ASLOB,
	    STATSHEADERSEQ,
	    STATSSECTIONSEQ,
	    CLM_TXN_HDR,
	    CLM_TXN_AMT,
	    CLAIMTRANSACTIONFXRATE,
	    TRANSACTIONICPFLAG,
	    TRANSACTIONICP,
	    CLM_INC_TOT_USD,
	    CLM_IND_PD_RI_ORIG,
	    CLM_IND_RES_FGU_ORIG,
	    CLM_IND_RES_RI_USD,
	    CLM_PD_RI_ORIG,
	    CLM_PD_RI_USD,
	    CLM_PD_USD,
	    CLM_RES_FGU_ORIG,
	    CLM_RES_FGU_USD,
	    CLM_IND_PD_ORIG,
	    CLM_IND_PD_RI_USD,
	    CLM_IND_RES_FGU_USD,
	    CLM_IND_RES_ORIG,
	    CLM_IND_RES_RI_ORIG,
	    CLM_RES_RI_ORIG,
	    CLM_RES_RI_USD,
	    CLM_IND_RES_USD,
	    CLM_PD_GR_USD,
	    CLM_PD_GR_ORIG,
	    CLM_PD_ORIG,
	    CLM_SAL_RES_USD,
	    CLM_SUB_PD_ORIG,
	    CLM_SUB_PD_RI_ORIG,
	    CLM_EXP_PD_RI_USD,
	    CLM_EXP_PD_RI_ORIG,
	    CLM_EXP_PD_ORIG,
	    CLM_EXP_PD_USD,
	    CLM_INC_TOT_ORIG,
	    CLM_INC_TOT_RI_ORIG,
	    CLM_INC_TOT_RI_USD,
	    CLM_IND_PD_USD,
	    CLM_SUB_PD_RI_USD,
	    CLM_SAL_PD_ORIG,
	    CLM_LEG_RES_FGU_ORIG,
	    CLM_LEG_RES_FGU_USD,
	    CLM_LEG_RES_ORIG,
	    CLM_ALAE_PD_RI_USD,
	    CLM_ALAE_PD_USD,
	    CLM_ALAE_RES_FGU_ORIG,
	    CLM_EXP_RES_FGU_ORIG,
	    CLM_EXP_RES_FGU_USD,
	    CLM_EXP_RES_ORIG,
	    CLM_SUB_RES_RI_ORIG,
	    CLM_LEG_RES_RI_ORIG,
	    CLM_LEG_RES_RI_USD,
	    CLM_EXP_RES_RI_ORIG,
	    CLM_EXP_RES_RI_USD,
	    CLM_EXP_RES_USD,
	    CLM_LEG_PD_ORIG,
	    CLM_LEG_PD_RI_ORIG,
	    CLM_LEG_RES_USD,
	    CLM_LEG_PD_RI_USD,
	    CLM_LIT_PD_ORIG,
	    CLM_LEG_PD_USD,
	    CLM_LIT_PD_RI_ORIG,
	    CLM_LIT_PD_RI_USD,
	    CLM_LIT_PD_USD,
	    CLM_LIT_RES_FGU_ORIG,
	    CLM_LIT_RES_FGU_USD,
	    CLM_LIT_RES_ORIG,
	    CLM_LIT_RES_RI_ORIG,
	    CLM_SAL_PD_RI_ORIG,
	    CLM_SAL_PD_USD,
	    CLM_SAL_RES_FGU_ORIG,
	    CLM_SAL_RES_FGU_USD,
	    CLM_SAL_RES_RI_ORIG,
	    CLM_SAL_RES_RI_USD,
	    MVMT_AMT_USD,
	    CLM_LIT_RES_RI_USD,
	    CLM_LIT_RES_USD,
	    CLM_SUB_PD_USD,
	    CLM_SUB_RES_FGU_USD,
	    CLM_DEF_RES_USD,
	    CLM_ALAE_RES_FGU_USD,
	    CLM_ALAE_RES_ORIG,
	    CLM_ALAE_RES_RI_ORIG,
	    CLM_SUB_RES_ORIG,
	    CLM_INC_TOT_GRS_ORIG,
	    CLM_INC_TOT_GRS_USD,
	    CLM_ALAE_RES_RI_USD,
	    CLM_SUB_RES_RI_USD,
	    CLM_ALAE_RES_USD,
	    CLM_SUB_RES_USD,
	    CLM_DEF_PD_ORIG,
	    MVMT_AMT,
	    CLM_DEF_PD_RI_ORIG,
	    CLM_DEF_PD_RI_USD,
	    CLM_DEF_PD_USD,
	    CLM_DEF_RES_FGU_ORIG,
	    CLM_DEF_RES_FGU_USD,
	    CLM_DEF_RES_ORIG,
	    CLM_SUB_RES_FGU_ORIG,
	    CLM_DEF_RES_RI_ORIG,
	    CLM_DEF_RES_RI_USD,
	    TRN_AMT,
	    CLM_RES_USD,
	    TRAN_AMT_USD,
	    CLM_SAL_PD_RI_USD,
	    CLM_SAL_RES_ORIG,
	    CLM_ALAE_PD_ORIG,
	    CLM_ALAE_PD_RI_ORIG,
	    DEF_DED_PD,
	    IND_DED_PD,
	    DEF_DED_RES,
	    IND_DED_RES,
	    DEF_DED_RECOVERED,
	    IND_DED_RECOVERED,
	    LAE_RECOVERED,
	    IND_OTHER_RECOVERED,
	    TRANSACTION_INS_CD,
	    FINPRODGROUP,
	    RESERVEGROUP,
	    COVERAGE,
	    INVOICE_NUMBER,
	    MEDICAL_1099,
	    ATTORNEY_1099,
	    CLAIMANT_OTHER_INCOME_1099,
	    PAYMENTMETHOD,
	    CLM_DEF_RES_USD_CALC,
	    CLM_IND_RES_USD_CALC,
	    CLM_LEG_RES_USD_CALC,
	    CLM_LIT_RES_USD_CALC,
	    CLM_PD_RI_SETT,
	    CLM_PD_SETT,
	    CLM_RES_ORIG,
	    CLM_RES_USD_CALC,
	    CLM_SAL_RES_USD_CALC,
	    CLM_SUB_RES_USD_CALC,
	    MVMT_AMT_SETT,
	    CLM_ALAE_RES_USD_CALC,
	    CLM_EXP_RES_USD_CALC,
	    PART_OID,
	    SettCurrCode,
	    BANK_ACCT_DESC,
	    dSettROE,
	    dSignedLinePC,
	    lClaimMovementKey,
	    REINSDESIGNATIONCODE1,
	    REINSDESIGNATIONCODE2,
	    DEF_DED_PD_ORIG,
	    IND_DED_PD_ORIG,
	    DEF_DED_RES_ORIG,
	    IND_DED_RES_ORIG,
	    DEF_DED_RECOVERED_ORIG,
	    IND_DED_RECOVERED_ORIG,
	    LAE_RECOVERED_ORIG,
	    IND_OTHER_RECOVERED_ORIG,
	    solvency_II_regulatory_key,
	    DRG_TRANSACTIONTYPE,
	    PAYMENTDELIVERYTYPE,
	    MBU,
	    L01,
	    L02,
	    L03,
	    L04,
	    L05,
	    L06,
	    L07,
	    L08,
	    L09,
	    L10,
	    GD1,
	    RPTCURR1,
	    RPTCURR1_CD,
	    RPTCURR2,
	    RPTCURR2_CD,
	    accounting_period_date,
	    source_key,
	    is_procede,
	    SETTL_RPTCURR1,
	    SETTL_RPTCURR2,
	    audit_number,
	    GD8,
	    PAYMENT_COMMENT,
	    Routing_Number,
	    Account_Number,
	    Standard_Entry_Class_Code,
	    ActuarialLOB,
	    Medical_Transaction,
	    GL_monthly_rate,
	    clm_res_usd_GL_monthly,
	    clm_res_ri_usd_GL_monthly
	)
SELECT
	    DIRECT_MSTR_PLCY_OID,
	    CEDED_MSTR_PLCY_OID,
	    CLAIM_MVMT_TYPE_2_OID,
	    CLM_SECT_OID,
	    CLM_PAID_FROM_DAY__OID,
	    CLM_PAID_TO_DAY__OID,
	    ENTRY_DATE_DAY__OID,
	    FGU_AMOUNT_OID,
	    GGN_OUTSTANDING_TYPE_OID,
	    ORIG_ORIG_CURR_OID,
	    OUTSTANDING_PAYMENT_OID,
	    RI_ATTACHMENT_SEQUENCE_OI,
	    PAYMENT_DAY__OID,
	    PAYEE_OID,
	    OS_STATUS_OID,
	    POSTING_DAY__OID,
	    REPORTING_DAY__OID,
	    TRANSACTION_DATE_DAY__OID,
	    AUTH_STATUS_OID,
	    CLM_USR_OID,
	    AMOUNT_RETAINED_FLAG_OID,
	    CLAIM_PAYMENT_AUTH_OID,
	    TRANSACTION_REFERENCE,
	    TRANSACTION_DATE,
	    PAYMENT_AUTH_DATE,
	    PAYMENT_AUTH_TIME,
	    CLM_TXN_ASLOB,
	    STATSHEADERSEQ,
	    STATSSECTIONSEQ,
	    CLM_TXN_HDR,
	    CLM_TXN_AMT,
	    CLAIMTRANSACTIONFXRATE,
	    TRANSACTIONICPFLAG,
	    TRANSACTIONICP,
	    CLM_INC_TOT_USD,
	    CLM_IND_PD_RI_ORIG,
	    CLM_IND_RES_FGU_ORIG,
	    CLM_IND_RES_RI_USD,
	    CLM_PD_RI_ORIG,
	    CLM_PD_RI_USD,
	    CLM_PD_USD,
	    CLM_RES_FGU_ORIG,
	    CLM_RES_FGU_USD,
	    CLM_IND_PD_ORIG,
	    CLM_IND_PD_RI_USD,
	    CLM_IND_RES_FGU_USD,
	    CLM_IND_RES_ORIG,
	    CLM_IND_RES_RI_ORIG,
	    CLM_RES_RI_ORIG,
	    CLM_RES_RI_USD,
	    CLM_IND_RES_USD,
	    CLM_PD_GR_USD,
	    CLM_PD_GR_ORIG,
	    CLM_PD_ORIG,
	    CLM_SAL_RES_USD,
	    CLM_SUB_PD_ORIG,
	    CLM_SUB_PD_RI_ORIG,
	    CLM_EXP_PD_RI_USD,
	    CLM_EXP_PD_RI_ORIG,
	    CLM_EXP_PD_ORIG,
	    CLM_EXP_PD_USD,
	    CLM_INC_TOT_ORIG,
	    CLM_INC_TOT_RI_ORIG,
	    CLM_INC_TOT_RI_USD,
	    CLM_IND_PD_USD,
	    CLM_SUB_PD_RI_USD,
	    CLM_SAL_PD_ORIG,
	    CLM_LEG_RES_FGU_ORIG,
	    CLM_LEG_RES_FGU_USD,
	    CLM_LEG_RES_ORIG,
	    CLM_ALAE_PD_RI_USD,
	    CLM_ALAE_PD_USD,
	    CLM_ALAE_RES_FGU_ORIG,
	    CLM_EXP_RES_FGU_ORIG,
	    CLM_EXP_RES_FGU_USD,
	    CLM_EXP_RES_ORIG,
	    CLM_SUB_RES_RI_ORIG,
	    CLM_LEG_RES_RI_ORIG,
	    CLM_LEG_RES_RI_USD,
	    CLM_EXP_RES_RI_ORIG,
	    CLM_EXP_RES_RI_USD,
	    CLM_EXP_RES_USD,
	    CLM_LEG_PD_ORIG,
	    CLM_LEG_PD_RI_ORIG,
	    CLM_LEG_RES_USD,
	    CLM_LEG_PD_RI_USD,
	    CLM_LIT_PD_ORIG,
	    CLM_LEG_PD_USD,
	    CLM_LIT_PD_RI_ORIG,
	    CLM_LIT_PD_RI_USD,
	    CLM_LIT_PD_USD,
	    CLM_LIT_RES_FGU_ORIG,
	    CLM_LIT_RES_FGU_USD,
	    CLM_LIT_RES_ORIG,
	    CLM_LIT_RES_RI_ORIG,
	    CLM_SAL_PD_RI_ORIG,
	    CLM_SAL_PD_USD,
	    CLM_SAL_RES_FGU_ORIG,
	    CLM_SAL_RES_FGU_USD,
	    CLM_SAL_RES_RI_ORIG,
	    CLM_SAL_RES_RI_USD,
	    MVMT_AMT_USD,
	    CLM_LIT_RES_RI_USD,
	    CLM_LIT_RES_USD,
	    CLM_SUB_PD_USD,
	    CLM_SUB_RES_FGU_USD,
	    CLM_DEF_RES_USD,
	    CLM_ALAE_RES_FGU_USD,
	    CLM_ALAE_RES_ORIG,
	    CLM_ALAE_RES_RI_ORIG,
	    CLM_SUB_RES_ORIG,
	    CLM_INC_TOT_GRS_ORIG,
	    CLM_INC_TOT_GRS_USD,
	    CLM_ALAE_RES_RI_USD,
	    CLM_SUB_RES_RI_USD,
	    CLM_ALAE_RES_USD,
	    CLM_SUB_RES_USD,
	    CLM_DEF_PD_ORIG,
	    MVMT_AMT,
	    CLM_DEF_PD_RI_ORIG,
	    CLM_DEF_PD_RI_USD,
	    CLM_DEF_PD_USD,
	    CLM_DEF_RES_FGU_ORIG,
	    CLM_DEF_RES_FGU_USD,
	    CLM_DEF_RES_ORIG,
	    CLM_SUB_RES_FGU_ORIG,
	    CLM_DEF_RES_RI_ORIG,
	    CLM_DEF_RES_RI_USD,
	    TRN_AMT,
	    CLM_RES_USD,
	    TRAN_AMT_USD,
	    CLM_SAL_PD_RI_USD,
	    CLM_SAL_RES_ORIG,
	    CLM_ALAE_PD_ORIG,
	    CLM_ALAE_PD_RI_ORIG,
	    DEF_DED_PD,
	    IND_DED_PD,
	    DEF_DED_RES,
	    IND_DED_RES,
	    DEF_DED_RECOVERED,
	    IND_DED_RECOVERED,
	    LAE_RECOVERED,
	    IND_OTHER_RECOVERED,
	    TRANSACTION_INS_CD,
	    FINPRODGROUP,
	    RESERVEGROUP,
	    COVERAGE,
	    INVOICE_NUMBER,
	    MEDICAL_1099,
	    ATTORNEY_1099,
	    CLAIMANT_OTHER_INCOME_1099,
	    PAYMENTMETHOD,
	    CLM_DEF_RES_USD_CALC,
	    CLM_IND_RES_USD_CALC,
	    CLM_LEG_RES_USD_CALC,
	    CLM_LIT_RES_USD_CALC,
	    CLM_PD_RI_SETT,
	    CLM_PD_SETT,
	    CLM_RES_ORIG,
	    CLM_RES_USD_CALC,
	    CLM_SAL_RES_USD_CALC,
	    CLM_SUB_RES_USD_CALC,
	    MVMT_AMT_SETT,
	    CLM_ALAE_RES_USD_CALC,
	    CLM_EXP_RES_USD_CALC,
	    PART_OID,
	    SettCurrCode,
	    BANK_ACCT_DESC,
	    dSettROE,
	    dSignedLinePC,
	    lClaimMovementKey,
	    REINSDESIGNATIONCODE1,
	    REINSDESIGNATIONCODE2,
	    DEF_DED_PD_ORIG,
	    IND_DED_PD_ORIG,
	    DEF_DED_RES_ORIG,
	    IND_DED_RES_ORIG,
	    DEF_DED_RECOVERED_ORIG,
	    IND_DED_RECOVERED_ORIG,
	    LAE_RECOVERED_ORIG,
	    IND_OTHER_RECOVERED_ORIG,
	    solvency_II_regulatory_key,
	    DRG_TRANSACTIONTYPE,
	    PAYMENTDELIVERYTYPE,
	    MBU,
	    L01,
	    L02,
	    L03,
	    L04,
	    L05,
	    L06,
	    L07,
	    L08,
	    L09,
	    L10,
	    GD1,
	    RPTCURR1,
	    RPTCURR1_CD,
	    RPTCURR2,
	    RPTCURR2_CD,
	    accounting_period_date,
	    source_key,
	    is_procede,
	    SETTL_RPTCURR1,
	    SETTL_RPTCURR2,
	    audit_number,
	    GD8,
	    PAYMENT_COMMENT,
	    Routing_Number,
	    Account_Number,
	    Standard_Entry_Class_Code,
	    ActuarialLOB,
	    Medical_Transaction,
	    GL_monthly_rate,
	    clm_res_usd_GL_monthly,
	    clm_res_ri_usd_GL_monthly-- select *
FROM
	EDW_PREPROD.dbo.RS_DIRECT_CLAIM_GNS_EDW_CLM
WHERE
	audit_number NOT IN (SELECT audit_number from EDW_PREPROD.whsusr.RS_DIRECT_CLAIM WHERE accounting_period_date>='2019-12-01' AND source_key=2 AND audit_number IS NOT NULL AND direct_mstr_plcy_oid LIKE 'P%')
	AND accounting_period_date>='2019-12-01'
	
END

	  --Audit values        
	  DECLARE @EDW_GrossLossALAEPaid MONEY = 0
		DECLARE @GNS_GrossLossALAEPaid MONEY = 0
		DECLARE @EDW_CededLossALAEPaid MONEY = 0
		DECLARE @GNS_CededLossALAEPaid MONEY = 0
		
		DECLARE @EDW_CededLossALAEReserves MONEY = 0
		DECLARE @GNS_CededLossALAEReserves MONEY = 0
		DECLARE @EDW_GrossLossALAEReserves MONEY = 0
		DECLARE @GNS_GrossLossALAEReserves MONEY = 0
		DECLARE @PCD_CededLossPaid MONEY = 0
		DECLARE @PCD_CededLossReserve MONEY = 0



    
    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (  
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
    INSERT INTO #MeasureResults
    SELECT DISTINCT am.measure_key AS measure_key, am.measure_name AS measure_name
    , ISNULL(akv.known_variance, 0) AS known_variance
    , 0 AS edw_value, 0 AS src_value, 0 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
    ON am.measure_key = akv.measure_key
    AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
    AND akv.is_active = 1
    WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('Genius Gross Loss ALAE Paid', 'Genius Ceded Loss ALAE Paid'
    , 'Genius Gross Loss ALAE Reserves', 'Genius Ceded Loss ALAE Reserves')
    
	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

		--Begin Procede Genius ceded - 01/24/13 mas
		;
		--Procede Genius Losses
		WITH CTE as (SELECT  
			cast(round(
				CASE CurrencyCode 
					WHEN 'USD' THEN TransactionAmount
					ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  1 WHEN 'LAE' THEN 1 ELSE -1 END )
				, 2)   as MONEY) 
			
			as TransactionAmountUSD
		from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX Where PaidReserveFlag='P' and InRiskOriginCode = 'GENIUS')
		SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)  FROM CTE
		;
		--Procede Genius Reserves
		WITH CTE as (SELECT  
			cast(round(
				CASE CurrencyCode 
					WHEN 'USD' THEN TransactionAmount
					ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  1 WHEN 'LAE' THEN 1 ELSE -1 END )
				, 2)   as MONEY) as TransactionAmountUSD
		from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX Where PaidReserveFlag='R' and InRiskOriginCode = 'GENIUS')
		SELECT  @PCD_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) FROM CTE
		
		-- End Procede Genius ceded 


		-- Begin Claims section

		SELECT
			@EDW_GrossLossALAEPaid=ISNULL(SUM(clm.CLM_PD_USD), 0),
			@EDW_GrossLossALAEReserves=ISNULL(SUM(clm.CLM_RES_USD), 0)
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map
				ON clm.CLM_SECT_OID=map.BE_ID
			JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL 
				ON clm.DIRECT_MSTR_PLCY_OID=pol.BE_ID
			JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS MapAuth
				ON clm.AUTH_STATUS_OID=MapAuth.BE_ID AND mapauth.END_DATE='9999-12-31'
			JOIN EDW_PREPROD.dbo.MAP_OS_STATUS MapOS
				ON clm.OS_STATUS_OID=MapOS.BE_ID AND mapOS.END_DATE='9999-12-31'
		where clm.source_key=2 /* Genius */
		AND [CLM_TXN_HDR]  NOT LIKE   'WO-PROCEDE%' --Exclude Procede Cash Write-Off 
		AND ISNULL(clm.is_procede, 0) != 1
		AND 
			(
			(MapOS.OS_STATUS_NAME IN ('O/S Confirmed','Unapplicable'))
			OR
			(MapAuth.AUTH_STATUS_NAME IN ('Authorised','Not Applicable'))
			)

		SELECT
			@EDW_CededLossALAEPaid=ISNULL(SUM(clm.CLM_PD_RI_USD), 0),
			@EDW_CededLossALAEReserves=ISNULL(SUM(clm.CLM_RES_RI_USD), 0)
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map
			ON clm.CLM_SECT_OID=map.BE_ID
		where left(DIRECT_MSTR_PLCY_OID,1) not in ('D','L')
		AND [CLM_TXN_HDR]  NOT LIKE   'WO-PROCEDE%' --Exclude Procede Cash Write-Off
		AND ISNULL(clm.source_key, 0) = 2  -- Genius


		SELECT
			@GNS_GrossLossALAEPaid=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='1' AND ZKG0.G0CTHA='1' THEN ZKG3.G3F8TB ELSE 0 END), 0),
			@GNS_CededLossALAEPaid=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='1' AND ZKG0.G0CTHA='1' THEN ZKG3.G3F8TB ELSE 0 END), 0),
		/*CLM_RES_USD*/	
			@GNS_GrossLossALAEReserves=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI='' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 ='1' AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' THEN ZKG3.G3F8MB ELSE 0 END), 0),
			@GNS_CededLossALAEReserves=ISNULL(SUM(CASE WHEN ZKG0.G0G0RI<>'' AND ZKG3.G3G3PO='0' AND ZKG0.G0G0P2 ='1' AND ZKG3.G3G3P2='' AND ZKG3.G3GGOT='1' AND G3E3F1<>'2' THEN ZKG3.G3F8MB ELSE 0 END), 0)
		FROM
			SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries ZKT7 INNER JOIN
			SRC_GENIUS_DB.dbo.ZKT8DF00_User ZKT8 ON ZKT7.T7T8ID = ZKT8.T8T8ID RIGHT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 ON ZKT7.T7FANO = ZKG3.G3FANO AND ZKT7.T7FBCD = ZKG3.G3FBCD AND ZKT7.T7F3CD = ZKG3.G3F3CD RIGHT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 ON ZKG3.G3FANO = ZKG0.G0FANO AND ZKG3.G3FBCD = ZKG0.G0FBCD AND ZKG3.G3F3CD = ZKG0.G0F3CD LEFT OUTER JOIN
			SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKG0.G0FANO = ZKFB.FBFANO AND ZKG0.G0FBCD = ZKFB.FBFBCD
		inner join SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa on FAFANO = FBFANO
WHERE
-- TQ 05-May-2012 NordEuropa
(fafamr not like '200%' and LEN(fafamr) <> 7)

		--Add Procede Genius numbers
		SELECT @GNS_CededLossALAEPaid = @GNS_CededLossALAEPaid+ @PCD_CededLossPaid
		SELECT @GNS_CededLossALAEReserves = @GNS_CededLossALAEReserves+ @PCD_CededLossReserve

				-- End Claims Section
		
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_GrossLossALAEPaid
      , src_value = (@GNS_GrossLossALAEPaid * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = @EDW_CededLossALAEPaid
      , src_value = (@GNS_CededLossALAEPaid * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = @EDW_GrossLossALAEReserves
      , src_value = (@GNS_GrossLossALAEReserves * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Reserves'

    UPDATE #MeasureResults
    SET edw_value = @EDW_CededLossALAEReserves
      , src_value = (@GNS_CededLossALAEReserves * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Reserves'

    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) + known_variance)
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
    	--SELECT * FROM #MeasureResults
    	
	    UPDATE ar
      SET ar.is_current = 0
      --SELECT ar.is_current
      FROM dbo.audit_result ar
      JOIN #MeasureResults mr
      ON ar.measure_key = mr.measure_key
      WHERE ar.is_current = 1

      INSERT INTO dbo.audit_result (measure_key, audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, is_current)
      SELECT DISTINCT measure_key, @vdt_process_start_datetime AS audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, 1 AS is_current
      FROM #MeasureResults

      /*Gather info for etl_controller*/

      SET @vn_rows_processed = ROWCOUNT_BIG()
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id
        
    COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      