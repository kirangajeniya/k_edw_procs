-- Database: AW_STG
-- Schema: dbo
-- Procedure: usp_stage_map_clm_dragon_level_1


CREATE PROCEDURE [dbo].[usp_stage_map_clm_dragon_level_1]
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

        TRUNCATE TABLE dbo.map_clm;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO dbo.[map_clm]
                ( claim_level ,
                  [be_id] ,
                  clm ,
                  CLM_SECT ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [CLM_TYP] ,
                  [CLM_STAT] ,
                  [DT_LOSS_QUAL] ,
                  [LVL1_CAT] ,
                  [LVL2_CAT] ,
                  [LVL3_CAT] ,
                  [HNDL_BRNCH] ,
                  [ORIGIN_BRCH] ,
                  [SBRGTN] ,
                  [DNL_RSN] ,
                  [ACTN] ,
                  [INTGRTD_OCC] ,
                  [LOSS_AREA] ,
                  [NRTV_GRP] ,
                  [LOSS_ANAL2] ,
                  [LOSS_ANAL3] ,
                  [LOSS_ANAL4] ,
                  [CLM_HNDLR] ,
                  [CLAIMANT] ,
                  [LOSS_CAUSE] ,
                  [source_key] ,
                  [CLM_TYP_NAME] ,
                  [CLM_TYPE_CD] ,
                  [CLM_STAT_NAME] ,
                  [CLM_STATUS_CD] ,
                  [DT_LOSS_QUAL_NAME] ,
                  [DT_LOSS_QUAL_CD] ,
                  [LOSS_CAUSE_NAME] ,
                  [LOSS_CAUSE_CD] ,
                  [ORIGIN_BRCH_NAME] ,
                  [ORIGIN_BRCH_CD] ,
                  [SBRGTN_NAME] ,
                  [SBRGTN_CD] ,
                  [DNL_RSN_NAME] ,
                  [DNL_RSN_CD] ,
                  [ACTN_NAME] ,
                  [ACTN_CD] ,
                  [INTGRTD_OCC_NAME] ,
                  [INTGRTD_OCC_CD] ,
                  [LOSS_AREA_NAME] ,
                  [LOSS_AREA_CD] ,
                  [NRTV_GRP_NAME] ,
                  [NRTV_GRP_CD] ,
                  [LOSS_ANAL2_NAME] ,
                  [LOSS_ANAL2_CD] ,
                  [LOSS_ANAL3_NAME] ,
                  [LOSS_ANAL3_CD] ,
                  [LOSS_ANAL4_NAME] ,
                  [LOSS_ANAL4_CD] ,
                  [LVL1_CAT_NAME] ,
                  [LVL1_CAT_CD] ,
                  [LVL1_CAT_QUAL] ,
                  [LVL2_CAT_NAME] ,
                  [LVL2_CAT_CD] ,
                  [LVL2_CAT_QUAL] ,
                  [LVL3_CAT_NAME] ,
                  [LVL3_CAT_CD] ,
                  [LVL3_CAT_QUAL] ,
                  [CLM_HNDLR_NAME] ,
                  [CLM_HNDLR_CD] ,
                  [CLAIMANT_NAME] ,
                  [CLMT_CODE] ,
                  [CLMT_LGL_NAME] ,
                  [CLMT_ADDR] ,
                  [CLMT_ADDR_LINE1] ,
                  [CLMT_ADDR_LINE2] ,
                  [CLMT_ADDR_LINE3] ,
                  [CLMT_ADDR_LINE4] ,
                  [CLMT_ADDR_LINE5] ,
                  [CLMT_D_AND_B] ,
                  [CLMT_DOM_RGN_CD] ,
                  [CLMT_DOM_REG_NM] ,
                  [CLMT_MKT_CAP] ,
                  [CLMT_DOM_CTRY_CD] ,
                  [CLMT_DOM_CTRY_NM] ,
                  [CLMT_DOM_ST_CD] ,
                  [CLMT_DOM_ST_NM] ,
                  [CLMT_PHONE_NBR] ,
                  [CLMT_ANN_REV] ,
                  [CLMT_FORTUNE_500] ,
                  [CLMT_ADDR_NM] ,
                  [CLMT_POST_CD] ,
                  [CLMT_NAIC] ,
                  [CLMT_FAX_NBR] ,
				  [CLMT_SIC_CD] ,
                  [HNDL_BRNCH_NAME] ,
                  [HNDL_BRNCH_CD] ,
                  [CLM_NAME] ,
                  [CLM_CD] ,
                  [DT_LAST_UPDT] ,
                  [NEXT_RVW_DT] ,
                  [ADVSD_DT] ,
                  [LOSS_BRKR_REF1] ,
                  [LOSS_BRKR_REF2] ,
                  [DT_LAST_MVMT] ,
                  [CLAIM_CLOSED_DATE] ,
                  [EVNT_DT] ,
                  [ATTCH_DT] ,
                  [CLM_MSTR_REF] ,
                  [DT_LOSS_FROM] ,
                  [DT_LOSS_TO] ,
                  [DT_LAST_SEEN] ,
                  [ADVISE_TYPE_QUALIFIER] ,
                  [MSTR_PLCY_PARENT] ,
                  --[EMP_CLM_HNDLR_CD] ,
                  --[ASSRD_CD] ,
                  --[USR_LAST_UPDT_CD] ,
                  --[DIARY_DUE_DT] ,
                  --[DIARY_FREQ] ,
                  --[DIARY_EMPLOYEE_NM]
						   --level 2 columns/attributes
                  
                  [AUTH_BY] ,
                  [FRST_MVMT_LST_MVD] ,
                  [SCND_MVMT_LST_MVD] ,
                  [THRD_MVMT_LST_MVD] ,
                  [AUTH_BY_NAME] ,
                  [AUTHORIZED_BY_CODE] ,
                  [CLM_SECT_NAME] ,
                  [CLM_SECT_CD] ,
                  [MJR_PART_TYPE_CD] ,
                  [UA_LN_TYPE] ,
                  [PART_GRP_NBR] ,
                  [MJR_PART_TYPE] ,
                  [FRST_MVMT_LST_MVD_NAME] ,
                  [FRST_MVMT_LST_MVD_CD] ,
                  [SCND_MVMT_LST_MVD_NAME] ,
                  [SCND_MVMT_LST_MVD_CD] ,
                  [THRD_MVMT_LST_MVD_NAME] ,
                  [THRD_MVMT_LST_MVD_CD],
				
				--Claim Assured fields
				[CA],
				[CA_NAME],
				[CA_CD],
				[CA_ADDR_LINE5],
				[CA_POSTAL_CD],
				[CA_ADDR_LINE3],
				[CA_ADDR_LINE1],
				[CA_ADDR_NM],
				[CA_ADDR_LINE4],
				[CA_DOM_CTRY_NM],
				[CA_D_AND_B],
				[CA_FAX_NBR],
				[CA_PHONE_NBR],
				[CA_ANN_REV],
				[CA_MKT_CAP],
				[CA_NAIC],
				[CA_FORTUNE_500],
				[CA_ADDR],
				[CA_ADDR_LINE2],
				[CA_DOM_ST_NM],
				[CA_LGL_NM],
				[CA_DOM_RGN_NM],
				CA_SIC_CD,
				CA_DOM_RGN_CD,
				CA_DOM_CTRY_CD,
				CA_DOM_ST_CD,

				SEVERITY,
				SEVERE_REPORTABLE,
				INSURANCE_TYPE_DESC,
				INSURANCE_TYPE_CODE,
				CLAIM_CAUSE_GROUP_CODE,
				CLAIM_CAUSE_GROUP_DESC,
				LITIGATION_TYPE_DESC,
				NATURE_OF_INJURY_DESC,
				NATURE_OF_INJURY_GROUP,
				NATURE_OF_ALLEGATION,
				NATURE_OF_ALLEGATION_GROU,
				FILE_TYPE,
				INCIDENT_DESC,
				CLAIM_SOURCE,
				ACCIDENT_DATE,
				DATE_REPORTED_TO_DARWIN,
				CLAIM_MADE_DATE,
				IVOS_PRODUCT,
				FINPRODGRP,
				CLAIM_ALTERNATE_CAUSE_CODE,
				CLAIM_ALTERNATE_CAUSE_DESC,
				CLAIM_ALT_CAUSE_GROUP_CODE,
				CLAIM_ALT_CAUSE_GROUP_DESC,
				EXAMINER1,
				CLAIMANTLOSSDESCRIPTION,
				INCIDENT_LOCATION_DESC,
				LITIGATED,
				REPRESENTED,
				MASTER_CLAIM_NUMBER,
				MASTERCLAIM,
				INSURED_STATE,
				PER_CLAIM_DEDUCTIBLE,
				PER_CLAIM_LIMIT,
				AFFILIATE_CLAIM_NUMBER,
				ADDUSERID,
				ADDUSERNAME,
				CLAIMSTPAID,
				CLAIMSTPADESC,
				ADDTL_CLAIMANT_STATUS_CODE,
				ADDTL_CLAIMANT_STATUS_DESC,
				CLAIMANT_AFFILIATE_NUMBER,
				CLAIMANT_MINOR_COVERAGE,
				WAR_HAZARD_STATUS_CODE,
				WAR_HAZARD_STATUS_DESC,
				WAR_HAZARD_DATE_SUBMITTED,
				WAR_HAZARD_DATE_APPROVED,
				CLAIMANT_CLASSIFICATION,
				PROCEDE_CLAIM_GROUP_NAME,
				AOP_DESC,
				DATE_IN_INBOX,
				COVERAGE_CONFIRMATION_DESC,
				CONTRACT_AGENCY,
				CONTRACT_NUMBER,
				DUTY_TO_DEFEND_DESC,
				PTSD_FLAG,
				CLAIMSMADE_OCCURRENCE,
				MEDICAL_CLASHES_FLAG_DESC,
				MEDICAL_CLASHES_DESC,
				LOCATION_UNIT,
				SPECIALTY,
				INITIAL_DEMAND,
				CLAIMANT_REOPENED_DATE,
				DRG_COVERAGE,
				EXAMINER2,
				EXAMINER3,
				DATE_CLAIM_ASSERTED,
				INCIDENT_ADDRESS1,
				INCIDENT_ADDRESS2,
				INCIDENT_CITY,
				INCIDENT_STATE,
				INCIDENT_ZIP_CODE,
				INCIDENT_COUNTY,
				ACCIDENT_LOSS_TYPE,
				RPGCERTIFICATEMEMBER,
				RPGCERTIFICATENUMBER,
				ACCIDENT_ZIP,
				LOSS_INDICATOR,
				ACCIDENT_LOSS_TYPE_CODE,
				CLAIMANT_FIRST_NAME,
				CLAIMANT_MIDDLE_NAME,
				CLAIMANT_LAST_NAME,
				ACCIDENT_LOSS_TYPE_GROUP_CODE,
				ACCIDENT_LOSS_TYPE_GROUP_DESC,
				NSMEXAMINERPHONENUMBER,
				NSMEXAMINEREMAILADDRESS,
				SSN,
				BIRTH_DATE,
				CLAIMANT_GENDER,
				ech,
				ech_name,
				ech_cd,
				ECH_FIRST_NM,
				ECH_LAST_NM,
				ULU,
				ulu_name,
				ulu_cd,
				ULU_FIRST_NM,
				ULU_LAST_NM,
				LB,
				LB_NAME,
				LB_CD,
				LB_DOM_RGN_NM,
				LB_DOM_RGN_CD,
				LB_PHONE_NBR,
				LB_DOM_CTRY_CD,
				LB_SIC_CD,
				LB_FORTUNE_500,
				LB_NAIC,
				LB_ANN_REV,
				LB_DOM_ST_CD,
				LB_POSTAL_CD,
				LB_LGL_NM,
				LB_ADDR_NM,
				LB_ADDR_LINE2,
				LB_ADDR_LINE1,
				LB_MKT_CAP,
				LB_ADDR_LINE4,
				LB_FAX_NBR,
				LB_ADDR,
				LB_DOM_CTRY_NM,
				LB_DOM_ST_NM,
				LB_ADDR_LINE3,
				LB_ADDR_LINE5,
				LB_D_AND_B,
				BE_START_DATE,
				BE_END_DATE,
				DOC_PATH
						
                )

                SELECT  1 AS claim_level ,
                        a_clm.old_be_id AS be_id ,
                        a_clm.old_be_id AS clm ,
                        c_sec.old_be_id AS clm_sect ,
                        '01/01/2008' AS START_DATE ,
                        '12/31/9999' AS END_DATE ,
                        c_typ.old_be_id AS CLM_TYP ,
                        c_st.old_be_id AS CLM_STAT ,
                        a_losq.old_be_id AS DT_LOSS_QUAL ,
                        cat1.old_be_id AS LVL1_CAT ,
                        cat2.old_be_id AS LVL2_CAT ,
                        cat3.old_be_id AS LVL3_CAT ,
                        a_hb.old_be_id AS HNDL_BRNCH ,
                        or_b.old_be_id AS ORIGIN_BRCH ,
                        a_sbrt.old_be_id AS SBRGTN ,
                        a_dnl.old_be_id AS DNL_RSN ,
                        act.old_be_id AS ACTN ,
                        i_occ.old_be_id AS INTGRTD_OCC ,
							--a_br.old_be_id AS BRKR
                        lar.old_be_id AS LOSS_AREA ,
                        nrtv.old_be_id AS NRTV_GRP ,
                        lan_2.old_be_id AS LOSS_ANAL2 ,
                        lan_3.old_be_id AS LOSS_ANAL3 ,
                        lan_4.old_be_id AS LOSS_ANAL4 ,
                        --ch.old_be_id AS CLM_HNDLR ,
						'DR_00000' AS CLM_HNDLR ,
                        cmt.old_be_id AS CLAIMANT ,
							--ar.old_be_id AS ASSRD
                        lc.old_be_id AS LOSS_CAUSE ,
                        c.source_key ,
				
							--descrptive columns 
                        c_typ.be_name AS CLM_TYP_NAME ,
                        c_typ.clm_type_cd AS CLM_TYPE_CD ,
                        c_st.be_name AS CLM_STAT_NAME ,
                        c_st.clm_status_cd AS CLM_STATUS_CD ,
                        a_losq.be_name AS DT_LOSS_QUAL_NAME ,
                        a_losq.dt_loss_qual_cd AS DT_LOSS_QUAL_CD ,
                        lc.be_name AS LOSS_CAUSE_NAME ,
                        lc.loss_cause_cd AS LOSS_CAUSE_CD ,
                        or_b.be_name AS ORIGIN_BRCH_NAME ,
                        or_b.origin_brch_cd AS ORIGIN_BRCH_CD ,
                        a_sbrt.be_name AS SBRGTN_NAME ,
                        a_sbrt.sbrgtn_cd AS SBRGTN_CD ,
                        a_dnl.be_name AS DNL_RSN_NAME ,
                        a_dnl.dnl_rsn_cd AS DNL_RSN_CD ,
                        act.be_name AS ACTN_NAME ,
                        act.actn_cd AS ACTN_CD ,
                        i_occ.be_name AS INTGRTD_OCC_NAME ,
                        i_occ.intgrtd_occ_cd AS INTGRTD_OCC_CD ,
                        lar.be_name AS LOSS_AREA_NAME ,
                        lar.loss_area_cd AS LOSS_AREA_CD ,
                        nrtv.be_name AS NRTV_GRP_NAME ,
                        nrtv.nrtv_grp_cd AS NRTV_GRP_CD ,
                        lan_2.be_name AS LOSS_ANAL2_NAME ,
                        lan_2.loss_anal2_cd AS LOSS_ANAL2_CD ,
                        lan_3.be_name AS LOSS_ANAL3_NAME ,
                        lan_3.loss_anal3_cd AS LOSS_ANAL3_CD ,
                        lan_4.be_name AS LOSS_ANAL4_NAME ,
                        lan_4.loss_anal4_cd AS LOSS_ANAL4_CD ,
                        cat1.be_name AS LVL1_CAT_NAME ,
                        cat1.lvl1_cat_cd AS LVL1_CAT_CD ,
                        'Uncoded' -- cat1.LVL1_CAT_QUAL 
							AS LVL1_CAT_QUAL ,
                        cat2.be_name AS LVL2_CAT_NAME ,
                        cat2.lvl2_cat_cd AS LVL2_CAT_CD ,
                        'Uncoded' -- cat2.LVL2_CAT_QUAL 
							AS LVL2_CAT_QUAL ,
                        cat3.be_name AS LVL3_CAT_NAME ,
                        cat3.lvl3_cat_cd AS LVL3_CAT_CD ,
                        'Uncoded' -- cat3.LVL3_CAT_QUAL 
							AS LVL3_CAT_QUAL ,
                        ch.be_name AS CLM_HNDLR_NAME ,
                        ch.clm_hndlr_cd AS CLM_HNDLR_CD ,
                        cmt.be_name AS CLAIMANT_NAME ,
                        cmt.CLMT_CODE AS CLMT_CODE ,
                        cmt.CLMT_LGL_NAME AS CLMT_LGL_NAME ,
                        cmt.CLMT_ADDR AS CLMT_ADDR ,
                        NULLIF(cmt.CLMT_ADDR_LINE1,' ') AS CLMT_ADDR_LINE1 ,
                        NULLIF(cmt.CLMT_ADDR_LINE2, ' ') AS CLMT_ADDR_LINE2 ,
                        NULLIF(cmt.CLMT_ADDR_LINE3,' ') AS CLMT_ADDR_LINE3 ,
                        cmt.CLMT_ADDR_LINE4 AS CLMT_ADDR_LINE4 ,
                        cmt.CLMT_ADDR_LINE5 AS CLMT_ADDR_LINE5 ,
                        cmt.CLMT_D_AND_B AS CLMT_D_AND_B ,
                        cmt.CLMT_DOM_RGN_CD AS CLMT_DOM_RGN_CD ,
                        cmt.CLMT_DOM_REG_NM AS CLMT_DOM_REG_NM ,
                        cmt.CLMT_MKT_CAP AS CLMT_MKT_CAP ,
                        cmt.CLMT_DOM_CTRY_CD AS CLMT_DOM_CTRY_CD ,
                        cmt.CLMT_DOM_CTRY_NM AS CLMT_DOM_CTRY_NM ,
                        cmt.CLMT_DOM_ST_CD AS CLMT_DOM_ST_CD ,
                        cmt.CLMT_DOM_ST_NM AS CLMT_DOM_ST_NM ,
                        cmt.CLMT_PHONE_NBR AS CLMT_PHONE_NBR ,
                        cmt.CLMT_ANN_REV AS CLMT_ANN_REV ,
                        cmt.CLMT_FORTUNE_500 AS CLMT_FORTUNE_500 ,
                        cmt.CLMT_ADDR_NM AS CLMT_ADDR_NM ,
                        cmt.CLMT_POST_CD AS CLMT_POST_CD ,
                        cmt.CLMT_NAIC AS CLMT_NAIC ,
                        cmt.CLMT_FAX_NBR AS CLMT_FAX_NBR ,
						'-9999' as CLMT_SIC_CD,
                        a_hb.be_name AS HNDL_BRNCH_NAME ,
                        a_hb.hndl_brnch_cd AS HNDL_BRNCH_CD ,
                        a_clm.be_name AS CLM_NAME ,
                        a_clm.CLM_cd AS CLM_CD ,
                        c.DT_LAST_UPDT ,
                        a_clm.NEXT_RVW_DT ,
                        a_clm.ADVSD_DT ,
                        a_clm.LOSS_BRKR_REF1 ,
                        a_clm.LOSS_BRKR_REF2 ,
                        a_clm.DT_LAST_MVMT ,
                        a_clm.CLAIM_CLOSED_DATE ,
                        a_clm.EVNT_DT ,
                        a_clm.ATTCH_DT ,
                        a_clm.CLM_MSTR_REF ,
                        a_clm.DT_LOSS_FROM ,
                        a_clm.DT_LOSS_TO ,
                        a_clm.DT_LAST_SEEN ,
                        a_clm.ADVISE_TYPE_QUALIFIER ,
				
							--unmapped columns FROM STG_CLM_CBE_Claim_premium
                        ISNULL(mp.old_BE_ID, '$NOOID') AS MSTR_PLCY_PARENT ,
                        --c.EMP_CLM_HNDLR_CD ,
                        --c.ASSRD_CD ,
                        --c.USR_LAST_UPDT_CD ,
                        --c.DIARY_DUE_DT ,
                        --c.DIARY_FREQ ,
                        --c.DIARY_EMPLOYEE_NM		
							--level 2 columns/attributes
                        --auth_b.old_be_id AS [AUTH_BY] ,
						'DR_00000' AS [AUTH_BY] ,
                        fstmvt.old_be_id AS [FRST_MVMT_LST_MVD] ,
                        scndmvt.old_be_id AS [SCND_MVMT_LST_MVD] ,
                        thrdmvt.old_be_id AS [THRD_MVMT_LST_MVD] ,
                        auth_b.be_name AS [AUTH_BY_NAME] ,
                        auth_b.authorized_by_code AS [AUTHORIZED_BY_CODE]

						  ----attributes from ATT_CLM_SECT  
                        ,
                        c_sec.be_name AS [CLM_SECT_NAME] ,
                        c_sec.CLM_SECT_cd AS [CLM_SECT_CD] ,
                        c_sec.MJR_PART_TYPE_CD AS [MJR_PART_TYPE_CD] ,
                        c_sec.UA_LN_TYPE AS [UA_LN_TYPE] ,
                        c_sec.PART_GRP_NBR AS [PART_GRP_NBR] ,
                        c_sec.MJR_PART_TYPE AS [MJR_PART_TYPE] ,
                        fstmvt.be_name AS [FRST_MVMT_LST_MVD_NAME] ,
                        fstmvt.frst_mvmt_lst_mvd_cd AS [FRST_MVMT_LST_MVD_CD] ,
                        scndmvt.be_name AS [SCND_MVMT_LST_MVD_NAME] ,
                        scndmvt.scnd_mvmt_lst_mvd_cd AS [SCND_MVMT_LST_MVD_CD] ,
                        thrdmvt.be_name AS [THRD_MVMT_LST_MVD_NAME] ,
                        thrdmvt.thrd_mvmt_lst_mvd_cd AS [THRD_MVMT_LST_MVD_CD] ,
						--Claim Assured fields
						ar.OLD_BE_ID AS CA ,
						ar.BE_NAME AS CA_NAME ,
						ar.ASSRD_CD AS CA_CD ,
						ar.ASSRD_ADDR_5 AS CA_ADDR_LINE5 ,
						ar.ASSRD_POSTAL_CD AS CA_POSTAL_CD ,
						ar.ASSRD_ADDR_3 AS CA_ADDR_LINE3 ,
						ar.ASSRD_ADDR_1 AS CA_ADDR_LINE1 ,
						ar.ASSRD_ADDR_NM AS CA_ADDR_NM ,
						ar.ASSRD_ADDR_4 CA_ADDR_LINE4 ,
						ar.ASSRD_CTRY AS CA_DOM_CTRY_NM ,
						ar.ASSRD_D_AND_B AS CA_D_AND_B ,
						ar.ASSRD_FAX_NBR AS CA_FAX_NBR ,
						ar.ASSRD_PHONE_NBR AS CA_PHONE_NBR,
						ar.ASSRD_ANN_REV AS CA_ANN_REV,
						ar.ASSRD_MKT_CAP AS CA_MKT_CAP,
						ar.ASSRD_NAIC AS CA_NAIC,
						ar.ASSRD_FORTUNE_500 AS CA_FORTUNE_500,
						ar.ASSRD_ADDR AS CA_ADDR,
						ar.ASSRD_ADDR_2 AS CA_ADDR_LINE2,
						ar.ASSRD_ST AS CA_DOM_ST_NM,
						ar.ASSRD_LEGAL_NM AS CA_LGL_NM,
						ar.ASSRD_REG AS CA_DOM_RGN_NM,
						'Uncoded' as CA_SIC_CD,
						'' as CA_DOM_RGN_CD,
						'' as CA_DOM_CTRY_CD,
						'' as CA_DOM_ST_CD,
						
						c.SEVERITY,
						c.SEVERE_REPORTABLE,
						c.INSURANCE_TYPE_DESC,
						c.INSURANCE_TYPE_CODE,
						c.CLAIM_CAUSE_GROUP_CODE,
						c.CLAIM_CAUSE_GROUP_DESC,
						c.LITIGATION_TYPE_DESC,
						c.NATURE_OF_INJURY_DESC,
						c.NATURE_OF_INJURY_GROUP,
						c.NATURE_OF_ALLEGATION,
						c.NATURE_OF_ALLEGATION_GROU,
						c.FILE_TYPE,
						c.INCIDENT_DESC,
						c.CLAIM_SOURCE,
						c.ACCIDENT_DATE,
						c.DATE_REPORTED_TO_DARWIN,
						c.CLAIM_MADE_DATE,
						c.IVOS_PRODUCT,
						c.FINPRODGRP,
						c.CLAIM_ALTERNATE_CAUSE_CODE,
						c.CLAIM_ALTERNATE_CAUSE_DESC,
						c.CLAIM_ALT_CAUSE_GROUP_CODE,
						c.CLAIM_ALT_CAUSE_GROUP_DESC,
						c.EXAMINER1,
						c.CLAIMANTLOSSDESCRIPTION,
						c.INCIDENT_LOCATION_DESC,
						c.LITIGATED,
						c.REPRESENTED,
						c.MASTER_CLAIM_NUMBER,
						c.MASTERCLAIM,
						c.INSURED_STATE,
						c.PER_CLAIM_DEDUCTIBLE,
						c.PER_CLAIM_LIMIT,
						c.AFFILIATE_CLAIM_NUMBER,
						c.ADDUSERID,
						c.ADDUSERNAME,
						c.CLAIMSTPAID,
						c.CLAIMSTPADESC,
						c.ADDTL_CLAIMANT_STATUS_CODE,
						c.ADDTL_CLAIMANT_STATUS_DESC,
						c.CLAIMANT_AFFILIATE_NUMBER,
						c.CLAIMANT_MINOR_COVERAGE,
						c.WAR_HAZARD_STATUS_CODE,
						c.WAR_HAZARD_STATUS_DESC,
						c.WAR_HAZARD_DATE_SUBMITTED,
						c.WAR_HAZARD_DATE_APPROVED,
						c.CLAIMANT_CLASSIFICATION,
						c.PROCEDE_CLAIM_GROUP_NAME,
						c.AOP_DESC,
						c.DATE_IN_INBOX,
						c.COVERAGE_CONFIRMATION_DESC,
						c.CONTRACT_AGENCY,
						c.CONTRACT_NUMBER,
						c.DUTY_TO_DEFEND_DESC,
						c.PTSD_FLAG,
						c.CLAIMSMADE_OCCURRENCE,
						c.MEDICAL_CLASHES_FLAG_DESC,
						c.MEDICAL_CLASHES_DESC,
						c.LOCATION_UNIT,
						c.SPECIALTY,
						c.INITIAL_DEMAND,
						c.CLAIMANT_REOPENED_DATE,
						c.DRG_COVERAGE,
						c.EXAMINER2,
						c.EXAMINER3,
						c.DATE_CLAIM_ASSERTED,
						c.INCIDENT_ADDRESS1,
						c.INCIDENT_ADDRESS2,
						c.INCIDENT_CITY,
						c.INCIDENT_STATE,
						c.INCIDENT_ZIP_CODE,
						c.INCIDENT_COUNTY,
						c.ACCIDENT_LOSS_TYPE,
						c.RPGCERTIFICATEMEMBER,
						c.RPGCERTIFICATENUMBER,
						c.ACCIDENT_ZIP,
						c.LOSS_INDICATOR,
						c.ACCIDENT_LOSS_TYPE_CODE,
						c.CLAIMANT_FIRST_NAME,
						c.CLAIMANT_MIDDLE_NAME,
						c.CLAIMANT_LAST_NAME,
						c.ACCIDENT_LOSS_TYPE_GROUP_CODE,
						c.ACCIDENT_LOSS_TYPE_GROUP_DESC,
						c.NSMEXAMINERPHONENUMBER,
						c.NSMEXAMINEREMAILADDRESS,
						c.SSN,
						c.BIRTH_DATE,
						c.CLAIMANT_GENDER,
						c.ech as ech,
						ech.be_name as ech_name,
						ech.ech_cd,
						ech.ECH_FIRST_NM,
						ech.ECH_LAST_NM,
						--'DR_00000' as ULU,
						c.ULU as ULU,
						ulu.be_name as ulu_name,
						ulu.ulu_cd,
						ulu.ULU_FIRST_NM,
						ulu.ULU_LAST_NM,
						--lb.old_be_id as LB,
						c.lb as LB,
						lb.be_name as LB_NAME,
						lb.LB_CD,
						lb.LB_DOM_RGN_NM,
						lb.LB_DOM_RGN_CD,
						lb.LB_PHONE_NBR,
						lb.LB_DOM_CTRY_CD,
						lb.LB_SIC_CD,
						lb.LB_FORTUNE_500,
						lb.LB_NAIC,
						lb.LB_ANN_REV,
						lb.LB_DOM_ST_CD,
						lb.LB_POSTAL_CD,
						lb.LB_LGL_NM,
						lb.LB_ADDR_NM,
						lb.LB_ADDR_LINE2,
						lb.LB_ADDR_LINE1,
						lb.LB_MKT_CAP,
						lb.LB_ADDR_LINE4,
						lb.LB_FAX_NBR,
						lb.LB_ADDR,
						lb.LB_DOM_CTRY_NM,
						lb.LB_DOM_ST_NM,
						lb.LB_ADDR_LINE3,
						lb.LB_ADDR_LINE5,
						lb.LB_D_AND_B,
						'01/01/2008' AS BE_START_DATE ,
                        '12/31/9999' AS BE_END_DATE,
						'Uncoded' AS DOC_PATH
												
				--INTO aw_stg.dbo.map_clm
						FROM    EDW_Staging.dragon.claim c
                        LEFT JOIN EDW_PREPROD.cognos.ATT_MSTR_PLCY mp ON mp.MSTR_PLCY_CD = c.MSTR_PLCY_CD 
                        LEFT JOIN EDW_PREPROD.cognos.att_CLM a_clm ON a_clm.CLM_cd = c.CLM_CD  
                                                              AND a_clm.end_date > @run_date
                                                              AND a_clm.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_clm_typ c_typ ON c_typ.clm_type_cd = c.CLM_TYP_CD  
                                                              AND c_typ.end_date > @run_date
                                                              AND c_typ.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_clm_stat c_st ON c.CLM_STATUS_CD = c_st.clm_status_cd  
                                                              AND c_st.end_date > @run_date
                                                              AND c_st.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual a_losq ON c.DT_LOSS_QUAL_CD = a_losq.dt_loss_qual_cd  
                                                              AND a_losq.end_date > @run_date
                                                              AND a_losq.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat cat1 ON c.LVL1_CAT_CD = cat1.lvl1_cat_cd  
                                                              AND cat1.end_date > @run_date
                                                              AND cat1.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat cat2 ON c.LVL2_CAT_CD = cat2.lvl2_cat_cd  
                                                              AND cat2.end_date > @run_date
                                                              AND cat2.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat cat3 ON c.LVL3_CAT_CD = cat3.lvl3_cat_cd  
                                                              AND cat3.end_date > @run_date
                                                              AND cat3.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch a_hb ON c.HNDL_BRANCH_CD = a_hb.hndl_brnch_cd  
                                                              AND a_hb.end_date > @run_date
                                                              AND a_hb.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_origin_brch or_b ON c.ORGN_BRANCH_CD = or_b.origin_brch_cd  
                                                              AND or_b.end_date > @run_date
                                                              AND or_b.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn a_sbrt ON c.SBRGTN_CD = a_sbrt.sbrgtn_cd  
                                                              AND a_sbrt.end_date > @run_date
                                                              AND a_sbrt.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn a_dnl ON c.DNL_REASON_CD = a_dnl.dnl_rsn_cd  
                                                              AND a_dnl.end_date > @run_date
                                                              AND a_dnl.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_actn act ON act.actn_cd = c.ACTN_CD  
                                                              AND act.end_date > @run_date
                                                              AND act.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ i_occ ON i_occ.intgrtd_occ_cd = c.INTGRTD_OCC_CD  
                                                              AND i_occ.start_date <= @run_date
                                                              AND i_occ.end_date > @run_date
						LEFT JOIN EDW_PREPROD.cognos.ATT_LB lb ON lb.lb_CD = c.Loss_brkr_Cd 
						AND lb.START_DATE <= @run_date
						AND lb.END_DATE > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_loss_area lar ON lar.loss_area_cd = c.LOSS_AREA_CD  
                                                              AND lar.start_date <= @run_date
                                                              AND lar.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp nrtv ON nrtv.nrtv_grp_cd = c.NRTV_GRP_CD  
                                                              AND nrtv.start_date <= @run_date
                                                              AND nrtv.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 lan_2 ON lan_2.loss_anal2_cd = c.LOSS_ANLYS2_CD  
                                                              AND lan_2.start_date <= @run_date
                                                              AND lan_2.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 lan_3 ON lan_3.loss_anal3_cd = c.LOSS_ANLYS3_CD  
                                                              AND lan_3.start_date <= @run_date
                                                              AND lan_3.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 lan_4 ON lan_4.loss_anal4_cd = c.LOSS_ANLYS4_CD  
                                                              AND lan_4.start_date <= @run_date
                                                              AND lan_4.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = c.CLM_HNDLR_CD  
                                                              AND ch.start_date <= @run_date
                                                              AND ch.end_date > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT AS cmt ON cmt.CLMT_CODE = c.CLMT_CD  
                                                              AND cmt.start_date <= @run_date
                                                              AND cmt.end_date > @run_date
						LEFT JOIN EDW_PREPROD.cognos.ATT_ASSRD ar ON ar.ASSRD_CD = c.ASSRD_CD  
															  AND ar.START_DATE <= @run_date
							                                  AND ar.END_DATE > @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = c.LOSS_CAUSE_CD  
                                                              AND lc.start_date <= @run_date
                                                              AND lc.end_date > @run_date
						LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = c.ech_cd
                                                              AND ech.end_date > @run_date
                                                              AND ech.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_ulu ulu ON ulu.ulu_cd = c.ULU_CD
                                                              AND ulu.end_date > @run_date
                                                              AND ulu.start_date <= @run_date 
							--Level 2 columns
                        LEFT JOIN EDW_PREPROD.cognos.att_CLM_SECT c_sec ON c_sec.clm_sect_cd = c.CLM_CD
                                                              AND c_sec.end_date > @run_date
                                                              AND c_sec.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_auth_by auth_b ON auth_b.authorized_by_code = c.AUTHORIZED_BY_CODE
                                                              AND auth_b.end_date > @run_date
                                                              AND auth_b.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fstmvt ON fstmvt.be_id = 1
                                                              AND fstmvt.end_date > @run_date
                                                              AND fstmvt.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd scndmvt ON scndmvt.be_id = 1
                                                              AND scndmvt.end_date > @run_date
                                                              AND scndmvt.start_date <= @run_date
                        LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd thrdmvt ON thrdmvt.be_id = 1
                                                              AND thrdmvt.end_date > @run_date
                                                              AND thrdmvt.start_date <= @run_date;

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

