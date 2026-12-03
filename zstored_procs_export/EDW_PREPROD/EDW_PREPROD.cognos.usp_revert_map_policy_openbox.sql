-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_revert_map_policy_openbox


CREATE PROCEDURE [cognos].[usp_revert_map_policy_openbox] 
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        
        BEGIN TRANSACTION; 

IF NOT EXISTS (SELECT TOP(1) * FROM cognos.map_policy WHERE source_key = 1)
BEGIN
	INSERT INTO cognos.map_policy
	SELECT 
       CASE WHEN substring(p.MSTR_PLCY_CD_3, 1, 2) = 'LC' THEN 4
            WHEN substring(p.MSTR_PLCY_CD_2, 1, 3) = 'LSD' THEN 3
            WHEN substring(p.MSTR_PLCY_CD_1, 1, 2) = 'LS' THEN 2
            WHEN substring(p.MSTR_PLCY_CD, 1, 1) = 'L' THEN 1
       END AS policy_level,
       CASE WHEN substring(p.MSTR_PLCY_CD_3, 1, 2) = 'LC' THEN a_cov.be_id
            WHEN substring(p.MSTR_PLCY_CD_2, 1, 3) = 'LSD' THEN a_p_sect_det.be_id
            WHEN substring(p.MSTR_PLCY_CD_1, 1, 2) = 'LS' THEN a_p_sect.be_id
            WHEN substring(p.MSTR_PLCY_CD, 1, 1) = 'L' THEN a_plcy.be_id
       END AS be_id,
       p.start_date,
       p.end_date,
       
       a_plcy.be_id AS PLCY,
       a_p_sect.be_id AS PLCY_SECT,
       a_p_sect_det.be_id AS PLCY_SECT_DET,
       a_cov.be_id AS COV,

       a_bg.be_id AS BRCH_GRP,
       a_hlbg.be_id AS HIGHLVL_BRKRGRP,
       a_skl.be_id AS SKELETON_RISK_FLG,
       a_auth.be_id AS AUTHORIZED_FLG,
       a_mc.be_id AS MASTERCLASS1,
       a_renewb.be_id AS RENEW_BUS,
       a_ad.be_id AS ASSMD_DIRECT,
       a_rsk_reg.be_id AS RISK_LOC_REG,
       a_rsk_ctry.be_id AS RISK_LOC_CTRY,
       a_rsk_st.be_id AS RISK_LOC_ST,
       a_geo_cl.be_id AS GEO_CLASS,
       a_cnst.be_id AS CONST,
       a_int_stat.be_id AS PLCY_INTRNL_STAT,
       a_cov_tp.be_id AS PLCY_COV_TYPE,
       a_io.be_id AS INWD_OTWD,
       a_p_tp.be_id AS PLCY_TYPE,
       a_renew.be_id AS NEW_RENEW,
       a_p_fm.be_id AS PLCY_FORM,
       a_p_tm.be_id AS PLCY_TERM,
       a_c_trm.be_id AS CANC_TERM,
       a_rea.be_id AS REASON,
       a_i_frq.be_id AS INST_FREQ,
       a_p_sta.be_id AS PLCY_STAT,
       a_p_rt.be_id AS PLCY_REC_TYPE,
       a_cty_orig.be_id AS CTRY_OF_ORIG,
       a_no_ins.be_id AS NBR_OF_INST,
       a_lob.be_id AS LOB,
       a_puc.be_id AS PUC,
       a_uw.be_id AS UW,
       a_ua.be_id AS U_A,
       a_ins.be_id AS INSRD,
       a_asd.be_id AS ASSRD,
       a_reas.be_id AS REASSRD,
       a_rsc.be_id AS RSC,
       a_or_brk.be_id AS ORIG_BRKR,
       a_cap.be_id AS CAPTIVE,
       a_brk_cnt.be_id AS BRKR_CONT,
       a_ins.be_id AS ORIG_BRKR_CONT_CD,
       CASE WHEN p.MSTR_PLCY_CD = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD END AS MSTR_PLCY_CD,
       CASE WHEN p.MSTR_PLCY_CD_1 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_1 END AS MSTR_PLCY_CD_1,
       CASE WHEN p.MSTR_PLCY_CD_2 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_2 END AS MSTR_PLCY_CD_2,
       CASE WHEN p.MSTR_PLCY_CD_3 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_3 END AS MSTR_PLCY_CD_3,
       a_brk_grp.be_id AS BRKRGRP,
       a_brn.be_id AS BRANCH,
       a_aslob.be_id AS ASLOB,
       a_nyftz.be_id AS NYFTZ,
       a_brkr.be_id AS BRKR,
       a_sect.be_id AS SECT,
       0 AS WRDNG,  -- unused
       a_ladj.be_id AS LOSSADJUSTER,
       0 AS SUBJ,  -- always zero
       a_prd.be_id AS PROD,
       a_p_lob.be_id AS PLCY_LOB,
       a_p_prd_grp.be_id AS PLCY_PROD_GRP,
       a_p_prd_dpt.be_id AS PLCY_PROD_DEPT,
       a_p_prd_sec.be_id AS PLCY_PROD_SECT,
       a_p_dept.be_id AS PROD_DEPT
       , 0 AS quote_flag 
       ,
       CASE WHEN substring(p.MSTR_PLCY_CD_3, 1, 2) = 'LC' THEN a_cov.old_be_id
            WHEN substring(p.MSTR_PLCY_CD_2, 1, 3) = 'LSD' THEN a_p_sect_det.old_be_id
            WHEN substring(p.MSTR_PLCY_CD_1, 1, 2) = 'LS' THEN a_p_sect.old_be_id
            WHEN substring(p.MSTR_PLCY_CD, 1, 1) = 'L' THEN a_plcy.old_be_id
		END AS old_be_id
       , GetDate() AS insert_datetime	
       , NULL AS modify_datetime
       , 1 AS source_key
       , CAST((HASHBYTES('SHA1',
        + ISNULL(RTRIM(a_bg.be_id), '')
        + ISNULL(RTRIM(a_hlbg.be_id), '')
        + ISNULL(RTRIM(a_skl.be_id), '')
        + ISNULL(RTRIM(a_auth.be_id), '')
        + ISNULL(RTRIM(a_mc.be_id), '')
        + ISNULL(RTRIM(a_renewb.be_id), '')
        + ISNULL(RTRIM(a_ad.be_id), '')
        + ISNULL(RTRIM(a_rsk_reg.be_id), '')
        + ISNULL(RTRIM(a_rsk_ctry.be_id), '')
        + ISNULL(RTRIM(a_rsk_st.be_id), '')
        + ISNULL(RTRIM(a_geo_cl.be_id), '')
        + ISNULL(RTRIM(a_cnst.be_id), '')
        + ISNULL(RTRIM(a_int_stat.be_id), '')
        + ISNULL(RTRIM(a_cov_tp.be_id), '')
        + ISNULL(RTRIM(a_io.be_id), '')
        + ISNULL(RTRIM(a_p_tp.be_id), '')
        + ISNULL(RTRIM(a_renew.be_id), '')
        + ISNULL(RTRIM(a_p_fm.be_id), '')
        + ISNULL(RTRIM(a_p_tm.be_id), '')
        + ISNULL(RTRIM(a_c_trm.be_id), '')
        + ISNULL(RTRIM(a_rea.be_id), '')
        + ISNULL(RTRIM(a_i_frq.be_id), '')
        + ISNULL(RTRIM(a_p_sta.be_id), '')
        + ISNULL(RTRIM(a_p_rt.be_id), '')
        + ISNULL(RTRIM(a_cty_orig.be_id), '')
        + ISNULL(RTRIM(a_no_ins.be_id), '')
        + ISNULL(RTRIM(a_lob.be_id), '')
        + ISNULL(RTRIM(a_puc.be_id), '')
        + ISNULL(RTRIM(a_uw.be_id), '')
        + ISNULL(RTRIM(a_ua.be_id), '')
        + ISNULL(RTRIM(a_ins.be_id), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), a_asd.be_id)), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), a_reas.be_id)), '') 
        + ISNULL(RTRIM(a_rsc.be_id), '')
        + ISNULL(RTRIM(a_or_brk.be_id), '')
        + ISNULL(RTRIM(a_cap.be_id), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), a_brk_cnt.be_id)), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), a_ins.be_id)), '')
        + ISNULL(RTRIM(CASE WHEN p.MSTR_PLCY_CD = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD END), '')
        + ISNULL(RTRIM(CASE WHEN p.MSTR_PLCY_CD_1 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_1 END), '')
        + ISNULL(RTRIM(CASE WHEN p.MSTR_PLCY_CD_2 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_2 END), '')
        + ISNULL(RTRIM(CASE WHEN p.MSTR_PLCY_CD_3 = 'Not classified at this level' THEN 'Not classified at this level' ELSE p.MSTR_PLCY_CD_3 END), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY_SECT_DET)), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY)), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY_SECT)), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), COV)), '') 
        + ISNULL(RTRIM(a_brk_grp.be_id), '')
        + ISNULL(RTRIM(a_brn.be_id), '')
        + ISNULL(RTRIM(a_aslob.be_id), '')
        + ISNULL(RTRIM(a_nyftz.be_id), '')
        + ISNULL(RTRIM(CONVERT(VARCHAR(10), a_brkr.be_id)), '') 
        + ISNULL(RTRIM(a_sect.be_id), '')
        + ISNULL(RTRIM(0), '')
        + ISNULL(RTRIM(a_ladj.be_id), '')
        + ISNULL(RTRIM(0), '')
        + ISNULL(RTRIM(a_prd.be_id), '')
        + ISNULL(RTRIM(a_p_lob.be_id), '')
        + ISNULL(RTRIM(a_p_prd_dpt.be_id), '') 
        + ISNULL(RTRIM(a_p_prd_grp.be_id), '')
        + ISNULL(RTRIM(a_p_prd_sec.be_id), '')
        + ISNULL(RTRIM(a_p_dept.be_id), '')
        + ISNULL(RTRIM(0), ''))) AS VARCHAR(32)) AS hash_value
       , 0 AS load_into_mpd
       , 0 AS reversal_flag_1
       , CAST((HASHBYTES('SHA1',
        + ISNULL(RTRIM(a_p_lob.be_id), '')        --L01                                    
        + ISNULL(RTRIM(a_p_dept.be_id), '')        --L02
        + ISNULL(RTRIM(a_p_prd_grp.be_id), '')    --L02
        + ISNULL(RTRIM(a_lob.be_id), '')                --L03
        + ISNULL(RTRIM(a_brn.be_id), '')            --L06
        + ISNULL(RTRIM(a_ins.be_id), '')            --L10
        + ISNULL(RTRIM(a_or_brk.be_id), '')))        --GD8
         AS VARCHAR(32) ) AS reversal_hash_1
       , 0 AS reversal_flag_2
       , NULL AS reversal_hash_2
       , 0 AS reversal_flag_3
       , NULL AS reversal_hash_3
	FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT p

    LEFT JOIN cognos.att_plcy a_plcy
        ON a_plcy.plcy_cd COLLATE DATABASE_DEFAULT = p.PLCY_CD 
           AND a_plcy.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_sect a_p_sect
		ON a_p_sect.plcy_sect_cd COLLATE DATABASE_DEFAULT = CASE WHEN p.PLCY_SECT = '$NOOID' THEN 'NOOID' ELSE p.PLCY_SECT_CD END
           AND a_p_sect.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_sect_det a_p_sect_det
		ON a_p_sect_det.plcy_sect_det_cd COLLATE DATABASE_DEFAULT =  CASE WHEN p.PLCY_SECT_DET = '$NOOID' THEN 'NOOID' ELSE p.PLCY_SECT_DET END
           AND a_p_sect_det.end_date = '9999-12-31'

    LEFT JOIN cognos.att_cov a_cov
		ON a_cov.cov_cd COLLATE DATABASE_DEFAULT = CASE WHEN p.COV = '$NOOID' THEN 'NOOID' ELSE p.COV END
           AND a_cov.end_date = '9999-12-31'

    LEFT JOIN cognos.att_sect a_sect
        ON a_sect.sect_cd COLLATE DATABASE_DEFAULT = p.SECT_CD
           AND a_sect.end_date = '9999-12-31'

    LEFT JOIN cognos.att_brch_grp a_bg
        ON a_bg.old_be_id = p.BRCH_GRP
           AND a_bg.end_date = '9999-12-31'

    LEFT JOIN cognos.att_highlvl_brkrgrp a_hlbg
        ON a_hlbg.highlvl_brkrgrp_cd collate database_default = p.HIGHLVL_BRKRGRP
           AND a_hlbg.end_date = '9999-12-31'

    LEFT JOIN cognos.att_masterclass1 a_mc
        ON a_mc.old_be_id = p.MASTERCLASS1
           AND a_mc.end_date = '9999-12-31'

    LEFT JOIN cognos.att_risk_loc_reg a_rsk_reg
        ON a_rsk_reg.old_be_id = p.RISK_LOC_REG
           AND a_rsk_reg.end_date = '9999-12-31'

    LEFT JOIN cognos.att_risk_loc_ctry a_rsk_ctry
        ON a_rsk_ctry.old_be_id = p.RISK_LOC_CTRY
           AND a_rsk_ctry.end_date = '9999-12-31'

    LEFT JOIN cognos.att_risk_loc_st a_rsk_st
        ON a_rsk_st.old_be_id = p.RISK_LOC_ST
           AND a_rsk_st.end_date = '9999-12-31'

    LEFT JOIN cognos.att_geo_class a_geo_cl
        ON a_geo_cl.old_be_id = p.GEO_CLASS
           AND a_geo_cl.end_date = '9999-12-31'

    LEFT JOIN cognos.att_const a_cnst
        ON a_cnst.old_be_id = p.CONST
           AND a_cnst.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_intrnl_stat a_int_stat
        ON a_int_stat.old_be_id = p.PLCY_INTRNL_STAT
           AND a_int_stat.end_date = '9999-12-31'

    LEFT JOIN cognos.att_assrd a_asd
        ON a_asd.old_be_id = p.ASSRD
           AND a_asd.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_cov_type a_cov_tp
        ON a_cov_tp.old_be_id = p.PLCY_COV_TYPE
           AND a_cov_tp.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_type a_p_tp
        ON a_p_tp.old_be_id = p.PLCY_TYPE
           AND a_p_tp.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_form a_p_fm
        ON a_p_fm.old_be_id = p.PLCY_FORM
           AND a_p_fm.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_term a_p_tm
        ON a_p_tm.old_be_id = p.PLCY_TERM
           AND a_p_tm.end_date = '9999-12-31'

    LEFT JOIN cognos.att_prod a_prd
        ON a_prd.old_be_id = p.PROD
           AND a_prd.end_date = '9999-12-31'

    LEFT JOIN cognos.att_canc_term a_c_trm
        ON a_c_trm.old_be_id = p.CANC_TERM
           AND a_c_trm.end_date = '9999-12-31'

    LEFT JOIN cognos.att_reason a_rea
        ON a_rea.old_be_id = p.REASON
           AND a_rea.end_date = '9999-12-31'

    LEFT JOIN cognos.att_inst_freq a_i_frq
      ON a_i_frq.old_be_id = p.INST_FREQ
           AND a_i_frq.end_date = '9999-12-31'

  LEFT JOIN cognos.att_plcy_stat a_p_sta
      ON a_p_sta.old_be_id = p.PLCY_STAT
         AND a_p_sta.end_date = '9999-12-31'
  LEFT JOIN cognos.att_ctry_of_orig a_cty_orig
      ON a_cty_orig.old_be_id = p.CTRY_OF_ORIG
         AND a_cty_orig.end_date = '9999-12-31'

    LEFT JOIN cognos.att_lob a_lob
        ON a_lob.lob_cd COLLATE DATABASE_DEFAULT = p.LOB_CD
           AND a_lob.end_date = '9999-12-31'

    LEFT JOIN cognos.att_puc a_puc
        ON a_puc.old_be_id = p.PUC
           AND a_puc.end_date = '9999-12-31'

    LEFT JOIN cognos.att_uw a_uw
        ON a_uw.old_be_id = p.UW
           AND a_uw.end_date = '9999-12-31'

    LEFT JOIN cognos.att_u_a a_ua
        ON a_ua.old_be_id = p.U_A
           AND a_ua.end_date = '9999-12-31'

    LEFT JOIN cognos.att_insrd a_ins
        ON a_ins.old_be_id = p.INSRD
           AND a_ins.end_date = '9999-12-31'

    LEFT JOIN cognos.att_reassrd a_reas
        ON a_reas.reassrd_code COLLATE DATABASE_DEFAULT = p.REASSRD_CODE
           AND a_reas.end_date = '9999-12-31'

    LEFT JOIN cognos.att_orig_brkr a_or_brk
        ON a_or_brk.old_be_id = p.ORIG_BRKR
           AND a_or_brk.end_date = '9999-12-31'

    LEFT JOIN cognos.att_captive a_cap
        ON a_cap.old_be_id = p.CAPTIVE
           AND a_cap.end_date = '9999-12-31'

    LEFT JOIN cognos.att_brkr_cont a_brk_cnt
        ON a_brk_cnt.old_be_id = p.BRKR_CONT
           AND a_brk_cnt.end_date = '9999-12-31'

    LEFT JOIN cognos.att_brkrgrp a_brk_grp
        ON a_brk_grp.brkrgrp_cd COLLATE DATABASE_DEFAULT = p.BRKRGRP_CD
           AND a_brk_grp.end_date = '9999-12-31'

    LEFT JOIN cognos.att_branch a_brn
        ON a_brn.old_be_id = p.BRANCH
           AND a_brn.end_date = '9999-12-31'

    LEFT JOIN cognos.att_aslob a_aslob
        ON a_aslob.old_be_id = p.ASLOB
           AND a_aslob.end_date = '9999-12-31'

    LEFT JOIN cognos.att_brkr a_brkr
        ON a_brkr.brkr_cd COLLATE DATABASE_DEFAULT = p.BRKR_CD
           AND a_brkr.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_lob a_p_lob
        ON a_p_lob.old_be_id = p.PLCY_LOB
           AND a_p_lob.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_puc a_p_puc
        ON a_p_puc.old_be_id = p.PLCY_PUC
           AND a_p_puc.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_prod_grp a_p_prd_grp
        ON a_p_prd_grp.prod_grp_cd COLLATE DATABASE_DEFAULT = p.PLCY_PROD_GRP_CD
           AND a_p_prd_grp.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_prod_dept a_p_prd_dpt
        ON a_p_prd_dpt.prod_dept_cd COLLATE DATABASE_DEFAULT = p.PLCY_PROD_DEPT_CD
           AND a_p_prd_dpt.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_prod_sect a_p_prd_sec
        ON a_p_prd_sec.old_plcy_sect_be_id = p.PLCY_PROD_SECT
           AND a_p_prd_sec.end_date = '9999-12-31'

    LEFT JOIN cognos.att_skeleton_risk_flg a_skl
        ON p.SKELETON_RISK_FLG = a_skl.old_be_id
           AND a_skl.end_date = '9999-12-31'

    LEFT JOIN cognos.att_authorized_flg a_auth
        ON p.AUTHORIZED_FLG = a_auth.old_be_id
           AND a_auth.end_date = '9999-12-31'

    LEFT JOIN cognos.att_renew_bus a_renewb
        ON p.RENEW_BUS = a_renewb.old_be_id
           AND a_renewb.end_date = '9999-12-31'

    LEFT JOIN cognos.att_assmd_direct a_ad
        ON p.ASSMD_DIRECT = a_ad.old_be_id
           AND a_ad.end_date = '9999-12-31'

    LEFT JOIN cognos.att_inwd_otwd a_io
        ON p.INWD_OTWD = a_io.old_be_id
           AND a_io.end_date = '9999-12-31'

    LEFT JOIN cognos.att_new_renew a_renew
        ON p.NEW_RENEW = a_renew.old_be_id
           AND a_renew.end_date = '9999-12-31'

    LEFT JOIN cognos.att_plcy_rec_type a_p_rt
        ON p.PLCY_REC_TYPE = a_p_rt.old_be_id
           AND a_p_rt.end_date = '9999-12-31'

    LEFT JOIN cognos.att_nbr_of_inst a_no_ins
        ON p.NBR_OF_INST = a_no_ins.old_be_id
           AND a_no_ins.end_date = '9999-12-31'

    LEFT JOIN edw_preprod.cognos.att_rsc a_rsc
        ON p.RSC = a_rsc.old_be_id
           AND a_rsc.end_date = '9999-12-31'

    LEFT JOIN edw_preprod.cognos.att_NYFTZ a_nyftz
        ON p.NYFTZ = a_nyftz.old_be_id
           AND a_nyftz.end_date = '9999-12-31'

    LEFT JOIN edw_preprod.cognos.att_LOSSADJUSTER a_ladj
        ON p.LOSSADJUSTER = a_ladj.old_be_id
           AND a_ladj.end_date = '9999-12-31'

    LEFT JOIN edw_preprod.cognos.att_prod_dept a_p_dept
        ON p.PROD_DEPT_CD COLLATE DATABASE_DEFAULT = a_p_dept.prod_dept_cd
           AND a_p_dept.end_date = '9999-12-31'
	
	WHERE p.policy_source = 'OPENBOX'
		AND a_plcy.be_id IS NOT NULL
		AND a_cov.be_id IS NOT NULL

	ORDER BY 
		CASE
			WHEN substring(p.MSTR_PLCY_CD_3, 1, 2) = 'LC' THEN 4
			WHEN substring(p.MSTR_PLCY_CD_2, 1, 3) = 'LSD' THEN 3
			WHEN substring(p.MSTR_PLCY_CD_1, 1, 2) = 'LS' THEN 2
			WHEN substring(p.MSTR_PLCY_CD, 1, 1) = 'L' THEN 1
		END, p.be_id


	-- Change old_be_id to L code value
	UPDATE EDW_PREPROD.cognos.ATT_MSTR_PLCY 
		SET old_be_id = mstr_plcy_cd 
	WHERE source_key = 1 AND old_be_id NOT LIKE 'L%'
END 

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 
		
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

