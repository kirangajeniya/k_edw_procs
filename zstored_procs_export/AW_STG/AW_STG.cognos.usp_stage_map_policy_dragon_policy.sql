-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_policy_dragon_policy


CREATE PROCEDURE cognos.usp_stage_map_policy_dragon_policy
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

        TRUNCATE TABLE cognos.map_policy;

        DECLARE @run_date AS DATETIME  = GETDATE();

        INSERT  INTO cognos.map_policy
                ( policy_level ,
                  BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  BRCH_GRP ,
                  HIGHLVL_BRKRGRP ,
                  SKELETON_RISK_FLG ,
                  AUTHORIZED_FLG ,
                  MASTERCLASS1 ,
                  RENEW_BUS ,
                  ASSMD_DIRECT ,
                  RISK_LOC_REG ,
                  RISK_LOC_CTRY ,
                  RISK_LOC_ST ,
                  GEO_CLASS ,
                  CONST ,
                  PLCY_INTRNL_STAT ,
                  PLCY_COV_TYPE ,
                  INWD_OTWD ,
                  PLCY_TYPE ,
                  NEW_RENEW ,
                  PLCY_FORM ,
                  PLCY_TERM ,
                  CANC_TERM ,
                  REASON ,
                  INST_FREQ ,
                  PLCY_STAT ,
                  PLCY_REC_TYPE ,
                  CTRY_OF_ORIG ,
                  NBR_OF_INST ,
                  LOB ,
                  PUC ,
                  UW ,
                  U_A ,
                  INSRD ,
                  ASSRD ,
                  REASSRD ,
                  RSC ,
                  ORIG_BRKR ,
                  CAPTIVE ,
                  BRKR_CONT ,
                  ORIG_BRKR_CONT_CD ,
                  MSTR_PLCY_CD ,
                  MSTR_PLCY_CD_1 ,
                  MSTR_PLCY_CD_2 ,
                  MSTR_PLCY_CD_3 ,
                  PLCY_SECT_DET ,
                  PLCY ,
                  PLCY_SECT ,
                  COV ,
                  BRKRGRP ,
                  BRANCH ,
                  ASLOB ,
                  NYFTZ ,
                  BRKR ,
                  SECT ,
                  WRDNG ,
                  LOSSADJUSTER ,
                  SUBJ ,
                  PROD ,
                  PLCY_LOB ,
                  PLCY_PROD_DEPT ,
                  PLCY_PROD_GRP ,
                  PROD_DEPT ,
                  PLCY_PROD_SECT ,
                  QUOTE_FLAG ,
                  source_key
                )
                SELECT DISTINCT
                        policy_level ,
                        BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        BRCH_GRP ,
                        HIGHLVL_BRKRGRP ,
                        SKELETON_RISK_FLG ,
                        AUTHORIZED_FLG ,
                        MASTERCLASS1 ,
                        RENEW_BUS ,
                        ASSMD_DIRECT ,
                        RISK_LOC_REG ,
                        RISK_LOC_CTRY ,
                        RISK_LOC_ST ,
                        GEO_CLASS ,
                        CONST ,
                        PLCY_INTRNL_STAT ,
                        PLCY_COV_TYPE ,
                        INWD_OTWD ,
                        PLCY_TYPE ,
                        NEW_RENEW ,
                        PLCY_FORM ,
                        PLCY_TERM ,
                        CANC_TERM ,
                        REASON ,
                        INST_FREQ ,
                        PLCY_STAT ,
                        PLCY_REC_TYPE ,
                        CTRY_OF_ORIG ,
                        NBR_OF_INST ,
                        LOB ,
                        PUC ,
                        UW ,
                        U_A ,
                        INSRD ,
                        ASSRD ,
                        REASSRD ,
                        RSC ,
                        ORIG_BRKR ,
                        CAPTIVE ,
                        BRKR_CONT ,
                        ORIG_BRKR_CONT_CD ,
                        MSTR_PLCY_CD ,
                        MSTR_PLCY_CD_1 ,
                        MSTR_PLCY_CD_2 ,
                        MSTR_PLCY_CD_3 ,
                        PLCY_SECT_DET ,
                        PLCY ,
                        PLCY_SECT ,
                        COV ,
                        BRKRGRP ,
                        BRANCH ,
                        ASLOB ,
                        NYFTZ ,
                        BRKR ,
                        SECT ,
                        WRDNG ,
                        LOSSADJUSTER ,
                        SUBJ ,
                        PROD ,
                        PLCY_LOB ,
                        PLCY_PROD_DEPT ,
                        PLCY_PROD_GRP ,
                        PROD_DEPT ,
                        PLCY_PROD_SECT ,
                        QUOTE_FLAG ,
                        source_key
                FROM    (
-- policy level select
                          SELECT    a_mp.policy_level ,
                                    a_mp.be_id AS BE_ID ,
                                    '2008-01-01 00:00:00.000' AS START_DATE ,
                                    '9999-12-31 00:00:00.000' AS END_DATE ,
                                    a_brn_g.be_id AS BRCH_GRP ,
                                    6 AS HIGHLVL_BRKRGRP ,
                                    a_skel.be_id AS SKELETON_RISK_FLG ,
                                    a_af.be_id AS AUTHORIZED_FLG ,
                                    a_mc.be_id AS MASTERCLASS1 ,
                                    a_rnb.be_id AS RENEW_BUS ,
                                    a_ad.be_id AS ASSMD_DIRECT ,
                                    LocReg.be_id AS RISK_LOC_REG ,
                                    LocCtry.Be_id AS RISK_LOC_CTRY ,
                                    LocState.be_id AS RISK_LOC_ST ,
                                    CASE LocReg.RISK_LOC_REG_CD when 'NAMER' THEN 27 WHEN '-9999' THEN '1' ELSE 22 END AS GEO_CLASS ,
                                    1 AS CONST ,
                                    a_pol_istat.be_id AS PLCY_INTRNL_STAT ,
                                    a_p_c_typ.be_id AS PLCY_COV_TYPE ,
                                    a_io.be_id AS INWD_OTWD ,
                                    a_p_typ.be_id AS PLCY_TYPE ,
                                    a_nrn.be_id AS NEW_RENEW ,
                                    a_p_frm.be_id AS PLCY_FORM ,
                                    a_p_trm.be_id AS PLCY_TERM ,
                                    a_c_trm.be_id AS CANC_TERM ,
                                    a_r.be_id AS REASON ,
                                    a_i_frq.be_id AS INST_FREQ ,
                                    a_p_stat.be_id AS PLCY_STAT ,
                                    a_rec_tp.be_id AS PLCY_REC_TYPE ,
                                    a_coo.be_id AS CTRY_OF_ORIG ,
                                    a_num_inst.be_id AS NBR_OF_INST ,
                                    a_lob.be_id AS LOB ,
                                    a_p_puc.be_id AS PUC ,
                                    a_uw.be_id AS UW ,
                                    a_ua.be_id AS U_A ,
                                    a_i.be_id AS INSRD ,
                                    a_a.be_id AS ASSRD ,
                                    a_rea.be_id AS REASSRD ,
                                    a_rsc.be_id AS RSC ,
                                    a_o_brk.be_id AS ORIG_BRKR ,
                                    a_cap.be_id AS CAPTIVE ,
                                    a_brk_con.be_id AS BRKR_CONT ,
                                    0 AS ORIG_BRKR_CONT_CD ,
                                    CAST(sp.PolicyCode AS VARCHAR(30)) COLLATE Latin1_General_CI_AI AS MSTR_PLCY_CD ,
                                    CAST(1 AS VARCHAR(30)) COLLATE Latin1_General_CI_AI AS MSTR_PLCY_CD_1 ,
                                    CAST(1 AS VARCHAR(30)) COLLATE Latin1_General_CI_AI AS MSTR_PLCY_CD_2 ,
                                    CAST(1 AS VARCHAR(30)) COLLATE Latin1_General_CI_AI AS MSTR_PLCY_CD_3 ,
                                    1000000000 AS PLCY_SECT_DET ,
                                    a_mp.be_id AS PLCY ,
                                    500000000 AS PLCY_SECT ,
                                    1500000000 AS COV ,
                                    93 AS BRKRGRP ,
                                    a_brn.be_id AS BRANCH ,
                                    1 AS ASLOB ,
                                    isnull(a_nyftz.be_id, 1) AS NYFTZ ,
                                    a_brk.be_id AS BRKR ,
                                    ISNULL(a_sec.be_id, 1) AS SECT ,
                                    0 AS WRDNG ,
                                    0 AS LOSSADJUSTER ,
                                    0 AS SUBJ ,
                                    a_prd.be_id AS PROD ,
                                    a_p_lob.be_id AS PLCY_LOB ,
                                    a_pp_dept.be_id AS PLCY_PROD_DEPT ,
                                    a_pp_grp.be_id AS PLCY_PROD_GRP ,
                                    a_p_dept.be_id AS PROD_DEPT ,
                                    a_pp_sect.be_id AS PLCY_PROD_SECT ,
                                    0 as QUOTE_FLAG,
                                    sp.source_key
                          FROM      EDW_Staging.dragon.Policy sp
                                    LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy a_mp ON a_mp.mstr_plcy_cd = sp.PolicyCode COLLATE DATABASE_DEFAULT
                                                              AND a_mp.source_key = sp.source_key
                                    LEFT JOIN EDW_PREPROD.cognos.att_reason a_r ON a_r.reason_cd = sp.ReasonCode
                                                              AND a_r.end_date > @run_date
                                                              AND a_r.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_prod_dept a_pp_dept ON a_pp_dept.prod_dept_cd = sp.DEPT_CD
                                                              AND a_pp_dept.end_date > @run_date
                                                              AND a_pp_dept.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_prod_dept a_p_dept ON a_p_dept.prod_dept_cd = sp.DEPT_CD
                                                              AND a_p_dept.end_date > @run_date
                                                              AND a_p_dept.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_prod_grp a_pp_grp ON a_pp_grp.prod_grp_cd = sp.PolicyTypeCode
                                                              AND a_pp_grp.end_date > @run_date
                                                              AND a_pp_grp.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_assmd_direct a_ad ON a_ad.assmd_direct_cd = sp.PLCY_ASSMD_DIRECT_CD
                                                              AND a_ad.end_date > @run_date
                                                              AND a_ad.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_authorized_flg a_af ON a_af.authorized_flg_cd = sp.AUTH_CD
                                                              AND a_af.end_date > @run_date
                                                              AND a_af.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_new_renew a_nrn ON a_nrn.new_renew_cd = sp.NewRenewalCode
                                                              AND a_nrn.end_date > @run_date
                                                              AND a_nrn.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_renew_bus a_rnb ON a_rnb.renew_bus_cd = sp.PLCY_RENEW_BUS_CD
                                                              AND a_rnb.end_date > @run_date
                                                              AND a_rnb.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_skeleton_risk_flg a_skel ON a_skel.skeleton_risk_flg_cd = sp.SKELETON_CD
                                                              AND a_skel.end_date > @run_date
                                                              AND a_skel.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_intrnl_stat a_pol_istat ON a_pol_istat.plcy_intrnl_stat_cd = sp.PolicyInternalStatusCode
                                                              AND a_pol_istat.end_date > @run_date
                                                              AND a_pol_istat.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_type a_p_typ ON a_p_typ.plcy_type_cd = sp.PolicyTypeCode
                                                              AND a_p_typ.end_date > @run_date
                                                              AND a_p_typ.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_inwd_otwd a_io ON a_io.inwd_otwd_cd = sp.InwardOutwardCode
                                                              AND a_io.end_date > @run_date
                                                              AND a_io.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_prod a_prd ON a_prd.prod_cd = sp.ProductCode
                                                              AND a_prd.end_date > @run_date
                                                              AND a_prd.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_stat a_p_stat ON a_p_stat.plcy_stat_cd = sp.PolicyStatusCode
                                                              AND a_p_stat.end_date > @run_date
                                                              AND a_p_stat.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_nbr_of_inst a_num_inst ON a_num_inst.nbr_of_inst_cd = sp.NoOfInstallmentsCode
                                                              AND a_num_inst.end_date > @run_date
                                                              AND a_num_inst.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_canc_term a_c_trm ON a_c_trm.canc_term_cd = sp.CancellationTermsCode
                                                              AND a_c_trm.end_date > @run_date
                                                              AND a_c_trm.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_term a_p_trm ON a_p_trm.plcy_term_cd = sp.PolicyTermCode
                                                              AND a_p_trm.end_date > @run_date
                                                              AND a_p_trm.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_form a_p_frm ON a_p_frm.plcy_form_cd = sp.PolicyFormCode
                                                              AND a_p_frm.end_date > @run_date
                                                              AND a_p_frm.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_rec_type a_rec_tp ON a_rec_tp.plcy_rec_type_cd = sp.PolicyRecordTypeCode
                                                              AND a_rec_tp.end_date > @run_date
                                                              AND a_rec_tp.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_uw a_uw ON a_uw.uw_cd = sp.Employee_UnderwriterCode
                                                              AND a_uw.end_date > @run_date
                                                              AND a_uw.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_insrd a_i ON a_i.insrd_cd = sp.Company_InsuredCode
                                                              AND a_i.end_date > @run_date
                                                              AND a_i.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_assrd a_a ON a_a.assrd_cd = sp.Company_AssuredCode
                                                              AND a_a.end_date > @run_date
                                                              AND a_a.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_brkr a_brk ON a_brk.brkr_cd = sp.Company_BrokerCode
                                                              AND a_brk.end_date > @run_date
                                                              AND a_brk.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_reassrd a_rea ON a_rea.reassrd_code = sp.Company_ReAssuredCode
                                                              AND a_rea.end_date > @run_date
                                                              AND a_rea.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_rsc a_rsc ON a_rsc.RSC_CD = sp.Company_RSCBrokerCode
                                                              AND a_rsc.end_date > @run_date
                                                              AND a_rsc.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_u_a a_ua ON a_ua.u_a_cd = sp.Employee_UACode
                                                              AND a_ua.end_date > @run_date
                                                              AND a_ua.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_inst_freq a_i_frq ON a_i_frq.inst_freq_cd = sp.InstallmentFrequencyCode
                                                              AND a_i_frq.end_date > @run_date
                                                              AND a_i_frq.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_branch a_brn ON a_brn.branch_cd = sp.BranchCode
                                                              AND a_brn.end_date > @run_date
                                                              AND a_brn.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_captive a_cap ON a_cap.captive_cd = sp.CompanyCaptiveCode
                                                              AND a_cap.end_date > @run_date
                                                              AND a_cap.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_cov_type a_p_c_typ ON a_p_c_typ.plcy_cov_type_cd = sp.PolicyCoverageTypeCode
                                                              AND a_p_c_typ.end_date > @run_date
                                                              AND a_p_c_typ.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_orig_brkr a_o_brk ON a_o_brk.orig_brkr_cd = sp.Company_OriginatingBrokerCode
                                                              AND a_o_brk.end_date > @run_date
                                                              AND a_o_brk.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_brkr_cont a_brk_con ON a_brk_con.brkr_cont_cd = sp.BrokerContact_BrokerCode
                                                              AND a_brk_con.end_date > @run_date
                                                              AND a_brk_con.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_puc a_p_puc ON a_p_puc.plcy_puc_cd = sp.PUCCode
                                                              AND a_p_puc.end_date > @run_date
                                                              AND a_p_puc.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_ctry_of_orig a_coo ON a_coo.ctry_of_orig_cd = sp.CountryOfOriginCode
                                                              AND a_coo.end_date > @run_date
                                                              AND a_coo.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_sect a_sec ON a_sec.sect_cd = sp.SectionCode
                                                              AND a_sec.end_date > @run_date
                                                              AND a_sec.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_lob a_lob ON a_lob.lob_cd = sp.LineOfBusinessCode
                                                              AND a_lob.end_date > @run_date
                                                              AND a_lob.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_lob a_p_lob ON a_p_lob.plcy_lob_cd = sp.LineOfBusinessCode
                                                              AND a_p_lob.end_date > @run_date
                                                              AND a_p_lob.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_masterclass1 a_mc ON a_mc.masterclass1_cd = sp.DEPT_CD
                                                              AND a_mc.end_date > @run_date
                                                              AND a_mc.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_brch_grp a_brn_g ON a_brn_g.brchgrp_cd = a_brn.branch_group
                                                              AND a_brn_g.end_date > @run_date
                                                              AND a_brn_g.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_nyftz a_nyftz ON a_nyftz.nyftz_code = sp.SUBNYFTZCODE
                                                              AND a_nyftz.end_date > @run_date
                                                              AND a_nyftz.start_date <= @run_date
                                    LEFT JOIN EDW_PREPROD.cognos.att_plcy_prod_sect a_pp_sect ON a_pp_sect.sect_cd = sp.SectionCode
                                                              AND a_pp_sect.end_date > @run_date
                                                              AND a_pp_sect.start_date <= @run_date
                                    LEFT JOIN  EDW_PREPROD.cognos.att_risk_loc_reg LocReg ON LocReg.risk_loc_reg_cd = sp.HQ_Region
                                                              AND LocReg.END_DATE = '9999-12-31'
                                    LEFT JOIN  EDW_PREPROD.cognos.att_risk_loc_ctry LocCtry ON LocCtry.risk_loc_ctry_cd = sp.HQ_Country
                                                              AND LocCtry.END_DATE = '9999-12-31'
                                    LEFT JOIN  EDW_PREPROD.cognos.att_risk_loc_st LocState ON LocState.risk_loc_st_cd = sp.HQ_State
                                                              AND LocState.END_DATE = '9999-12-31'
                          WHERE     sp.PolicyCode != '-9999' -- AND sp.InwardOutwardCode = '1'
                        ) AS mp;

	/*****************************
	map broker groups
	*****************************/
		UPDATE  mp
        SET     
                HIGHLVL_BRKRGRP = isnull(a_hl_bg.be_id,6) ,
                BRKRGRP = isnull(a_brk_g.be_id,93) 

        FROM    AW_STG.cognos.map_policy mp
                INNER JOIN EDW_PREPROD.cognos.att_brkr a_brk ON a_brk.be_id = mp.BRKR AND a_brk.end_date = '12/31/9999'
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = a_brk.BRKR_CD
                LEFT JOIN EDW_PREPROD.cognos.att_highlvl_brkrgrp a_hl_bg ON a_hl_bg.highlvl_brkrgrp_cd = mb.RBGCode and a_hl_bg.end_date = '12/31/9999'
                LEFT JOIN EDW_PREPROD.cognos.att_brkrgrp a_brk_g ON a_brk_g.brkrgrp_cd = mb.BGCode and a_brk_g.end_date = '12/31/9999'

	/*****************************
	Changes made by TQ on 12/10/2009
	*****************************/
		UPDATE  mp
        SET     
                RISK_LOC_ST = LocState.be_id

        FROM    AW_STG.cognos.map_policy mp
                INNER JOIN EDW_PREPROD.cognos.att_mstr_plcy a_mp ON a_mp.be_id = mp.BE_ID
                INNER JOIN EDW_PREPROD.cognos.att_plcy a_p ON a_p.mstr_plcy_cd = a_mp.mstr_plcy_cd and a_p.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_risk_loc_st LocState ON LocState.risk_loc_st_cd = 'PRIC3' AND LocState.END_DATE = '9999-12-31'
        WHERE   a_p.plcy_nbr LIKE '0304-6181%'


        UPDATE  AW_STG.cognos.map_policy
        SET     hash_value = HASHBYTES('SHA1',
                                       + ISNULL(RTRIM(BRCH_GRP), '')
                                       + ISNULL(RTRIM(HIGHLVL_BRKRGRP), '')
                                       + ISNULL(RTRIM(SKELETON_RISK_FLG), '')
                                       + ISNULL(RTRIM(AUTHORIZED_FLG), '')
                                       + ISNULL(RTRIM(MASTERCLASS1), '')
                                       + ISNULL(RTRIM(RENEW_BUS), '')
                                       + ISNULL(RTRIM(ASSMD_DIRECT), '')
                                       + ISNULL(RTRIM(RISK_LOC_REG), '')
                                       + ISNULL(RTRIM(RISK_LOC_CTRY), '')
                                       + ISNULL(RTRIM(RISK_LOC_ST), '')
                                       + ISNULL(RTRIM(GEO_CLASS), '')
                                       + ISNULL(RTRIM(CONST), '')
                                       + ISNULL(RTRIM(PLCY_INTRNL_STAT), '')
                                       + ISNULL(RTRIM(PLCY_COV_TYPE), '')
                                       + ISNULL(RTRIM(INWD_OTWD), '')
                                       + ISNULL(RTRIM(PLCY_TYPE), '')
                                       + ISNULL(RTRIM(NEW_RENEW), '')
                                       + ISNULL(RTRIM(PLCY_FORM), '')
                                       + ISNULL(RTRIM(PLCY_TERM), '')
                                       + ISNULL(RTRIM(CANC_TERM), '')
                                       + ISNULL(RTRIM(REASON), '')
                                       + ISNULL(RTRIM(INST_FREQ), '')
                                       + ISNULL(RTRIM(PLCY_STAT), '')
                                       + ISNULL(RTRIM(PLCY_REC_TYPE), '')
                                       + ISNULL(RTRIM(CTRY_OF_ORIG), '')
                                       + ISNULL(RTRIM(NBR_OF_INST), '')
                                       + ISNULL(RTRIM(LOB), '')
                                       + ISNULL(RTRIM(PUC), '')
                                       + ISNULL(RTRIM(UW), '')
                                       + ISNULL(RTRIM(U_A), '')
                                       + ISNULL(RTRIM(INSRD), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), ASSRD)), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), REASSRD)), '') 
                                       + ISNULL(RTRIM(RSC), '')
                                       + ISNULL(RTRIM(ORIG_BRKR), '')
                                       + ISNULL(RTRIM(CAPTIVE), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), BRKR_CONT)), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), ORIG_BRKR_CONT_CD)), '')
                                       + ISNULL(RTRIM(MSTR_PLCY_CD), '')
                                       + ISNULL(RTRIM(MSTR_PLCY_CD_1), '')
                                       + ISNULL(RTRIM(MSTR_PLCY_CD_2), '')
                                       + ISNULL(RTRIM(MSTR_PLCY_CD_3), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY_SECT_DET)), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY)), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), PLCY_SECT)), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), COV)), '') 
                                       + ISNULL(RTRIM(BRKRGRP), '')
                                       + ISNULL(RTRIM(BRANCH), '')
                                       + ISNULL(RTRIM(ASLOB), '')
                                       + ISNULL(RTRIM(NYFTZ), '')
                                       + ISNULL(RTRIM(CONVERT(VARCHAR(10), BRKR)), '') 
                                       + ISNULL(RTRIM(SECT), '')
                                       + ISNULL(RTRIM(WRDNG), '')
                                       + ISNULL(RTRIM(LOSSADJUSTER), '')
                                       + ISNULL(RTRIM(SUBJ), '')
                                       + ISNULL(RTRIM(PROD), '')
                                       + ISNULL(RTRIM(PLCY_LOB), '')
                                       + ISNULL(RTRIM(PLCY_PROD_DEPT), '') 
                                       + ISNULL(RTRIM(PLCY_PROD_GRP), '')
                                       + ISNULL(RTRIM(PLCY_PROD_SECT), '')
                                       + ISNULL(RTRIM(PROD_DEPT), '') 
                                       + ISNULL(RTRIM(QUOTE_FLAG), '')),
									   
									   
				hash_value_1 = HASHBYTES('SHA1',
                                      + ISNULL(RTRIM(PLCY_LOB), '')        --L01                                    
                                      + ISNULL(RTRIM(PROD_DEPT), '')        --L02
                                      + ISNULL(RTRIM(PLCY_PROD_GRP), '')    --L02
                                       + ISNULL(RTRIM(LOB), '')                --L03
                                      + ISNULL(RTRIM(BRANCH), '')            --L06
                                      + ISNULL(RTRIM(INSRD), '')            --L10
                                       + ISNULL(RTRIM(ORIG_BRKR), '')        --GD8
                                       );
		--Log discrepancy policy rows to error table
		INSERT INTO EDW_Staging.error.map_policy
		(
			policy_level,
			BE_ID,
			START_DATE,
			END_DATE,
			BRCH_GRP,
			HIGHLVL_BRKRGRP,
			SKELETON_RISK_FLG,
			AUTHORIZED_FLG,
			MASTERCLASS1,
			RENEW_BUS,
			ASSMD_DIRECT,
			RISK_LOC_REG,
			RISK_LOC_CTRY,
			RISK_LOC_ST,
			GEO_CLASS,
			CONST,
			PLCY_INTRNL_STAT,
			PLCY_COV_TYPE,
			INWD_OTWD,
			PLCY_TYPE,
			NEW_RENEW,
			PLCY_FORM,
			PLCY_TERM,
			CANC_TERM,
			REASON,
			INST_FREQ,
			PLCY_STAT,
			PLCY_REC_TYPE,
			CTRY_OF_ORIG,
			NBR_OF_INST,
			LOB,
			PUC,
			UW,
			U_A,
			INSRD,
			ASSRD,
			REASSRD,
			RSC,
			ORIG_BRKR,
			CAPTIVE,
			BRKR_CONT,
			ORIG_BRKR_CONT_CD,
			MSTR_PLCY,
			MSTR_PLCY_CD,
			MSTR_PLCY_1,
			MSTR_PLCY_CD_1,
			MSTR_PLCY_2,
			MSTR_PLCY_CD_2,
			MSTR_PLCY_3,
			MSTR_PLCY_CD_3,
			PLCY_SECT_DET,
			PLCY,
			PLCY_SECT,
			COV,
			BRKRGRP,
			BRANCH,
			ASLOB,
			NYFTZ,
			BRKR,
			SECT,
			WRDNG,
			LOSSADJUSTER,
			SUBJ,
			PROD,
			PLCY_LOB,
			PLCY_PROD_DEPT,
			PLCY_PROD_GRP,
			PROD_DEPT,
			QUOTE_FLAG,
			has_integrity_issue,
			source_key,
			hash_value,
			hash_value_1
		)
		SELECT policy_level,
			   BE_ID,
			   START_DATE,
			   END_DATE,
			   BRCH_GRP,
			   HIGHLVL_BRKRGRP,
			   SKELETON_RISK_FLG,
			   AUTHORIZED_FLG,
			   MASTERCLASS1,
			   RENEW_BUS,
			   ASSMD_DIRECT,
			   RISK_LOC_REG,
			   RISK_LOC_CTRY,
			   RISK_LOC_ST,
			   GEO_CLASS,
			   CONST,
			   PLCY_INTRNL_STAT,
			   PLCY_COV_TYPE,
			   INWD_OTWD,
			   PLCY_TYPE,
			   NEW_RENEW,
			   PLCY_FORM,
			   PLCY_TERM,
			   CANC_TERM,
			   REASON,
			   INST_FREQ,
			   PLCY_STAT,
			   PLCY_REC_TYPE,
			   CTRY_OF_ORIG,
			   NBR_OF_INST,
			   LOB,
			   PUC,
			   UW,
			   U_A,
			   INSRD,
			   ASSRD,
			   REASSRD,
			   RSC,
			   ORIG_BRKR,
			   CAPTIVE,
			   BRKR_CONT,
			   ORIG_BRKR_CONT_CD,
			   MSTR_PLCY,
			   MSTR_PLCY_CD,
			   MSTR_PLCY_1,
			   MSTR_PLCY_CD_1,
			   MSTR_PLCY_2,
			   MSTR_PLCY_CD_2,
			   MSTR_PLCY_3,
			   MSTR_PLCY_CD_3,
			   PLCY_SECT_DET,
			   PLCY,
			   PLCY_SECT,
			   COV,
			   BRKRGRP,
			   BRANCH,
			   ASLOB,
			   NYFTZ,
			   BRKR,
			   SECT,
			   WRDNG,
			   LOSSADJUSTER,
			   SUBJ,
			   PROD,
			   PLCY_LOB,
			   PLCY_PROD_DEPT,
			   PLCY_PROD_GRP,
			   PROD_DEPT,
			   QUOTE_FLAG,
			   has_integrity_issue,
			   source_key,
			   hash_value,
			   hash_value_1
		FROM AW_STG.cognos.map_policy
		WHERE has_integrity_issue = 1;

		DELETE FROM AW_STG.cognos.map_policy WHERE has_integrity_issue = 1;		
						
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

        --EXEC EDW_PREPROD.cognos.usp_load_map_policy;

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

