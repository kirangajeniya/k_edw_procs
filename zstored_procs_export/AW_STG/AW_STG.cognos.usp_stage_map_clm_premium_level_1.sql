-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_clm_premium_level_1


CREATE PROCEDURE cognos.usp_stage_map_clm_premium_level_1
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

        TRUNCATE TABLE cognos.map_clm;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
      --  INSERT  INTO [cognos].[map_clm]
      --          ( claim_level ,
      --            [BE_ID] ,
      --            CLM ,
      --            CLM_SECT ,
      --            [START_DATE] ,
      --            [END_DATE] ,
      --            [CLM_TYP] ,
      --            [CLM_STAT] ,
      --            [DT_LOSS_QUAL] ,
      --            [LVL1_CAT] ,
      --            [LVL2_CAT] ,
      --            [LVL3_CAT] ,
      --            [HNDL_BRNCH] ,
      --            [ORIGIN_BRCH] ,
      --            [SBRGTN] ,
      --            [DNL_RSN] ,
      --            [ACTN] ,
      --            [INTGRTD_OCC] ,
      --            [LOSS_AREA] ,
      --            [NRTV_GRP] ,
      --            [LOSS_ANAL2] ,
      --            [LOSS_ANAL3] ,
      --            [LOSS_ANAL4] ,
      --            [CLM_HNDLR] ,
      --            [CLAIMANT] ,
      --            [LOSS_CAUSE] ,
      --            [source_key] ,
      --            [CLM_TYP_NAME] ,
      --            [CLM_TYPE_CD] ,
      --            [CLM_STAT_NAME] ,
      --            [CLM_STATUS_CD] ,
      --            [DT_LOSS_QUAL_NAME] ,
      --            [DT_LOSS_QUAL_CD] ,
      --            [LOSS_CAUSE_NAME] ,
      --            [LOSS_CAUSE_CD] ,
      --            [ORIGIN_BRCH_NAME] ,
      --            [ORIGIN_BRCH_CD] ,
      --            [SBRGTN_NAME] ,
      --            [SBRGTN_CD] ,
      --            [DNL_RSN_NAME] ,
      --            [DNL_RSN_CD] ,
      --            [ACTN_NAME] ,
      --            [ACTN_CD] ,
      --            [INTGRTD_OCC_NAME] ,
      --            [INTGRTD_OCC_CD] ,
      --            [LOSS_AREA_NAME] ,
      --            [LOSS_AREA_CD] ,
      --            [NRTV_GRP_NAME] ,
      --            [NRTV_GRP_CD] ,
      --            [LOSS_ANAL2_NAME] ,
      --            [LOSS_ANAL2_CD] ,
      --            [LOSS_ANAL3_NAME] ,
      --            [LOSS_ANAL3_CD] ,
      --            [LOSS_ANAL4_NAME] ,
      --            [LOSS_ANAL4_CD] ,
      --            [LVL1_CAT_NAME] ,
      --            [LVL1_CAT_CD] ,
      --            [LVL1_CAT_QUAL] ,
      --            [LVL2_CAT_NAME] ,
      --            [LVL2_CAT_CD] ,
      --            [LVL2_CAT_QUAL] ,
      --            [LVL3_CAT_NAME] ,
      --            [LVL3_CAT_CD] ,
      --            [LVL3_CAT_QUAL] ,
      --            [CLM_HNDLR_NAME] ,
      --            [CLM_HNDLR_CD] ,
      --            [CLAIMANT_NAME] ,
      --            [CLMT_CODE] ,
      --            [CLMT_LGL_NAME] ,
      --            [CLMT_ADDR] ,
      --            [CLMT_ADDR_LINE1] ,
      --            [CLMT_ADDR_LINE2] ,
      --            [CLMT_ADDR_LINE3] ,
      --            [CLMT_ADDR_LINE4] ,
      --            [CLMT_ADDR_LINE5] ,
      --            [CLMT_D_AND_B] ,
      --            [CLMT_DOM_RGN_CD] ,
      --            [CLMT_DOM_REG_NM] ,
      --            [CLMT_MKT_CAP] ,
      --            [CLMT_DOM_CTRY_CD] ,
      --            [CLMT_DOM_CTRY_NM] ,
      --            [CLMT_DOM_ST_CD] ,
      --            [CLMT_DOM_ST_NM] ,
      --            [CLMT_PHONE_NBR] ,
      --            [CLMT_ANN_REV] ,
      --            [CLMT_FORTUNE_500] ,
      --            [CLMT_ADDR_NM] ,
      --            [CLMT_POST_CD] ,
      --            [CLMT_NAIC] ,
      --            [CLMT_FAX_NBR] ,
      --            [HNDL_BRNCH_NAME] ,
      --            [HNDL_BRNCH_CD] ,
      --            [CLM_NAME] ,
      --            [CLM_CD] ,
      --            [DT_LAST_UPDT] ,
      --            [NEXT_RVW_DT] ,
      --            [ADVSD_DT] ,
      --            [LOSS_BRKR_REF1] ,
      --            [LOSS_BRKR_REF2] ,
      --            [DT_LAST_MVMT] ,
      --            [CLAIM_CLOSED_DATE] ,
      --            [EVNT_DT] ,
      --            [ATTCH_DT] ,
      --            [CLM_MSTR_REF] ,
      --            [DT_LOSS_FROM] ,
      --            [DT_LOSS_TO] ,
      --            [DT_LAST_SEEN] ,
      --            [ADVISE_TYPE_QUALIFIER] ,
      --            policy_level ,
      --            MSTR_PLCY_PARENT ,
				  ----[EMP_CLM_HNDLR_CD] ,
      --            --[ASSRD_CD] ,
      --            --[USR_LAST_UPDT_CD] ,
      --            --[DIARY_DUE_DT] ,
      --            --[DIARY_FREQ] ,
      --            --[DIARY_EMPLOYEE_NM]
						--   --level 2 columns/attributes
      --            [AUTH_BY] ,
      --            [FRST_MVMT_LST_MVD] ,
      --            [SCND_MVMT_LST_MVD] ,
      --            [THRD_MVMT_LST_MVD] ,
      --            [AUTH_BY_NAME] ,
      --            [AUTHORIZED_BY_CODE] ,
      --            [CLM_SECT_NAME] ,
      --            [CLM_SECT_CD] ,
      --            [MJR_PART_TYPE_CD] ,
      --            [UA_LN_TYPE] ,
      --            [PART_GRP_NBR] ,
      --            [MJR_PART_TYPE] ,
      --            [FRST_MVMT_LST_MVD_NAME] ,
      --            [FRST_MVMT_LST_MVD_CD] ,
      --            [SCND_MVMT_LST_MVD_NAME] ,
      --            [SCND_MVMT_LST_MVD_CD] ,
      --            [THRD_MVMT_LST_MVD_NAME] ,
      --            [THRD_MVMT_LST_MVD_CD]
						
      --          )
      --          SELECT  1 AS clm_level ,
      --                  a_clm.be_id ,
      --                  a_clm.be_id AS clm ,
      --                  c_sec.be_id AS clm_sect ,
      --                  a_clm.start_date ,
      --                  a_clm.end_date ,
      --                  c_typ.be_id AS CLM_TYP ,
      --                  c_st.be_id AS CLM_STAT ,
      --                  a_losq.be_id AS DT_LOSS_QUAL ,
      --                  cat1.be_id AS LVL1_CAT ,
      --                  cat2.be_id AS LVL2_CAT ,
      --                  cat3.be_id AS LVL3_CAT ,
      --                  a_hb.be_id AS HNDL_BRNCH ,
      --                  or_b.be_id AS ORIGIN_BRCH ,
      --                  a_sbrt.be_id AS SBRGTN ,
      --                  a_dnl.be_id AS DNL_RSN ,
      --                  act.be_id AS ACTN ,
      --                  i_occ.be_id AS INTGRTD_OCC ,
						--	--a_br.BE_ID AS BRKR
      --                  lar.be_id AS LOSS_AREA ,
      --                  nrtv.be_id AS NRTV_GRP ,
      --                  lan_2.be_id AS LOSS_ANAL2 ,
      --                  lan_3.be_id AS LOSS_ANAL3 ,
      --                  lan_4.be_id AS LOSS_ANAL4 ,
      --                  ch.be_id AS CLM_HNDLR ,
      --                  cmt.be_id AS CLAIMANT ,
						--	--ar.BE_ID AS ASSRD
      --                  lc.be_id AS LOSS_CAUSE ,
      --                  5 AS source_key ,
				
						--	--descrptive columns 
      --                  c_typ.be_name AS CLM_TYP_NAME ,
      --                  c_typ.clm_type_cd AS CLM_TYPE_CD ,
      --                  c_st.be_name AS CLM_STAT_NAME ,
      --                  c_st.clm_status_cd AS CLM_STATUS_CD ,
      --                  a_losq.be_name AS DT_LOSS_QUAL_NAME ,
      --                  a_losq.dt_loss_qual_cd AS DT_LOSS_QUAL_CD ,
      --                  lc.be_name AS LOSS_CAUSE_NAME ,
      --                  lc.loss_cause_cd AS LOSS_CAUSE_CD ,
      --                  or_b.be_name AS ORIGIN_BRCH_NAME ,
      --                  or_b.origin_brch_cd AS ORIGIN_BRCH_CD ,
      --                  a_sbrt.be_name AS SBRGTN_NAME ,
      --                  a_sbrt.sbrgtn_cd AS SBRGTN_CD ,
      --                  a_dnl.be_name AS DNL_RSN_NAME ,
      --                  a_dnl.dnl_rsn_cd AS DNL_RSN_CD ,
      --                  act.be_name AS ACTN_NAME ,
      --                  act.actn_cd AS ACTN_CD ,
      --                  i_occ.be_name AS INTGRTD_OCC_NAME ,
      --                  i_occ.intgrtd_occ_cd AS INTGRTD_OCC_CD ,
      --                  lar.be_name AS LOSS_AREA_NAME ,
      --                  lar.loss_area_cd AS LOSS_AREA_CD ,
      --                  nrtv.be_name AS NRTV_GRP_NAME ,
      --                  nrtv.nrtv_grp_cd AS NRTV_GRP_CD ,
      --                  lan_2.be_name AS LOSS_ANAL2_NAME ,
      --                  lan_2.loss_anal2_cd AS LOSS_ANAL2_CD ,
      --                  lan_3.be_name AS LOSS_ANAL3_NAME ,
      --                  lan_3.loss_anal3_cd AS LOSS_ANAL3_CD ,
      --                  lan_4.be_name AS LOSS_ANAL4_NAME ,
      --                  lan_4.loss_anal4_cd AS LOSS_ANAL4_CD ,
      --                  cat1.be_name AS LVL1_CAT_NAME ,
      --                  cat1.lvl1_cat_cd AS LVL1_CAT_CD ,
      --                  '' -- cat1.LVL1_CAT_QUAL 
						--	AS LVL1_CAT_QUAL ,
      --                  cat2.be_name AS LVL2_CAT_NAME ,
      --                  cat2.lvl2_cat_cd AS LVL2_CAT_CD ,
      --                  '' -- cat2.LVL2_CAT_QUAL 
						--	AS LVL2_CAT_QUAL ,
      --                  cat3.be_name AS LVL3_CAT_NAME ,
      --                  cat3.lvl3_cat_cd AS LVL3_CAT_CD ,
      --                  '' -- cat3.LVL3_CAT_QUAL 
						--	AS LVL3_CAT_QUAL ,
      --                  ch.be_name AS CLM_HNDLR_NAME ,
      --                  ch.clm_hndlr_cd AS CLM_HNDLR_CD ,
      --                  cmt.be_name AS CLAIMANT_NAME ,
      --                  cmt.CLMT_CODE AS CLMT_CODE ,
      --                  cmt.CLMT_LGL_NAME AS CLMT_LGL_NAME ,
      --                  cmt.CLMT_ADDR AS CLMT_ADDR ,
      --                  cmt.CLMT_ADDR_LINE1 AS CLMT_ADDR_LINE1 ,
      --                  cmt.CLMT_ADDR_LINE2 AS CLMT_ADDR_LINE2 ,
      --                  cmt.CLMT_ADDR_LINE3 AS CLMT_ADDR_LINE3 ,
      --                  cmt.CLMT_ADDR_LINE4 AS CLMT_ADDR_LINE4 ,
      --                  cmt.CLMT_ADDR_LINE5 AS CLMT_ADDR_LINE5 ,
      --                  cmt.CLMT_D_AND_B AS CLMT_D_AND_B ,
      --                  cmt.CLMT_DOM_RGN_CD AS CLMT_DOM_RGN_CD ,
      --                  cmt.CLMT_DOM_REG_NM AS CLMT_DOM_REG_NM ,
      --                  cmt.CLMT_MKT_CAP AS CLMT_MKT_CAP ,
      --                  cmt.CLMT_DOM_CTRY_CD AS CLMT_DOM_CTRY_CD ,
      --                  cmt.CLMT_DOM_CTRY_NM AS CLMT_DOM_CTRY_NM ,
      --                  cmt.CLMT_DOM_ST_CD AS CLMT_DOM_ST_CD ,
      --                  cmt.CLMT_DOM_ST_NM AS CLMT_DOM_ST_NM ,
      --                  cmt.CLMT_PHONE_NBR AS CLMT_PHONE_NBR ,
      --                  cmt.CLMT_ANN_REV AS CLMT_ANN_REV ,
      --                  cmt.CLMT_FORTUNE_500 AS CLMT_FORTUNE_500 ,
      --                  cmt.CLMT_ADDR_NM AS CLMT_ADDR_NM ,
      --                  cmt.CLMT_POST_CD AS CLMT_POST_CD ,
      --                  cmt.CLMT_NAIC AS CLMT_NAIC ,
      --                  cmt.CLMT_FAX_NBR AS CLMT_FAX_NBR ,
      --                  a_hb.be_name AS HNDL_BRNCH_NAME ,
      --                  a_hb.hndl_brnch_cd AS HNDL_BRNCH_CD ,
      --                  a_clm.be_name AS CLM_NAME ,
      --                  a_clm.clm_cd AS CLM_CD ,
      --                  a_clm.DT_LAST_UPDT ,
      --                  a_clm.NEXT_RVW_DT ,
      --                  a_clm.ADVSD_DT ,
      --                  a_clm.LOSS_BRKR_REF1 ,
      --                  a_clm.LOSS_BRKR_REF2 ,
      --                  a_clm.DT_LAST_MVMT ,
      --                  a_clm.CLAIM_CLOSED_DATE ,
      --                  a_clm.EVNT_DT ,
      --                  a_clm.ATTCH_DT ,
      --                  a_clm.CLM_MSTR_REF ,
      --                  a_clm.DT_LOSS_FROM ,
      --                  a_clm.DT_LOSS_TO ,
      --                  a_clm.DT_LAST_SEEN ,
      --                  a_clm.ADVISE_TYPE_QUALIFIER ,
				
						--	--unmapped columns FROM STG_CLM_CBE_Claim_premium
      --                  ISNULL(mp.policy_level,0) AS policy_level  ,
      --                  ISNULL(mp.BE_ID, 0) AS MSTR_PLCY_PARENT ,
      --                  --c.EMP_CLM_HNDLR_CD ,
      --                  --c.ASSRD_CD ,
      --                  --c.USR_LAST_UPDT_CD ,
      --                  --c.DIARY_DUE_DT ,
      --                  --c.DIARY_FREQ ,
      --                  --c.DIARY_EMPLOYEE_NM		
						--	--level 2 columns/attributes
      --                  auth_b.be_id AS [AUTH_BY] ,
      --                  fstmvt.be_id AS [FRST_MVMT_LST_MVD] ,
      --                  scndmvt.be_id AS [SCND_MVMT_LST_MVD] ,
      --                  thrdmvt.be_id AS [THRD_MVMT_LST_MVD] ,
      --                  auth_b.be_name AS [AUTH_BY_NAME] ,
      --                  auth_b.authorized_by_code AS [AUTHORIZED_BY_CODE]

						--  ----attributes from ATT_CLM_SECT  
      --                  ,
      --                  c_sec.be_name AS [CLM_SECT_NAME] ,
      --                  c_sec.clm_sect_cd AS [CLM_SECT_CD] ,
      --                  c_sec.MJR_PART_TYPE_CD AS [MJR_PART_TYPE_CD] ,
      --                  c_sec.UA_LN_TYPE AS [UA_LN_TYPE] ,
      --                  c_sec.PART_GRP_NBR AS [PART_GRP_NBR] ,
      --                  c_sec.MJR_PART_TYPE AS [MJR_PART_TYPE] ,
      --                  fstmvt.be_name AS [FRST_MVMT_LST_MVD_NAME] ,
      --                  fstmvt.frst_mvmt_lst_mvd_cd AS [FRST_MVMT_LST_MVD_CD] ,
      --                  scndmvt.be_name AS [SCND_MVMT_LST_MVD_NAME] ,
      --                  scndmvt.scnd_mvmt_lst_mvd_cd AS [SCND_MVMT_LST_MVD_CD] ,
      --                  thrdmvt.be_name AS [THRD_MVMT_LST_MVD_NAME] ,
      --                  thrdmvt.scnd_mvmt_lst_mvd_cd AS [THRD_MVMT_LST_MVD_CD]
      --          FROM    EDW_Staging.dbo.STG_CLM_CBE_Claim_premium c
      --                  LEFT JOIN EDW_PREPROD.cognos.ATT_MSTR_PLCY mp ON mp.MSTR_PLCY_CD = c.MSTR_PLCY_CD 
      --                  LEFT JOIN EDW_PREPROD.cognos.att_CLM a_clm ON a_clm.clm_cd = c.CLM_CD 
      --                                                        AND a_clm.end_date > @run_date
      --                                                        AND a_clm.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_clm_typ c_typ ON c_typ.clm_type_cd = c.CLM_TYPE_CD 
      --                                                        AND c_typ.end_date > @run_date
      --                                                        AND c_typ.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_clm_stat c_st ON c.CLM_STAT_CD = c_st.clm_status_cd
      --                                                        AND c_st.end_date > @run_date
      --                                                        AND c_st.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual a_losq ON c.DT_LOSS_QUAL_CD = a_losq.dt_loss_qual_cd 
      --                                                        AND a_losq.end_date > @run_date
      --                                                        AND a_losq.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat cat1 ON c.LVL1_CAT_CD = cat1.lvl1_cat_cd 
      --                                                        AND cat1.end_date > @run_date
      --                                                        AND cat1.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat cat2 ON c.LVL2_CAT_CD = cat2.lvl2_cat_cd 
      --                                                        AND cat2.end_date > @run_date
      --                                                        AND cat2.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat cat3 ON c.LVL3_CAT_CD = cat3.lvl3_cat_cd 
      --                                                        AND cat3.end_date > @run_date
      --                                                        AND cat3.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch a_hb ON c.HNDL_BRANCH_CD = a_hb.hndl_brnch_cd 
      --                                                        AND a_hb.end_date > @run_date
      --                                                        AND a_hb.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_origin_brch or_b ON c.ORGN_BRANCH_CD = or_b.origin_brch_cd  
      --                                                        AND or_b.end_date > @run_date
      --                                                        AND or_b.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn a_sbrt ON c.SBRGTN_CD = a_sbrt.sbrgtn_cd  
      --                                                        AND a_sbrt.end_date > @run_date
      --                                                        AND a_sbrt.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn a_dnl ON c.DNL_REASON_CD = a_dnl.dnl_rsn_cd  
      --                                                        AND a_dnl.end_date > @run_date
      --                                                        AND a_dnl.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_actn act ON act.actn_cd = c.ACTN_CD  
      --                                                        AND act.end_date > @run_date
      --                                                        AND act.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ i_occ ON i_occ.intgrtd_occ_cd = c.INTGRTD_OCC_CD  
      --                                                        AND i_occ.start_date <= @run_date
      --                                                        AND i_occ.end_date > @run_date
						--	--LEFT JOIN EDW_PREPROD.cognos.ATT_BRKR a_br ON a_br.BRKR_CD = c.LOSS_BRKR_CD  
						--	--									   AND a_br.START_DATE <= @run_date
						--	--									   AND a_br.END_DATE > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_loss_area lar ON lar.loss_area_cd = c.LOSS_AREA_CD  
      --                                                        AND lar.start_date <= @run_date
      --                                                        AND lar.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp nrtv ON nrtv.nrtv_grp_cd = c.NRTV_GRP_CD  
      --                                                        AND nrtv.start_date <= @run_date
      --                                                        AND nrtv.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 lan_2 ON lan_2.loss_anal2_cd = c.LOSS_ANLYS2_CD  
      --                                                        AND lan_2.start_date <= @run_date
      --                                                        AND lan_2.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 lan_3 ON lan_3.loss_anal3_cd = c.LOSS_ANLYS3_CD  
      --                                                        AND lan_3.start_date <= @run_date
      --                                                        AND lan_3.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 lan_4 ON lan_4.loss_anal4_cd = c.LOSS_ANLYS4_CD  
      --                                                        AND lan_4.start_date <= @run_date
      --                                                        AND lan_4.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = c.CLM_HNDLR_CD  
      --                                                        AND ch.start_date <= @run_date
      --                                                        AND ch.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT AS cmt ON cmt.CLMT_CODE = c.CLMT_CD  
      --                                                        AND cmt.start_date <= @run_date
      --                                                        AND cmt.end_date > @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = c.LOSS_CAUSE_CD  
      --                                                        AND lc.start_date <= @run_date
      --                                                        AND lc.end_date > @run_date
						--	--Level 2 columns
      --                  LEFT JOIN EDW_PREPROD.cognos.att_clm_sect c_sec ON c_sec.be_id = 500000000
      --                                                        AND c_sec.end_date > @run_date
      --                                                        AND c_sec.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_auth_by auth_b ON auth_b.be_id = 0
      --                                                        AND auth_b.end_date > @run_date
      --                                                        AND auth_b.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fstmvt ON fstmvt.be_id = 0
      --                                                        AND fstmvt.end_date > @run_date
      --                                                        AND fstmvt.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd scndmvt ON scndmvt.be_id = 0
      --                                                        AND scndmvt.end_date > @run_date
      --                                                        AND scndmvt.start_date <= @run_date
      --                  LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd thrdmvt ON thrdmvt.be_id = 0
      --                                                        AND thrdmvt.end_date > @run_date
      --                                                        AND thrdmvt.start_date <= @run_date; 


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

        -- EXEC EDW_PREPROD.cognos.usp_load_map_clm;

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

