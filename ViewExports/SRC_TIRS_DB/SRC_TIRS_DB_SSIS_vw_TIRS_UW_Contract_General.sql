
CREATE VIEW [SSIS].[vw_TIRS_UW_Contract_General]


/*****************************************************************************
	**		Name:	vw_TIRS_UW_Contract_General
	**		Desc:	Contract General View
	**		Tables:  
	**			
	**			
	**	 		
	**
	**		Date:		Author:							Description:
	**		----------	------------					---------------------------------------
	**		07/01/2009	Rohit Motiani					Initial Version
	**		09/10/2011	Rohit Motiani					Added FIN_LOB

	******************************************************************************/
AS
    SELECT  und_yr ,
            trty_no ,
            ACCMD_BUS ,
            ACCML_RSK_CD ,
            ACTL_REV ,
            ACTL_SGND_LN ,
            ASSM_CEDED_CD ,
            ASSM_LIAB_CUT ,
            ASSTD_TRTY_NBR ,
            AUTHRZD_LN_PCT ,
            AUTO_CALC_UNERND_PREM ,
            AWAC_LEAD ,
            AWAC_LND_REFR ,
            CLMS_PROCSS_CLM_DEPT ,
            CNTRCT_PRTY_CD ,
            CNTRCT_STATUS_CD ,
            CNTRCT_TYP_CD ,
            CONTRACT_NAME ,
            CNTRCT_NBR ,
            CTRY_CD ,
            CUR_UW_CD ,
            DEPT_CD ,
            DFND_ACT_EXPOS_CD ,
            DIV_CD ,
            DWNGRD_CLSE ,
            EST_SGND_LN_PCT ,
            EXPOS_CD ,
            EXPOS_TERR_CD ,
            GRP_NAME ,
            INCL_WORKERS_COMP ,
            INRNG_RI ,
            LAST_UPDT_USER_CD ,
            LIRMA_BUS ,
            LLOYDS_BOX ,
            NBC_EXPOS_CD ,
            NEW_RENW_CD ,
            ORIG_UW_CD ,
            PRO_RATA_XOL_CD ,
            PSAC_NBR ,
            RENEW_SUBMSS ,
            REV_QUAL_CNTRL ,
            RPT_OFF_CD ,
            RTNG_AGNCY_TRIG ,
            SGND_LN_SLIP_ORD_PCT ,
            SLIP_ORDR_PCT ,
            SOB_DIRECT_PRM_PCT ,
            SOB_RETRO_FAC_PCT ,
            SOB_RETRO_PCT ,
            SOB_TOTAL_PCT ,
            SOB_TRTY_PCT ,
            SUB_DEPT_CD ,
            THRSH ,
            TIME_PRD ,
            TIRS_UW_VER_NBR ,
            TRROR_EXPOS_CD ,
            TRTY_FAC_CD ,
            TWO_WAY_TRIG ,
            UNUSL_LOSS_LMTNS ,
            US_COAST ,
            UW_YR ,
            VAT_CD ,
            Y2K_EXPOS_CD ,
            CRTD ,
            LAST_UPDT ,
            CONVERT(VARCHAR(10), FIN_LOB) AS FIN_LOB
    FROM    ( SELECT    General.und_yr ,
                        General.trty_no ,
                        ROW_NUMBER() OVER ( PARTITION BY trty_no, General.und_yr ORDER BY trty_key DESC ) AS ROW_NUM ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.accum_risk_cd)),
                                        ''), '-9999') AS ACCML_RSK_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.assumed_ceded_flg)),
                                        ''), '-9999') AS ASSM_CEDED_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.priority_cd)), ''),
                                 '-9999') AS CNTRCT_PRTY_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.status_flg)), ''),
                                 '-9999') AS CNTRCT_STATUS_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.trty_or_fac_flg)),
                                        ''), '-9999') AS CNTRCT_TYP_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.trty_nm)), ''),
                                 'Uncoded') AS CONTRACT_NAME ,
                        COALESCE(CONVERT(VARCHAR, General.trty_no)
                                 + CONVERT(VARCHAR, General.und_yr), '-9999') AS CNTRCT_NBR ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.country_cd)), ''),
                                 '-9999') AS CTRY_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.und_id_current)),
                                        ''), '-9999') AS CUR_UW_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.defined_acts_cd)),
                                        ''), '-9999') AS DFND_ACT_EXPOS_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.exposure_cd)), ''),
                                 '-9999') AS EXPOS_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.exposure_cd)), ''),
                                 '-9999') AS EXPOS_TERR_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.touch_id)), ''),
                                 '-9999') AS LAST_UPDT_USER_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.nbc_exposure_cd)),
                                        ''), '-9999') AS NBC_EXPOS_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.new_renew_flg)),
                                        ''), '-9999') AS NEW_RENW_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.und_id_orig)), ''),
                                 '-9999') AS ORIG_UW_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.pro_xol_flg)), ''),
                                 '-9999') AS PRO_RATA_XOL_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.rpt_ofc_cd)), ''),
                                 '-9999') AS RPT_OFF_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.sub_dept_key)), ''),
                                 '-9999') AS SUB_DEPT_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.terror_expo_cd)),
                                        ''), '-9999') AS TRROR_EXPOS_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.trty_or_fac_flg)),
                                        ''), '-9999') AS TRTY_FAC_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.vat_cd)), ''),
                                 '-9999') AS VAT_CD ,
                        COALESCE(NULLIF(LTRIM(RTRIM(General.y2k_expo_cd)), ''),
                                 '-9999') AS Y2K_EXPOS_CD ,
                        CONVERT(VARCHAR, accommod_bus_flg) AS ACCMD_BUS ,
                        CONVERT(VARCHAR, actuarial_flg) AS ACTL_REV ,
                        CONVERT(VARCHAR, actual_sign_pct) AS ACTL_SGND_LN ,
                        CONVERT(VARCHAR, ale_cut_flg) AS ASSM_LIAB_CUT ,
                        CONVERT(VARCHAR, assoc_trty_no) AS ASSTD_TRTY_NBR ,
                        CONVERT(VARCHAR, auth_ln_pct) AS AUTHRZD_LN_PCT ,
                        CONVERT(VARCHAR, uep_calc_flg) AS AUTO_CALC_UNERND_PREM ,
                        CONVERT(VARCHAR, trc_lead_flg) AS AWAC_LEAD ,
                        CONVERT(VARCHAR, lirma_ref_no) AS AWAC_LND_REFR ,
                        CONVERT(VARCHAR, clm_rpt_flg) AS CLMS_PROCSS_CLM_DEPT ,
                        CONVERT(VARCHAR, dept_nm) AS DEPT_CD ,
                        CONVERT(VARCHAR, division_nm) AS DIV_CD ,
                        CONVERT(VARCHAR, dwngrd_clause_flg) AS DWNGRD_CLSE ,
                        CONVERT(VARCHAR, estim_sign_ln_pct) AS EST_SGND_LN_PCT ,
                        CONVERT(VARCHAR, tg.desc_txt) AS GRP_NAME ,
                        CONVERT(VARCHAR, workers_comp_flg) AS INCL_WORKERS_COMP ,
                        CONVERT(VARCHAR, inuring_reins_flg) AS INRNG_RI ,
                        CONVERT(VARCHAR, lirma_flg) AS LIRMA_BUS ,
                        CONVERT(VARCHAR, lloyds_box_flg) AS LLOYDS_BOX ,
                        CONVERT(VARCHAR, lirma_psac_no) AS PSAC_NBR ,
                        CONVERT(VARCHAR, submis_key) AS RENEW_SUBMSS ,
                        CONVERT(VARCHAR, qc_reviewed_flg) AS REV_QUAL_CNTRL ,
                        CONVERT(VARCHAR, dwngrd_rating_cd) AS RTNG_AGNCY_TRIG ,
                        CONVERT(VARCHAR, slip_order_sign_ln) AS SGND_LN_SLIP_ORD_PCT ,
                        CONVERT(VARCHAR, slip_order_pct) AS SLIP_ORDR_PCT ,
                        CONVERT(VARCHAR, total_primary_pct) AS SOB_DIRECT_PRM_PCT ,
                        CONVERT(VARCHAR, retro_fac_pct) AS SOB_RETRO_FAC_PCT ,
                        CONVERT(VARCHAR, total_retro_pct) AS SOB_RETRO_PCT ,
                        CONVERT(VARCHAR, trc_co_part_pct) AS SOB_TOTAL_PCT ,
                        CONVERT(VARCHAR, retro_trty_pct) AS SOB_TRTY_PCT ,
                        CONVERT(VARCHAR, dwngrd_thresh_cd) AS THRSH ,
                        CONVERT(VARCHAR, dwngrd_period_cd) AS TIME_PRD ,
                        CONVERT(VARCHAR, version_no) AS TIRS_UW_VER_NBR ,
                        CONVERT(VARCHAR, dwngrd_two_way_flg) AS TWO_WAY_TRIG ,
                        CONVERT(VARCHAR, unusual_loss_flg) AS UNUSL_LOSS_LMTNS ,
                        CONVERT(VARCHAR, us_coast_flg) AS US_COAST ,
                        CONVERT(VARCHAR, General.und_yr) AS UW_YR ,
                        CASE WHEN create_dt IS NULL
                             THEN CONVERT(VARCHAR, '01/01/1900')
                             ELSE ( SUBSTRING(CONVERT(VARCHAR, create_dt, 120),
                                              6, 2) + '/'
                                    + SUBSTRING(CONVERT(VARCHAR, create_dt, 120),
                                                9, 2) + '/'
                                    + LEFT(CONVERT(VARCHAR, create_dt, 120), 4) )
                        END AS CRTD ,
                        CASE WHEN General.touch_dt IS NULL
                             THEN CONVERT(VARCHAR, '01/01/1900')
                             ELSE ( SUBSTRING(CONVERT(VARCHAR, General.touch_dt, 120),
                                              6, 2) + '/'
                                    + SUBSTRING(CONVERT(VARCHAR, General.touch_dt, 120),
                                                9, 2) + '/'
                                    + LEFT(CONVERT(VARCHAR, General.touch_dt, 120), 4) )
                        END AS LAST_UPDT ,
                        COALESCE(LTRIM(RTRIM(tc.t2_code)), 'Uncoded') AS FIN_LOB
              FROM      SRC_TIRS_DB.dbo.EDW_UW_01General General
						LEFT join SRC_TIRS_DB.dbo.trty_groups tg 
						ON General.group_key=TG.group_KEY
                        LEFT JOIN ( SELECT  rpt_ofc_cd ,
                                            sub_dept_key ,
                                            t2_code,
											und_yr
                                    FROM    SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings
                                  ) tc ON tc.rpt_ofc_cd = General.rpt_ofc_cd
                                          AND tc.sub_dept_key = General.sub_dept_key
										  AND tc.und_yr = General.und_yr
            ) v
    WHERE   ROW_NUM = 1


	

