-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_mp_direct_ri_openbox


CREATE PROCEDURE dbo.usp_load_mp_direct_ri_openbox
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


/*****************************************************
Insert into MAP_POLICY_DIRECT
******************************************************/


        UPDATE  mpd
        SET     --SELECT 
                PLCY_TYPE_CD = mpdl.PLCY_PROD_GRP_CD ,
                PLCY_TYPE_NAME = mpdl.PLCY_PROD_GRP_NAME ,
                PLCY_TYPE = pt.BE_ID
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS mpdl
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = mpdl.BE_ID
                LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_TYPE pt ON pt.PLCY_TYPE_CD = mpdl.PLCY_PROD_GRP_CD
                                                              AND pt.END_DATE = '9999-12-31'
        WHERE   mpdl.PLCY_NBR LIKE 'P%'
                AND mpdl.PLCY_TYPE_CD = 'FNP';


        TRUNCATE TABLE [EDW_PREPROD].[dbo].[Staging_MAP_POLICY_DIRECT_OPENBOX];

        INSERT  INTO [EDW_PREPROD].[dbo].[Staging_MAP_POLICY_DIRECT_OPENBOX]
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  UL ,
                  BRCH_GRP ,
                  BRCH_GRP_NAME ,
                  BRCHGRP_CD ,
                  HIGHLVL_BRKRGRP ,
                  HIGHLVL_BRKRGRP_NAME ,
                  HIGHLVL_BRKRGRP_CD ,
                  SKELETON_RISK_FLG ,
                  SKELETON_RISK_FLG_NAME ,
                  SKELETON_RISK_FLG_CD ,
                  AUTHORIZED_FLG ,
                  AUTHORIZED_FLG_NAME ,
                  AUTHORIZED_FLG_CD ,
                  MASTERCLASS1 ,
                  MASTERCLASS1_NAME ,
                  MASTERCLASS1_CD ,
                  RENEW_BUS ,
                  RENEW_BUS_NAME ,
                  RENEW_BUS_CD ,
                  ASSMD_DIRECT ,
                  ASSMD_DIRECT_NAME ,
                  ASSMD_DIRECT_CD ,
                  RISK_LOC_REG ,
                  RISK_LOC_REG_NAME ,
                  RISK_LOC_REG_CD ,
                  RISK_LOC_CTRY ,
                  RISK_LOC_CTRY_NAME ,
                  RISK_LOC_CTRY_CD ,
                  RISK_LOC_ST ,
                  RISK_LOC_ST_NAME ,
                  RISK_LOC_ST_CD ,
                  GEO_CLASS ,
                  GEO_CLASS_NAME ,
                  GEO_CLASS_CD ,
                  CONST ,
                  CONST_NAME ,
                  CONST_CD ,
                  PLCY_INTRNL_STAT ,
                  PLCY_INTRNL_STAT_NAME ,
                  PLCY_INTRNL_STAT_CD ,
                  PLCY_COV_TYPE ,
                  PLCY_COV_TYPE_NAME ,
                  PLCY_COV_TYPE_CD ,
                  INWD_OTWD ,
                  INWD_OTWD_NAME ,
                  INWD_OTWD_CD ,
                  PLCY_TYPE ,
                  PLCY_TYPE_NAME ,
                  PLCY_TYPE_CD ,
                  NEW_RENEW ,
                  NEW_RENEW_NAME ,
                  NEW_RENEW_CD ,
                  PLCY_FORM ,
                  PLCY_FORM_NAME ,
                  PLCY_FORM_CD ,
                  PLCY_TERM ,
                  PLCY_TERM_NAME ,
                  PLCY_TERM_CD ,
                  PROD ,
                  PROD_NAME ,
                  PROD_CD ,
                  CANC_TERM ,
                  CANC_TERM_NAME ,
                  CANC_TERM_CD ,
                  REASON ,
                  REASON_NAME ,
                  REASON_CD ,
                  INST_FREQ ,
                  INST_FREQ_NAME ,
                  INST_FREQ_CD ,
                  PLCY_STAT ,
                  PLCY_STAT_NAME ,
                  PLCY_STAT_CD ,
                  PLCY_REC_TYPE ,
                  PLCY_REC_TYPE_NAME ,
                  PLCY_REC_TYPE_CD ,
                  CTRY_OF_ORIG ,
                  CTRY_OF_ORIG_NAME ,
                  CTRY_OF_ORIG_CD ,
                  NBR_OF_INST ,
                  NBR_OF_INST_NAME ,
                  NBR_OF_INST_CD ,
                  LOB ,
                  LOB_NAME ,
                  LOB_CD ,
                  PUC ,
                  PUC_NAME ,
                  PUC_CD ,
                  PROD_GRP ,
                  PROD_GRP_NAME ,
                  PROD_GRP_CD ,
                  UW ,
                  UW_NAME ,
                  UW_FIRST_NM ,
                  UW_LAST_NM ,
                  UW_CD ,
                  U_A ,
                  U_A_NAME ,
                  U_A_FIRST_NM ,
                  U_A_LAST_NM ,
                  U_A_CD ,
                  INSRD ,
                  INSRD_NAME ,
                  INSRD_REG ,
                  INSRD_CTRY ,
                  INSRD_ST ,
                  INSRD_NAIC ,
                  INSRD_LEGAL_NM ,
                  INSRD_ADDR_NM ,
                  INSRD_ADDR ,
                  INSRED_POSTAL_CD ,
                  INSRD_FORTUNE_500 ,
                  INSRD_MKT_CAP ,
                  INSRD_ANN_REV ,
                  INSRD_D_AND_B ,
                  INSRD_PHONE_NBR ,
                  INSRD_FAX_NBR ,
                  INSRD_CD ,
                  ASSRD ,
                  ASSRD_NAME ,
                  ASSRD_ADDR_1 ,
                  ASSRD_ADDR_2 ,
                  ASSRD_ADDR_3 ,
                  ASSRD_ADDR_4 ,
                  ASSRD_ADDR_5 ,
                  ASSRD_REG ,
                  ASSRD_CTRY ,
                  ASSRD_ST ,
                  ASSRD_NAIC ,
                  ASSRD_LEGAL_NM ,
                  ASSRD_ADDR_NM ,
                  ASSRD_ADDR ,
                  ASSRD_POSTAL_CD ,
                  ASSRD_FORTUNE_500 ,
                  ASSRD_MKT_CAP ,
                  ASSRD_ANN_REV ,
                  ASSRD_D_AND_B ,
                  ASSRD_PHONE_NBR ,
                  ASSRD_NFP_FLG ,
                  ASSRD_FAX_NBR ,
                  ASSRD_CD ,
                  ASSR_RPII_FLG ,
                  ASSURED_TOTAL_REVENUE ,
                  ASSURED_GENERAL_2 ,
                  ASSURED_GENERAL_1 ,
                  REASSRD ,
                  REASSRD_NAME ,
                  REASSRD_REG ,
                  REASSRD_CTRY ,
                  REASSRD_ST ,
                  REASSRD_NAIC ,
                  REASSRD_LEGAL_NM ,
                  REASSRD_ADDR_NM ,
                  REASSRD_ADDR ,
                  REASSRD_POSTAL_CD ,
                  REASSRD_FORTUNE_500 ,
                  REASSRD_MKT_CAP ,
                  REASSRD_ANN_REV ,
                  REASSRD_D_AND_B ,
                  REASSRD_PHONE_NBR ,
                  REASSRD_FAX_NBR ,
                  REASSRD_NFP_FLG ,
                  REASSRD_CODE ,
                  REASSURED_RPII_FLAG ,
                  REASSURED_GENERAL_1 ,
                  REASSURED_GENERAL_2 ,
                  REASSURED_TOTAL_REVENUE ,
                  RSC ,
                  RSC_NAME ,
                  RSC_REG ,
                  RSC_OTRY ,
                  RSC_ST ,
                  RSC_NAIC ,
                  RSC_LEGAL_NM ,
                  RSC_ADDR_NM ,
                  RSC_ADDR ,
                  RSC_POSTAL_CD ,
                  RSC__FORTUNE_500 ,
                  RSC_MKT_CAP ,
                  RSC_ANN_REV ,
                  RSC_D_AND_B ,
                  RSC_PHONE_NBR ,
                  RSC_FAX_NBR ,
                  RSC_CD ,
                  ORIG_BRKR ,
                  ORIG_BRKR_NAME ,
                  ORIG_BRKR_ADDR_1 ,
                  ORIG_BRKR_ADDR_2 ,
                  ORIG_BRKR_CITY ,
                  ORIG_BRKR_POSTAL_CD ,
                  ORIG_BRKR_CTRY ,
                  ORIG_BRKR_PHONE_NBR ,
                  ORIG_BRKR_FAX_NBR ,
                  ORIG_BRKR_CD ,
                  CAPTIVE ,
                  CAPTIVE_NAME ,
                  CAPTIVE_STREET_1 ,
                  CAPTIVE_STREET_2 ,
                  CAPTIVE_CITY ,
                  CAPTIVE_ST ,
                  CAPTIVE_POSTAL_CD ,
                  CAPTIVE_CTRY ,
                  CAPTIVE_CD ,
                  BRKR_CONT ,
                  BRKR_CONT_NAME ,
                  BRKR_CONT_COMP_CD ,
                  BRKR_CONT_COMP_NM ,
                  BRKR_CONT_CD ,
                  ORIG_BRKR_CONT_CD ,
                  MSTR_PLCY ,
                  MSTR_PLCY_NAME ,
                  MSTR_PLCY_CD ,
                  MSTR_PLCY_TYPE ,
                  MSTR_PLCY_MTYPES ,
                  MSTR_PLCY_1 ,
                  MSTR_PLCY_NAME_1 ,
                  MSTR_PLCY_CD_1 ,
                  MSTR_PLCY_TYPE_1 ,
                  MSTR_PLCY_MTYPES_1 ,
                  MSTR_PLCY_2 ,
                  MSTR_PLCY_NAME_2 ,
                  MSTR_PLCY_CD_2 ,
                  MSTR_PLCY_TYPE_2 ,
                  MSTR_PLCY_MTYPES_2 ,
                  MSTR_PLCY_3 ,
                  MSTR_PLCY_NAME_3 ,
                  MSTR_PLCY_CD_3 ,
                  MSTR_PLCY_TYPE_3 ,
                  MSTR_PLCY_MTYPES_3 ,
                  PLCY_SECT_DET ,
                  PLCY ,
                  PLCY_NAME ,
                  PLCY_ENDRSMNT_NUM ,
                  PLCY_NBR ,
                  PLCY_RENEW_OF ,
                  LAST_UPDT_DT ,
                  AWAC_PCT_SHARE ,
                  COMM_P_1 ,
                  INCEPT__1 ,
                  EXP__1 ,
                  WRTTN_DT ,
                  RECVD_DT ,
                  BOUND_DT ,
                  QUOTE_DT ,
                  PENDLIT_DT ,
                  PLCY_CD ,
                  UW__1 ,
                  PLCY_ADMITTED_FLAG ,
                  PLCY_SECT ,
                  PLCY_SECT_NAME ,
                  SECT_STAT ,
                  SECT_TYPE ,
                  PLCY_SECT_CD ,
                  COV ,
                  BRKRGRP ,
                  BRKRGRP_NAME ,
                  BRKRGRP_CD ,
                  BRANCH ,
                  BRANCH_NAME ,
                  BRANCH_CD ,
                  PROD_DEPT ,
                  PROD_DEPT_NAME ,
                  PROD_DEPT_CD ,
                  ASLOB ,
                  ASLOB_NAME ,
                  ASLOB_CODE ,
                  NYFTZ ,
                  BRKR ,
                  BRKR_NAME ,
                  BRKR_ADDR_LN_5 ,
                  BRKR_ADDR_LN_1 ,
                  BRKR_RPII_FLG ,
                  BRKR_ADDR_LN_2 ,
                  BRKR_ADDR_LN_3 ,
                  BRKR_ADDR_LN_4 ,
                  BRKR_REG ,
                  BRKR_CTRY ,
                  BRKR_LEGAL_NM ,
                  BRKR_ADDR ,
                  BRKR_POSTAL_CD ,
                  BRKR_PHONE_NBR ,
                  BRKR_FAX_NBR ,
                  BRKR_FORTUNE_500 ,
                  BRKR_MKT_CAP ,
                  BRKR_ANN_REV ,
                  BRKR_D_AND_B ,
                  BRKR_ST ,
                  BRKR_ADDR_NM ,
                  BRKR_CD ,
                  BRKR_NAIC ,
                  BROKER_GENERAL_1 ,
                  BROKER_GENERAL_2 ,
                  BROKER_TOTAL_REVENUE ,
                  SECT ,
                  SECT_NAME ,
                  SECT_CD ,
                  WRDNG ,
                  LOSSADJUSTER ,
                  SUBJ ,
                  PLCY_LOB ,
                  PLCY_LOB_NAME ,
                  PLCY_LOB_CD ,
                  PLCY_PUC ,
                  PLCY_PUC_NAME ,
                  PLCY_PUC_CD ,
                  PLCY_PROD_GRP ,
                  PLCY_PROD_GRP_NAME ,
                  PLCY_PROD_GRP_CD ,
                  PLCY_PROD_DEPT ,
                  PLCY_PROD_DEPT_NAME ,
                  PLCY_PROD_DEPT_CD ,
                  PLCY_PROD_SECT ,
                  PLCY_PROD_SECT_NAME ,
                  PLCY_PROD_SECT_CD ,
                  RISK_LOC_CTRY_PARENT ,
                  RISK_LOC_ST_PARENT ,
                  RISK_LOC_REG_PARENT ,
                  BROKER_EMAIL ,
                  ASSRD_TICKER ,
                  policy_source ,
                  source_key
                )
                SELECT  BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        UL ,
                        BRCH_GRP ,
                        BRCH_GRP_NAME ,
                        BRCHGRP_CD ,
                        HIGHLVL_BRKRGRP ,
                        HIGHLVL_BRKRGRP_NAME ,
                        HIGHLVL_BRKRGRP_CD ,
                        SKELETON_RISK_FLG ,
                        SKELETON_RISK_FLG_NAME ,
                        SKELETON_RISK_FLG_CD ,
                        AUTHORIZED_FLG ,
                        AUTHORIZED_FLG_NAME ,
                        AUTHORIZED_FLG_CD ,
                        MASTERCLASS1 ,
                        MASTERCLASS1_NAME ,
                        MASTERCLASS1_CD ,
                        RENEW_BUS ,
                        RENEW_BUS_NAME ,
                        RENEW_BUS_CD ,
                        ASSMD_DIRECT ,
                        ASSMD_DIRECT_NAME ,
                        ASSMD_DIRECT_CD ,
                        RISK_LOC_REG ,
                        RISK_LOC_REG_NAME ,
                        RISK_LOC_REG_CD ,
                        RISK_LOC_CTRY ,
                        RISK_LOC_CTRY_NAME ,
                        RISK_LOC_CTRY_CD ,
                        RISK_LOC_ST ,
                        RISK_LOC_ST_NAME ,
                        RISK_LOC_ST_CD ,
                        GEO_CLASS ,
                        GEO_CLASS_NAME ,
                        GEO_CLASS_CD ,
                        CONST ,
                        CONST_NAME ,
                        CONST_CD ,
                        PLCY_INTRNL_STAT ,
                        PLCY_INTRNL_STAT_NAME ,
                        PLCY_INTRNL_STAT_CD ,
                        PLCY_COV_TYPE ,
                        PLCY_COV_TYPE_NAME ,
                        PLCY_COV_TYPE_CD ,
                        INWD_OTWD ,
                        INWD_OTWD_NAME ,
                        INWD_OTWD_CD ,
                        PLCY_TYPE ,
                        PLCY_TYPE_NAME ,
                        PLCY_TYPE_CD ,
                        NEW_RENEW ,
                        NEW_RENEW_NAME ,
                        NEW_RENEW_CD ,
                        PLCY_FORM ,
                        PLCY_FORM_NAME ,
                        PLCY_FORM_CD ,
                        PLCY_TERM ,
                        PLCY_TERM_NAME ,
                        PLCY_TERM_CD ,
                        PROD ,
                        PROD_NAME ,
                        PROD_CD ,
                        CANC_TERM ,
                        CANC_TERM_NAME ,
                        CANC_TERM_CD ,
                        REASON ,
                        REASON_NAME ,
                        REASON_CD ,
                        INST_FREQ ,
                        INST_FREQ_NAME ,
                        INST_FREQ_CD ,
                        PLCY_STAT ,
                        PLCY_STAT_NAME ,
                        PLCY_STAT_CD ,
                        PLCY_REC_TYPE ,
                        PLCY_REC_TYPE_NAME ,
                        PLCY_REC_TYPE_CD ,
                        CTRY_OF_ORIG ,
                        CTRY_OF_ORIG_NAME ,
                        CTRY_OF_ORIG_CD ,
                        NBR_OF_INST ,
                        NBR_OF_INST_NAME ,
                        NBR_OF_INST_CD ,
                        LOB ,
                        LOB_NAME ,
                        LOB_CD ,
                        PUC ,
                        PUC_NAME ,
                        PUC_CD ,
                        PROD_GRP ,
                        PROD_GRP_NAME ,
                        PROD_GRP_CD ,
                        UW ,
                        UW_NAME ,
                        UW_FIRST_NM ,
                        UW_LAST_NM ,
                        UW_CD ,
                        U_A ,
                        U_A_NAME ,
                        U_A_FIRST_NM ,
                        U_A_LAST_NM ,
                        U_A_CD ,
                        INSRD ,
                        INSRD_NAME ,
                        INSRD_REG ,
                        INSRD_CTRY ,
                        INSRD_ST ,
                        INSRD_NAIC ,
                        INSRD_LEGAL_NM ,
                        INSRD_ADDR_NM ,
                        INSRD_ADDR ,
                        INSRED_POSTAL_CD ,
                        INSRD_FORTUNE_500 ,
                        INSRD_MKT_CAP ,
                        INSRD_ANN_REV ,
                        INSRD_D_AND_B ,
                        INSRD_PHONE_NBR ,
                        INSRD_FAX_NBR ,
                        INSRD_CD ,
                        ASSRD ,
                        ASSRD_NAME ,
                        ASSRD_ADDR_1 ,
                        ASSRD_ADDR_2 ,
                        ASSRD_ADDR_3 ,
                        ASSRD_ADDR_4 ,
                        ASSRD_ADDR_5 ,
                        ASSRD_REG ,
                        ASSRD_CTRY ,
                        ASSRD_ST ,
                        ASSRD_NAIC ,
                        ASSRD_LEGAL_NM ,
                        ASSRD_ADDR_NM ,
                        ASSRD_ADDR ,
                        ASSRD_POSTAL_CD ,
                        ASSRD_FORTUNE_500 ,
                        ASSRD_MKT_CAP ,
                        ASSRD_ANN_REV ,
                        ASSRD_D_AND_B ,
                        ASSRD_PHONE_NBR ,
                        ASSRD_NFP_FLG ,
                        ASSRD_FAX_NBR ,
                        ASSRD_CD ,
                        ASSR_RPII_FLG ,
                        ASSURED_TOTAL_REVENUE ,
                        ASSURED_GENERAL_2 ,
                        ASSURED_GENERAL_1 ,
                        REASSRD ,
                        REASSRD_NAME ,
                        REASSRD_REG ,
                        REASSRD_CTRY ,
                        REASSRD_ST ,
                        REASSRD_NAIC ,
                        REASSRD_LEGAL_NM ,
                        REASSRD_ADDR_NM ,
                        REASSRD_ADDR ,
                        REASSRD_POSTAL_CD ,
                        REASSRD_FORTUNE_500 ,
                        REASSRD_MKT_CAP ,
                        REASSRD_ANN_REV ,
                        REASSRD_D_AND_B ,
                        REASSRD_PHONE_NBR ,
                        REASSRD_FAX_NBR ,
                        REASSRD_NFP_FLG ,
                        REASSRD_CODE ,
                        REASSURED_RPII_FLAG ,
                        REASSURED_GENERAL_1 ,
                        REASSURED_GENERAL_2 ,
                        REASSURED_TOTAL_REVENUE ,
                        RSC ,
                        RSC_NAME ,
                        RSC_REG ,
                        RSC_OTRY ,
                        RSC_ST ,
                        RSC_NAIC ,
                        RSC_LEGAL_NM ,
                        RSC_ADDR_NM ,
                        RSC_ADDR ,
                        RSC_POSTAL_CD ,
                        RSC__FORTUNE_500 ,
                        RSC_MKT_CAP ,
                        RSC_ANN_REV ,
                        RSC_D_AND_B ,
                        RSC_PHONE_NBR ,
                        RSC_FAX_NBR ,
                        RSC_CD ,
                        ORIG_BRKR ,
                        ORIG_BRKR_NAME ,
                        ORIG_BRKR_ADDR_1 ,
                        ORIG_BRKR_ADDR_2 ,
                        ORIG_BRKR_CITY ,
                        ORIG_BRKR_POSTAL_CD ,
                        ORIG_BRKR_CTRY ,
                        ORIG_BRKR_PHONE_NBR ,
                        ORIG_BRKR_FAX_NBR ,
                        ORIG_BRKR_CD ,
                        CAPTIVE ,
                        CAPTIVE_NAME ,
                        CAPTIVE_STREET_1 ,
                        CAPTIVE_STREET_2 ,
                        CAPTIVE_CITY ,
                        CAPTIVE_ST ,
                        CAPTIVE_POSTAL_CD ,
                        CAPTIVE_CTRY ,
                        CAPTIVE_CD ,
                        BRKR_CONT ,
                        BRKR_CONT_NAME ,
                        BRKR_CONT_COMP_CD ,
                        BRKR_CONT_COMP_NM ,
                        BRKR_CONT_CD ,
                        ORIG_BRKR_CONT_CD ,
                        MSTR_PLCY ,
                        MSTR_PLCY_NAME ,
                        MSTR_PLCY_CD ,
                        MSTR_PLCY_TYPE ,
                        MSTR_PLCY_MTYPES ,
                        MSTR_PLCY_1 ,
                        MSTR_PLCY_NAME_1 ,
                        MSTR_PLCY_CD_1 ,
                        MSTR_PLCY_TYPE_1 ,
                        MSTR_PLCY_MTYPES_1 ,
                        MSTR_PLCY_2 ,
                        MSTR_PLCY_NAME_2 ,
                        MSTR_PLCY_CD_2 ,
                        MSTR_PLCY_TYPE_2 ,
                        MSTR_PLCY_MTYPES_2 ,
                        MSTR_PLCY_3 ,
                        MSTR_PLCY_NAME_3 ,
                        MSTR_PLCY_CD_3 ,
                        MSTR_PLCY_TYPE_3 ,
                        MSTR_PLCY_MTYPES_3 ,
                        PLCY_SECT_DET ,
                        PLCY ,
                        PLCY_NAME ,
                        PLCY_ENDRSMNT_NUM ,
                        PLCY_NBR ,
                        PLCY_RENEW_OF ,
                        LAST_UPDT_DT ,
                        AWAC_PCT_SHARE ,
                        COMM_P_1 ,
                        INCEPT__1 ,
                        EXP__1 ,
                        WRTTN_DT ,
                        RECVD_DT ,
                        BOUND_DT ,
                        QUOTE_DT ,
                        PENDLIT_DT ,
                        PLCY_CD ,
                        UW__1 ,
                        PLCY_ADMITTED_FLAG ,
                        PLCY_SECT ,
                        PLCY_SECT_NAME ,
                        SECT_STAT ,
                        SECT_TYPE ,
                        PLCY_SECT_CD ,
                        COV ,
                        BRKRGRP ,
                        BRKRGRP_NAME ,
                        BRKRGRP_CD ,
                        BRANCH ,
                        BRANCH_NAME ,
                        BRANCH_CD ,
                        PROD_DEPT ,
                        PROD_DEPT_NAME ,
                        PROD_DEPT_CD ,
                        ASLOB ,
                        ASLOB_NAME ,
                        ASLOB_CODE ,
                        NYFTZ ,
                        BRKR ,
                        BRKR_NAME ,
                        BRKR_ADDR_LN_5 ,
                        BRKR_ADDR_LN_1 ,
                        BRKR_RPII_FLG ,
                        BRKR_ADDR_LN_2 ,
                        BRKR_ADDR_LN_3 ,
                        BRKR_ADDR_LN_4 ,
                        BRKR_REG ,
                        BRKR_CTRY ,
                        BRKR_LEGAL_NM ,
                        BRKR_ADDR ,
                        BRKR_POSTAL_CD ,
                        BRKR_PHONE_NBR ,
                        BRKR_FAX_NBR ,
                        BRKR_FORTUNE_500 ,
                        BRKR_MKT_CAP ,
                        BRKR_ANN_REV ,
                        BRKR_D_AND_B ,
                        BRKR_ST ,
                        BRKR_ADDR_NM ,
                        BRKR_CD ,
                        BRKR_NAIC ,
                        BROKER_GENERAL_1 ,
                        BROKER_GENERAL_2 ,
                        BROKER_TOTAL_REVENUE ,
                        SECT ,
                        SECT_NAME ,
                        SECT_CD ,
                        WRDNG ,
                        LOSSADJUSTER ,
                        SUBJ ,
                        PLCY_LOB ,
                        PLCY_LOB_NAME ,
                        PLCY_LOB_CD ,
                        PLCY_PUC ,
                        PLCY_PUC_NAME ,
                        PLCY_PUC_CD ,
                        PLCY_PROD_GRP ,
                        PLCY_PROD_GRP_NAME ,
                        PLCY_PROD_GRP_CD ,
                        PLCY_PROD_DEPT ,
                        PLCY_PROD_DEPT_NAME ,
                        PLCY_PROD_DEPT_CD ,
                        PLCY_PROD_SECT ,
                        PLCY_PROD_SECT_NAME ,
                        PLCY_PROD_SECT_CD ,
                        RISK_LOC_CTRY_PARENT ,
                        RISK_LOC_ST_PARENT ,
                        RISK_LOC_REG_PARENT ,
                        BROKER_EMAIL
      --     ,ASSRD_TICKER
                        ,
                        '-9999' ,
                        'OPENBOX' ,
                        1
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS;  


-- Swich  out  and Swich in


        EXEC EDW_PREPROD.dbo.USP_MPD_SWITCH 'OPENBOX'; 


/*****************************************************
Insert into MAP_POLICY_RI
******************************************************/


        IF EXISTS ( SELECT  1
                    FROM    EDW_PREPROD.dbo.MAP_POLICY_RI
                    WHERE   BE_ID LIKE 'LRI%' )
            BEGIN

                DELETE  FROM EDW_PREPROD.dbo.MAP_POLICY_RI
                WHERE   BE_ID LIKE 'LRI%';

            END;

        INSERT  INTO EDW_PREPROD.dbo.MAP_POLICY_RI
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  UL ,
                  BRCH_GRP ,
                  BRCH_GRP_NAME ,
                  BRCHGRP_CD ,
                  HIGHLVL_BRKRGRP ,
                  HIGHLVL_BRKRGRP_NAME ,
                  HIGHLVL_BRKRGRP_CD ,
                  SKELETON_RISK_FLG ,
                  SKELETON_RISK_FLG_NAME ,
                  SKELETON_RISK_FLG_CD ,
                  AUTHORIZED_FLG ,
                  AUTHORIZED_FLG_NAME ,
                  AUTHORIZED_FLG_CD ,
                  MASTERCLASS1 ,
                  MASTERCLASS1_NAME ,
                  MASTERCLASS1_CD ,
                  RENEW_BUS ,
                  RENEW_BUS_NAME ,
                  RENEW_BUS_CD ,
                  ASSMD_DIRECT ,
                  ASSMD_DIRECT_NAME ,
                  ASSMD_DIRECT_CD ,
                  RISK_LOC_REG ,
                  RISK_LOC_REG_NAME ,
                  RISK_LOC_REG_CD ,
                  RISK_LOC_CTRY ,
                  RISK_LOC_CTRY_NAME ,
                  RISK_LOC_CTRY_CD ,
                  RISK_LOC_ST ,
                  RISK_LOC_ST_NAME ,
                  RISK_LOC_ST_CD ,
                  GEO_CLASS ,
                  GEO_CLASS_NAME ,
                  GEO_CLASS_CD ,
                  CONST ,
                  CONST_NAME ,
                  CONST_CD ,
                  PLCY_INTRNL_STAT ,
                  PLCY_INTRNL_STAT_NAME ,
                  PLCY_INTRNL_STAT_CD ,
                  PLCY_COV_TYPE ,
                  PLCY_COV_TYPE_NAME ,
                  PLCY_COV_TYPE_CD ,
                  INWD_OTWD ,
                  INWD_OTWD_NAME ,
                  INWD_OTWD_CD ,
                  PLCY_TYPE ,
                  PLCY_TYPE_NAME ,
                  PLCY_TYPE_CD ,
                  NEW_RENEW ,
                  NEW_RENEW_NAME ,
                  NEW_RENEW_CD ,
                  PLCY_FORM ,
                  PLCY_FORM_NAME ,
                  PLCY_FORM_CD ,
                  PLCY_TERM ,
                  PLCY_TERM_NAME ,
                  PLCY_TERM_CD ,
                  PROD ,
                  PROD_NAME ,
                  PROD_CD ,
                  CANC_TERM ,
                  CANC_TERM_NAME ,
                  CANC_TERM_CD ,
                  REASON ,
                  REASON_NAME ,
                  REASON_CD ,
                  INST_FREQ ,
                  INST_FREQ_NAME ,
                  INST_FREQ_CD ,
                  PLCY_STAT ,
                  PLCY_STAT_NAME ,
                  PLCY_STAT_CD ,
                  PLCY_REC_TYPE ,
                  PLCY_REC_TYPE_NAME ,
                  PLCY_REC_TYPE_CD ,
                  CTRY_OF_ORIG ,
                  CTRY_OF_ORIG_NAME ,
                  CTRY_OF_ORIG_CD ,
                  NBR_OF_INST ,
                  NBR_OF_INST_NAME ,
                  NBR_OF_INST_CD ,
                  LOB ,
                  LOB_NAME ,
                  LOB_CD ,
                  PUC ,
                  PUC_NAME ,
                  PUC_CD ,
                  PROD_GRP ,
                  PROD_GRP_NAME ,
                  PROD_GRP_CD ,
                  UW ,
                  UW_NAME ,
                  UW_FIRST_NM ,
                  UW_LAST_NM ,
                  UW_CD ,
                  U_A ,
                  U_A_NAME ,
                  U_A_FIRST_NM ,
                  U_A_LAST_NM ,
                  U_A_CD ,
                  INSRD ,
                  INSRD_NAME ,
                  INSRD_REG ,
                  INSRD_CTRY ,
                  INSRD_ST ,
                  INSRD_NAIC ,
                  INSRD_LEGAL_NM ,
                  INSRD_ADDR_NM ,
                  INSRD_ADDR ,
                  INSRED_POSTAL_CD ,
                  INSRD_FORTUNE_500 ,
                  INSRD_MKT_CAP ,
                  INSRD_ANN_REV ,
                  INSRD_D_AND_B ,
                  INSRD_PHONE_NBR ,
                  INSRD_FAX_NBR ,
                  INSRD_CD ,
                  ASSRD ,
                  ASSRD_NAME ,
                  ASSRD_ADDR_1 ,
                  ASSRD_ADDR_2 ,
                  ASSRD_ADDR_3 ,
                  ASSRD_ADDR_4 ,
                  ASSRD_ADDR_5 ,
                  ASSRD_REG ,
                  ASSRD_CTRY ,
                  ASSRD_ST ,
                  ASSRD_NAIC ,
                  ASSRD_LEGAL_NM ,
                  ASSRD_ADDR_NM ,
                  ASSRD_ADDR ,
                  ASSRD_POSTAL_CD ,
                  ASSRD_FORTUNE_500 ,
                  ASSRD_MKT_CAP ,
                  ASSRD_ANN_REV ,
                  ASSRD_D_AND_B ,
                  ASSRD_PHONE_NBR ,
                  ASSRD_NFP_FLG ,
                  ASSRD_FAX_NBR ,
                  ASSRD_CD ,
                  ASSR_RPII_FLG ,
                  ASSURED_TOTAL_REVENUE ,
                  ASSURED_GENERAL_2 ,
                  ASSURED_GENERAL_1 ,
                  REASSRD ,
                  REASSRD_NAME ,
                  REASSRD_REG ,
                  REASSRD_CTRY ,
                  REASSRD_ST ,
                  REASSRD_NAIC ,
                  REASSRD_LEGAL_NM ,
                  REASSRD_ADDR_NM ,
                  REASSRD_ADDR ,
                  REASSRD_POSTAL_CD ,
                  REASSRD_FORTUNE_500 ,
                  REASSRD_MKT_CAP ,
                  REASSRD_ANN_REV ,
                  REASSRD_D_AND_B ,
                  REASSRD_PHONE_NBR ,
                  REASSRD_FAX_NBR ,
                  REASSRD_NFP_FLG ,
                  REASSRD_CODE ,
                  REASSURED_RPII_FLAG ,
                  REASSURED_GENERAL_1 ,
                  REASSURED_GENERAL_2 ,
                  REASSURED_TOTAL_REVENUE ,
                  RSC ,
                  RSC_NAME ,
                  RSC_REG ,
                  RSC_OTRY ,
                  RSC_ST ,
                  RSC_NAIC ,
                  RSC_LEGAL_NM ,
                  RSC_ADDR_NM ,
                  RSC_ADDR ,
                  RSC_POSTAL_CD ,
                  RSC__FORTUNE_500 ,
                  RSC_MKT_CAP ,
                  RSC_ANN_REV ,
                  RSC_D_AND_B ,
                  RSC_PHONE_NBR ,
                  RSC_FAX_NBR ,
                  RSC_CD ,
                  ORIG_BRKR ,
                  ORIG_BRKR_NAME ,
                  ORIG_BRKR_ADDR_1 ,
                  ORIG_BRKR_ADDR_2 ,
                  ORIG_BRKR_CITY ,
                  ORIG_BRKR_POSTAL_CD ,
                  ORIG_BRKR_CTRY ,
                  ORIG_BRKR_PHONE_NBR ,
                  ORIG_BRKR_FAX_NBR ,
                  ORIG_BRKR_CD ,
                  CAPTIVE ,
                  CAPTIVE_NAME ,
                  CAPTIVE_STREET_1 ,
                  CAPTIVE_STREET_2 ,
                  CAPTIVE_CITY ,
                  CAPTIVE_ST ,
                  CAPTIVE_POSTAL_CD ,
                  CAPTIVE_CTRY ,
                  CAPTIVE_CD ,
                  BRKR_CONT ,
                  BRKR_CONT_NAME ,
                  BRKR_CONT_COMP_CD ,
                  BRKR_CONT_COMP_NM ,
                  BRKR_CONT_CD ,
                  ORIG_BRKR_CONT_CD ,
                  MSTR_PLCY ,
                  MSTR_PLCY_NAME ,
                  MSTR_PLCY_CD ,
                  MSTR_PLCY_TYPE ,
                  MSTR_PLCY_MTYPES ,
                  MSTR_PLCY_1 ,
                  MSTR_PLCY_NAME_1 ,
                  MSTR_PLCY_CD_1 ,
                  MSTR_PLCY_TYPE_1 ,
                  MSTR_PLCY_MTYPES_1 ,
                  MSTR_PLCY_2 ,
                  MSTR_PLCY_NAME_2 ,
                  MSTR_PLCY_CD_2 ,
                  MSTR_PLCY_TYPE_2 ,
                  MSTR_PLCY_MTYPES_2 ,
                  MSTR_PLCY_3 ,
                  MSTR_PLCY_NAME_3 ,
                  MSTR_PLCY_CD_3 ,
                  MSTR_PLCY_TYPE_3 ,
                  MSTR_PLCY_MTYPES_3 ,
                  PLCY_SECT_DET ,
                  PLCY ,
                  PLCY_NAME ,
                  PLCY_ENDRSMNT_NUM ,
                  PLCY_NBR ,
                  PLCY_RENEW_OF ,
                  LAST_UPDT_DT ,
                  AWAC_PCT_SHARE ,
                  COMM_P_1 ,
                  INCEPT__1 ,
                  EXP__1 ,
                  WRTTN_DT ,
                  RECVD_DT ,
                  BOUND_DT ,
                  QUOTE_DT ,
                  PENDLIT_DT ,
                  PLCY_CD ,
                  UW__1 ,
                  PLCY_ADMITTED_FLAG ,
                  PLCY_SECT ,
                  PLCY_SECT_NAME ,
                  SECT_STAT ,
                  SECT_TYPE ,
                  PLCY_SECT_CD ,
                  COV ,
                  BRKRGRP ,
                  BRKRGRP_NAME ,
                  BRKRGRP_CD ,
                  BRANCH ,
                  BRANCH_NAME ,
                  BRANCH_CD ,
                  PROD_DEPT ,
                  PROD_DEPT_NAME ,
                  PROD_DEPT_CD ,
                  ASLOB ,
                  ASLOB_NAME ,
                  ASLOB_CODE ,
                  NYFTZ ,
                  BRKR ,
                  BRKR_NAME ,
                  BRKR_ADDR_LN_5 ,
                  BRKR_ADDR_LN_1 ,
                  BRKR_RPII_FLG ,
                  BRKR_ADDR_LN_2 ,
                  BRKR_ADDR_LN_3 ,
                  BRKR_ADDR_LN_4 ,
                  BRKR_REG ,
                  BRKR_CTRY ,
                  BRKR_LEGAL_NM ,
                  BRKR_ADDR ,
                  BRKR_POSTAL_CD ,
                  BRKR_PHONE_NBR ,
                  BRKR_FAX_NBR ,
                  BRKR_FORTUNE_500 ,
                  BRKR_MKT_CAP ,
                  BRKR_ANN_REV ,
                  BRKR_D_AND_B ,
                  BRKR_ST ,
                  BRKR_ADDR_NM ,
                  BRKR_CD ,
                  BRKR_NAIC ,
                  BROKER_GENERAL_1 ,
                  BROKER_GENERAL_2 ,
                  BROKER_TOTAL_REVENUE ,
                  SECT ,
                  SECT_NAME ,
                  SECT_CD ,
                  WRDNG ,
                  LOSSADJUSTER ,
                  SUBJ ,
                  PLCY_LOB ,
                  PLCY_LOB_NAME ,
                  PLCY_LOB_CD ,
                  PLCY_PUC ,
                  PLCY_PUC_NAME ,
                  PLCY_PUC_CD ,
                  PLCY_PROD_GRP ,
                  PLCY_PROD_GRP_NAME ,
                  PLCY_PROD_GRP_CD ,
                  PLCY_PROD_DEPT ,
                  PLCY_PROD_DEPT_NAME ,
                  PLCY_PROD_DEPT_CD ,
                  PLCY_PROD_SECT ,
                  PLCY_PROD_SECT_NAME ,
                  PLCY_PROD_SECT_CD ,
                  RISK_LOC_CTRY_PARENT ,
                  RISK_LOC_ST_PARENT ,
                  RISK_LOC_REG_PARENT ,
                  BROKER_EMAIL
                )
                SELECT  BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        UL ,
                        BRCH_GRP ,
                        BRCH_GRP_NAME ,
                        BRCHGRP_CD ,
                        HIGHLVL_BRKRGRP ,
                        HIGHLVL_BRKRGRP_NAME ,
                        HIGHLVL_BRKRGRP_CD ,
                        SKELETON_RISK_FLG ,
                        SKELETON_RISK_FLG_NAME ,
                        SKELETON_RISK_FLG_CD ,
                        AUTHORIZED_FLG ,
                        AUTHORIZED_FLG_NAME ,
                        AUTHORIZED_FLG_CD ,
                        MASTERCLASS1 ,
                        MASTERCLASS1_NAME ,
                        MASTERCLASS1_CD ,
                        RENEW_BUS ,
                        RENEW_BUS_NAME ,
                        RENEW_BUS_CD ,
                        ASSMD_DIRECT ,
                        ASSMD_DIRECT_NAME ,
                        ASSMD_DIRECT_CD ,
                        RISK_LOC_REG ,
                        RISK_LOC_REG_NAME ,
                        RISK_LOC_REG_CD ,
                        RISK_LOC_CTRY ,
                        RISK_LOC_CTRY_NAME ,
                        RISK_LOC_CTRY_CD ,
                        RISK_LOC_ST ,
                        RISK_LOC_ST_NAME ,
                        RISK_LOC_ST_CD ,
                        GEO_CLASS ,
                        GEO_CLASS_NAME ,
                        GEO_CLASS_CD ,
                        CONST ,
                        CONST_NAME ,
                        CONST_CD ,
                        PLCY_INTRNL_STAT ,
                        PLCY_INTRNL_STAT_NAME ,
                        PLCY_INTRNL_STAT_CD ,
                        PLCY_COV_TYPE ,
                        PLCY_COV_TYPE_NAME ,
                        PLCY_COV_TYPE_CD ,
                        INWD_OTWD ,
                        INWD_OTWD_NAME ,
                        INWD_OTWD_CD ,
                        PLCY_TYPE ,
                        PLCY_TYPE_NAME ,
                        PLCY_TYPE_CD ,
                        NEW_RENEW ,
                        NEW_RENEW_NAME ,
                        NEW_RENEW_CD ,
                        PLCY_FORM ,
                        PLCY_FORM_NAME ,
                        PLCY_FORM_CD ,
                        PLCY_TERM ,
                        PLCY_TERM_NAME ,
                        PLCY_TERM_CD ,
                        PROD ,
                        PROD_NAME ,
                        PROD_CD ,
                        CANC_TERM ,
                        CANC_TERM_NAME ,
                        CANC_TERM_CD ,
                        REASON ,
                        REASON_NAME ,
                        REASON_CD ,
                        INST_FREQ ,
                        INST_FREQ_NAME ,
                        INST_FREQ_CD ,
                        PLCY_STAT ,
                        PLCY_STAT_NAME ,
                        PLCY_STAT_CD ,
                        PLCY_REC_TYPE ,
                        PLCY_REC_TYPE_NAME ,
                        PLCY_REC_TYPE_CD ,
                        CTRY_OF_ORIG ,
                        CTRY_OF_ORIG_NAME ,
                        CTRY_OF_ORIG_CD ,
                        NBR_OF_INST ,
                        NBR_OF_INST_NAME ,
                        NBR_OF_INST_CD ,
                        LOB ,
                        LOB_NAME ,
                        LOB_CD ,
                        PUC ,
                        PUC_NAME ,
                        PUC_CD ,
                        PROD_GRP ,
                        PROD_GRP_NAME ,
                        PROD_GRP_CD ,
                        UW ,
                        UW_NAME ,
                        UW_FIRST_NM ,
                        UW_LAST_NM ,
                        UW_CD ,
                        U_A ,
                        U_A_NAME ,
                        U_A_FIRST_NM ,
                        U_A_LAST_NM ,
                        U_A_CD ,
                        INSRD ,
                        INSRD_NAME ,
                        INSRD_REG ,
                        INSRD_CTRY ,
                        INSRD_ST ,
                        INSRD_NAIC ,
                        INSRD_LEGAL_NM ,
                        INSRD_ADDR_NM ,
                        INSRD_ADDR ,
                        INSRED_POSTAL_CD ,
                        INSRD_FORTUNE_500 ,
                        INSRD_MKT_CAP ,
                        INSRD_ANN_REV ,
                        INSRD_D_AND_B ,
                        INSRD_PHONE_NBR ,
                        INSRD_FAX_NBR ,
                        INSRD_CD ,
                        ASSRD ,
                        ASSRD_NAME ,
                        ASSRD_ADDR_1 ,
                        ASSRD_ADDR_2 ,
                        ASSRD_ADDR_3 ,
                        ASSRD_ADDR_4 ,
                        ASSRD_ADDR_5 ,
                        ASSRD_REG ,
                        ASSRD_CTRY ,
                        ASSRD_ST ,
                        ASSRD_NAIC ,
                        ASSRD_LEGAL_NM ,
                        ASSRD_ADDR_NM ,
                        ASSRD_ADDR ,
                        ASSRD_POSTAL_CD ,
                        ASSRD_FORTUNE_500 ,
                        ASSRD_MKT_CAP ,
                        ASSRD_ANN_REV ,
                        ASSRD_D_AND_B ,
                        ASSRD_PHONE_NBR ,
                        ASSRD_NFP_FLG ,
                        ASSRD_FAX_NBR ,
                        ASSRD_CD ,
                        ASSR_RPII_FLG ,
                        ASSURED_TOTAL_REVENUE ,
                        ASSURED_GENERAL_2 ,
                        ASSURED_GENERAL_1 ,
                        REASSRD ,
                        REASSRD_NAME ,
                        REASSRD_REG ,
                        REASSRD_CTRY ,
                        REASSRD_ST ,
                        REASSRD_NAIC ,
                        REASSRD_LEGAL_NM ,
                        REASSRD_ADDR_NM ,
                        REASSRD_ADDR ,
                        REASSRD_POSTAL_CD ,
                        REASSRD_FORTUNE_500 ,
                        REASSRD_MKT_CAP ,
                        REASSRD_ANN_REV ,
                        REASSRD_D_AND_B ,
                        REASSRD_PHONE_NBR ,
                        REASSRD_FAX_NBR ,
                        REASSRD_NFP_FLG ,
                        REASSRD_CODE ,
                        REASSURED_RPII_FLAG ,
                        REASSURED_GENERAL_1 ,
                        REASSURED_GENERAL_2 ,
                        REASSURED_TOTAL_REVENUE ,
                        RSC ,
                        RSC_NAME ,
                        RSC_REG ,
                        RSC_OTRY ,
                        RSC_ST ,
                        RSC_NAIC ,
                        RSC_LEGAL_NM ,
                        RSC_ADDR_NM ,
                        RSC_ADDR ,
                        RSC_POSTAL_CD ,
                        RSC__FORTUNE_500 ,
                        RSC_MKT_CAP ,
                        RSC_ANN_REV ,
                        RSC_D_AND_B ,
                        RSC_PHONE_NBR ,
                        RSC_FAX_NBR ,
                        RSC_CD ,
                        ORIG_BRKR ,
                        ORIG_BRKR_NAME ,
                        ORIG_BRKR_ADDR_1 ,
                        ORIG_BRKR_ADDR_2 ,
                        ORIG_BRKR_CITY ,
                        ORIG_BRKR_POSTAL_CD ,
                        ORIG_BRKR_CTRY ,
                        ORIG_BRKR_PHONE_NBR ,
                        ORIG_BRKR_FAX_NBR ,
                        ORIG_BRKR_CD ,
                        CAPTIVE ,
                        CAPTIVE_NAME ,
                        CAPTIVE_STREET_1 ,
                        CAPTIVE_STREET_2 ,
                        CAPTIVE_CITY ,
                        CAPTIVE_ST ,
                        CAPTIVE_POSTAL_CD ,
                        CAPTIVE_CTRY ,
                        CAPTIVE_CD ,
                        BRKR_CONT ,
                        BRKR_CONT_NAME ,
                        BRKR_CONT_COMP_CD ,
                        BRKR_CONT_COMP_NM ,
                        BRKR_CONT_CD ,
                        ORIG_BRKR_CONT_CD ,
                        MSTR_PLCY ,
                        MSTR_PLCY_NAME ,
                        MSTR_PLCY_CD ,
                        MSTR_PLCY_TYPE ,
                        MSTR_PLCY_MTYPES ,
                        MSTR_PLCY_1 ,
                        MSTR_PLCY_NAME_1 ,
                        MSTR_PLCY_CD_1 ,
                        MSTR_PLCY_TYPE_1 ,
                        MSTR_PLCY_MTYPES_1 ,
                        MSTR_PLCY_2 ,
                        MSTR_PLCY_NAME_2 ,
                        MSTR_PLCY_CD_2 ,
                        MSTR_PLCY_TYPE_2 ,
                        MSTR_PLCY_MTYPES_2 ,
                        MSTR_PLCY_3 ,
                        MSTR_PLCY_NAME_3 ,
                        MSTR_PLCY_CD_3 ,
                        MSTR_PLCY_TYPE_3 ,
                        MSTR_PLCY_MTYPES_3 ,
                        PLCY_SECT_DET ,
                        PLCY ,
                        PLCY_NAME ,
                        PLCY_ENDRSMNT_NUM ,
                        PLCY_NBR ,
                        PLCY_RENEW_OF ,
                        LAST_UPDT_DT ,
                        AWAC_PCT_SHARE ,
                        COMM_P_1 ,
                        INCEPT__1 ,
                        EXP__1 ,
                        WRTTN_DT ,
                        RECVD_DT ,
                        BOUND_DT ,
                        QUOTE_DT ,
                        PENDLIT_DT ,
                        PLCY_CD ,
                        UW__1 ,
                        PLCY_ADMITTED_FLAG ,
                        PLCY_SECT ,
                        PLCY_SECT_NAME ,
                        SECT_STAT ,
                        SECT_TYPE ,
                        PLCY_SECT_CD ,
                        COV ,
                        BRKRGRP ,
                        BRKRGRP_NAME ,
                        BRKRGRP_CD ,
                        BRANCH ,
                        BRANCH_NAME ,
                        BRANCH_CD ,
                        PROD_DEPT ,
                        PROD_DEPT_NAME ,
                        PROD_DEPT_CD ,
                        ASLOB ,
                        ASLOB_NAME ,
                        ASLOB_CODE ,
                        NYFTZ ,
                        BRKR ,
                        BRKR_NAME ,
                        BRKR_ADDR_LN_5 ,
                        BRKR_ADDR_LN_1 ,
                        BRKR_RPII_FLG ,
                        BRKR_ADDR_LN_2 ,
                        BRKR_ADDR_LN_3 ,
                        BRKR_ADDR_LN_4 ,
                        BRKR_REG ,
                        BRKR_CTRY ,
                        BRKR_LEGAL_NM ,
                        BRKR_ADDR ,
                        BRKR_POSTAL_CD ,
                        BRKR_PHONE_NBR ,
                        BRKR_FAX_NBR ,
                        BRKR_FORTUNE_500 ,
                        BRKR_MKT_CAP ,
                        BRKR_ANN_REV ,
                        BRKR_D_AND_B ,
                        BRKR_ST ,
                        BRKR_ADDR_NM ,
                        BRKR_CD ,
                        BRKR_NAIC ,
                        BROKER_GENERAL_1 ,
                        BROKER_GENERAL_2 ,
                        BROKER_TOTAL_REVENUE ,
                        SECT ,
                        SECT_NAME ,
                        SECT_CD ,
                        WRDNG ,
                        LOSSADJUSTER ,
                        SUBJ ,
                        PLCY_LOB ,
                        PLCY_LOB_NAME ,
                        PLCY_LOB_CD ,
                        PLCY_PUC ,
                        PLCY_PUC_NAME ,
                        PLCY_PUC_CD ,
                        PLCY_PROD_GRP ,
                        PLCY_PROD_GRP_NAME ,
                        PLCY_PROD_GRP_CD ,
                        PLCY_PROD_DEPT ,
                        PLCY_PROD_DEPT_NAME ,
                        PLCY_PROD_DEPT_CD ,
                        PLCY_PROD_SECT ,
                        PLCY_PROD_SECT_NAME ,
                        PLCY_PROD_SECT_CD ,
                        RISK_LOC_CTRY_PARENT ,
                        RISK_LOC_ST_PARENT ,
                        RISK_LOC_REG_PARENT ,
                        BROKER_EMAIL
                FROM    EDW_PREPROD.dbo.MAP_POLICY_RI_LLYDS;

/****************************
Insert into MAP_CLM
*****************************/

        IF EXISTS ( SELECT  1
                    FROM    EDW_PREPROD.dbo.MAP_CLM_EDW
                    WHERE   BE_ID LIKE 'LCLS%' )
            BEGIN

                DELETE  FROM EDW_PREPROD.dbo.MAP_CLM_EDW
                WHERE   BE_ID LIKE 'LCLS%';

            END;

        INSERT  INTO EDW_PREPROD.dbo.MAP_CLM_EDW
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  AUTH_BY ,
                  AUTH_BY_NAME ,
                  AUTHORIZED_BY_CODE ,
                  CLM_TYP ,
                  CLM_TYP_NAME ,
                  CLM_TYPE_CD ,
                  CLM_STAT ,
                  CLM_STAT_NAME ,
                  CLM_STATUS_CD ,
                  DT_LOSS_QUAL ,
                  DT_LOSS_QUAL_NAME ,
                  DT_LOSS_QUAL_CD ,
                  LOSS_CAUSE ,
                  LOSS_CAUSE_NAME ,
                  LOSS_CAUSE_CD ,
                  ORIGIN_BRCH ,
                  ORIGIN_BRCH_NAME ,
                  ORIGIN_BRCH_CD ,
                  SBRGTN ,
                  SBRGTN_NAME ,
                  SBRGTN_CD ,
                  DNL_RSN ,
                  DNL_RSN_NAME ,
                  DNL_RSN_CD ,
                  ACTN ,
                  ACTN_NAME ,
                  ACTN_CD ,
                  INTGRTD_OCC ,
                  INTGRTD_OCC_NAME ,
                  INTGRTD_OCC_CD ,
                  FRST_MVMT_LST_MVD ,
                  FRST_MVMT_LST_MVD_NAME ,
                  FRST_MVMT_LST_MVD_CD ,
                  LOSS_AREA ,
                  LOSS_AREA_NAME ,
                  LOSS_AREA_CD ,
                  NRTV_GRP ,
                  NRTV_GRP_NAME ,
                  NRTV_GRP_CD ,
                  DOC_PATH ,
                  LOSS_ANAL2 ,
                  LOSS_ANAL2_NAME ,
                  LOSS_ANAL2_CD ,
                  LOSS_ANAL3 ,
                  LOSS_ANAL3_NAME ,
                  LOSS_ANAL3_CD ,
                  LOSS_ANAL4 ,
                  LOSS_ANAL4_NAME ,
                  LOSS_ANAL4_CD ,
                  LVL1_CAT ,
                  LVL1_CAT_NAME ,
                  LVL1_CAT_CD ,
                  LVL1_CAT_QUAL ,
                  LVL2_CAT ,
                  LVL2_CAT_NAME ,
                  LVL2_CAT_CD ,
                  LVL2_CAT_QUAL ,
                  LVL3_CAT ,
                  LVL3_CAT_NAME ,
                  LVL3_CAT_CD ,
                  LVL3_CAT_QUAL ,
                  CLM_HNDLR ,
                  CLM_HNDLR_NAME ,
                  CLM_HNDLR_CD ,
                  SCND_MVMT_LST_MVD ,
                  SCND_MVMT_LST_MVD_NAME ,
                  SCND_MVMT_LST_MVD_CD ,
                  THRD_MVMT_LST_MVD ,
                  THRD_MVMT_LST_MVD_NAME ,
                  THRD_MVMT_LST_MVD_CD ,
                  CLAIMANT ,
                  CLAIMANT_NAME ,
                  CLMT_CODE ,
                  CLMT_LGL_NAME ,
                  CLMT_ADDR_LINE5 ,
                  CLMT_D_AND_B ,
                  CLMT_DOM_RGN_CD ,
                  CLMT_ADDR_LINE3 ,
                  CLMT_ADDR_LINE2 ,
                  CLMT_MKT_CAP ,
                  CLMT_DOM_CTRY_CD ,
                  CLMT_SIC_CD ,
                  CLMT_DOM_ST_CD ,
                  CLMT_ADDR_LINE1 ,
                  CLMT_DOM_ST_NM ,
                  CLMT_PHONE_NBR ,
                  CLMT_ANN_REV ,
                  CLMT_FORTUNE_500 ,
                  CLMT_ADDR_NM ,
                  CLMT_POST_CD ,
                  CLMT_ADDR ,
                  CLMT_DOM_CTRY_NM ,
                  CLMT_NAIC ,
                  CLMT_FAX_NBR ,
                  CLMT_DOM_REG_NM ,
                  CLMT_ADDR_LINE4 ,
                  LB ,
                  LB_NAME ,
                  LB_CD ,
                  LB_DOM_RGN_NM ,
                  LB_DOM_RGN_CD ,
                  LB_PHONE_NBR ,
                  LB_DOM_CTRY_CD ,
                  LB_SIC_CD ,
                  LB_FORTUNE_500 ,
                  LB_NAIC ,
                  LB_ANN_REV ,
                  LB_DOM_ST_CD ,
                  LB_POSTAL_CD ,
                  LB_LGL_NM ,
                  LB_ADDR_NM ,
                  LB_ADDR_LINE2 ,
                  LB_ADDR_LINE1 ,
                  LB_MKT_CAP ,
                  LB_ADDR_LINE4 ,
                  LB_FAX_NBR ,
                  LB_ADDR ,
                  LB_DOM_CTRY_NM ,
                  LB_DOM_ST_NM ,
                  LB_ADDR_LINE3 ,
                  LB_ADDR_LINE5 ,
                  LB_D_AND_B ,
                  CA ,
                  CA_NAME ,
                  CA_CD ,
                  CA_ADDR_LINE5 ,
                  CA_POSTAL_CD ,
                  CA_ADDR_LINE3 ,
                  CA_ADDR_LINE1 ,
                  CA_ADDR_NM ,
                  CA_ADDR_LINE4 ,
                  CA_DOM_CTRY_NM ,
                  CA_D_AND_B ,
                  CA_SIC_CD ,
                  CA_FAX_NBR ,
                  CA_PHONE_NBR ,
                  CA_ANN_REV ,
                  CA_MKT_CAP ,
                  CA_NAIC ,
                  CA_FORTUNE_500 ,
                  CA_ADDR ,
                  CA_ADDR_LINE2 ,
                  CA_DOM_ST_NM ,
                  CA_DOM_RGN_CD ,
                  CA_LGL_NM ,
                  CA_DOM_CTRY_CD ,
                  CA_DOM_ST_CD ,
                  CA_DOM_RGN_NM ,
                  HNDL_BRNCH ,
                  HNDL_BRNCH_NAME ,
                  HNDL_BRNCH_CD ,
                  ULU ,
                  ULU_NAME ,
                  ULU_CD ,
                  ULU_FIRST_NM ,
                  ULU_LAST_NM ,
                  ECH ,
                  ECH_NAME ,
                  ECH_CD ,
                  ECH_FIRST_NM ,
                  ECH_LAST_NM ,
                  CLM ,
                  CLM_NAME ,
                  CLM_CD ,
                  DT_LAST_UPDT ,
                  NEXT_RVW_DT ,
                  ADVSD_DT ,
                  LOSS_BRKR_REF2 ,
                  DT_LAST_MVMT ,
                  LOSS_BRKR_REF1 ,
                  CLAIM_CLOSED_DATE ,
                  EVNT_DT ,
                  ATTCH_DT ,
                  CLM_MSTR_REF ,
                  DT_LOSS_FROM ,
                  DT_LOSS_TO ,
                  DT_LAST_SEEN ,
                  ADVISE_TYPE_QUALIFIER ,
                  CLM_SECT ,
                  CLM_SECT_NAME ,
                  CLM_SECT_CD ,
                  MJR_PART_TYPE_CD ,
                  UA_LN_TYPE ,
                  PART_GRP_NBR ,
                  MJR_PART_TYPE ,
                  MSTR_PLCY_PARENT ,
                  BE_START_DATE ,
                  BE_END_DATE ,
                  SEVERITY_CODE ,
                  SEVERE_REPORTABLE ,
                  INSURANCE_TYPE_DESC ,
                  INSURANCE_TYPE_CODE ,
                  CLAIM_CAUSE_GROUP_CODE ,
                  CLAIM_CAUSE_GROUP_DESC ,
                  LITIGATION_TYPE_DESC ,
                  NATURE_OF_INJURY_DESC ,
                  NATURE_OF_INJURY_GROUP ,
                  NATURE_OF_ALLEGATION ,
                  NATURE_OF_ALLEGATION_GROU ,
                  FILE_TYPE ,
                  INCIDENT_DESC ,
                  CLAIM_SOURCE ,
                  ACCIDENT_DATE ,
                  DATE_REPORTED_TO_DARWIN ,
                  CLAIM_MADE_DATE ,
                  IVOS_PRODUCT ,
                  FINPRODGRP ,
                  CLAIM_ALTERNATE_CAUSE_CODE ,
                  CLAIM_ALTERNATE_CAUSE_DESC ,
                  CLAIM_ALT_CAUSE_GROUP_CODE ,
                  CLAIM_ALT_CAUSE_GROUP_DESC ,
                  EXAMINER1 ,
                  CLAIMANTLOSSDESCRIPTION ,
                  INCIDENT_LOCATION_DESC ,
                  LITIGATED ,
                  REPRESENTED ,
                  MASTER_CLAIM_NUMBER ,
                  MASTERCLAIM ,
                  INSURED_STATE
                )
                SELECT  BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        AUTH_BY ,
                        AUTH_BY_NAME ,
                        AUTHORIZED_BY_CODE ,
                        CLM_TYP ,
                        CLM_TYP_NAME ,
                        CLM_TYPE_CD ,
                        CLM_STAT ,
                        CLM_STAT_NAME ,
                        CLM_STATUS_CD ,
                        DT_LOSS_QUAL ,
                        DT_LOSS_QUAL_NAME ,
                        DT_LOSS_QUAL_CD ,
                        LOSS_CAUSE ,
                        LOSS_CAUSE_NAME ,
                        LOSS_CAUSE_CD ,
                        ORIGIN_BRCH ,
                        ORIGIN_BRCH_NAME ,
                        ORIGIN_BRCH_CD ,
                        SBRGTN ,
                        SBRGTN_NAME ,
                        SBRGTN_CD ,
                        DNL_RSN ,
                        DNL_RSN_NAME ,
                        DNL_RSN_CD ,
                        ACTN ,
                        ACTN_NAME ,
                        ACTN_CD ,
                        INTGRTD_OCC ,
                        INTGRTD_OCC_NAME ,
                        INTGRTD_OCC_CD ,
                        FRST_MVMT_LST_MVD ,
                        FRST_MVMT_LST_MVD_NAME ,
                        FRST_MVMT_LST_MVD_CD ,
                        LOSS_AREA ,
                        LOSS_AREA_NAME ,
                        LOSS_AREA_CD ,
                        NRTV_GRP ,
                        NRTV_GRP_NAME ,
                        NRTV_GRP_CD ,
                        DOC_PATH ,
                        LOSS_ANAL2 ,
                        LOSS_ANAL2_NAME ,
                        LOSS_ANAL2_CD ,
                        LOSS_ANAL3 ,
                        LOSS_ANAL3_NAME ,
                        LOSS_ANAL3_CD ,
                        LOSS_ANAL4 ,
                        LOSS_ANAL4_NAME ,
                        LOSS_ANAL4_CD ,
                        LVL1_CAT ,
                        LVL1_CAT_NAME ,
                        LVL1_CAT_CD ,
                        LVL1_CAT_QUAL ,
                        LVL2_CAT ,
                        LVL2_CAT_NAME ,
                        LVL2_CAT_CD ,
                        LVL2_CAT_QUAL ,
                        LVL3_CAT ,
                        LVL3_CAT_NAME ,
                        LVL3_CAT_CD ,
                        LVL3_CAT_QUAL ,
                        CLM_HNDLR ,
                        CLM_HNDLR_NAME ,
                        CLM_HNDLR_CD ,
                        SCND_MVMT_LST_MVD ,
                        SCND_MVMT_LST_MVD_NAME ,
                        SCND_MVMT_LST_MVD_CD ,
                        THRD_MVMT_LST_MVD ,
                        THRD_MVMT_LST_MVD_NAME ,
                        THRD_MVMT_LST_MVD_CD ,
                        CLAIMANT ,
                        CLAIMANT_NAME ,
                        CLMT_CODE ,
                        CLMT_LGL_NAME ,
                        CLMT_ADDR_LINE5 ,
                        CLMT_D_AND_B ,
                        CLMT_DOM_RGN_CD ,
                        CLMT_ADDR_LINE3 ,
                        CLMT_ADDR_LINE2 ,
                        CLMT_MKT_CAP ,
                        CLMT_DOM_CTRY_CD ,
                        CLMT_SIC_CD ,
                        CLMT_DOM_ST_CD ,
                        CLMT_ADDR_LINE1 ,
                        CLMT_DOM_ST_NM ,
                        CLMT_PHONE_NBR ,
                        CLMT_ANN_REV ,
                        CLMT_FORTUNE_500 ,
                        CLMT_ADDR_NM ,
                        CLMT_POST_CD ,
                        CLMT_ADDR ,
                        CLMT_DOM_CTRY_NM ,
                        CLMT_NAIC ,
                        CLMT_FAX_NBR ,
                        CLMT_DOM_REG_NM ,
                        CLMT_ADDR_LINE4 ,
                        LB ,
                        LB_NAME ,
                        LB_CD ,
                        LB_DOM_RGN_NM ,
                        LB_DOM_RGN_CD ,
                        LB_PHONE_NBR ,
                        LB_DOM_CTRY_CD ,
                        LB_SIC_CD ,
                        LB_FORTUNE_500 ,
                        LB_NAIC ,
                        LB_ANN_REV ,
                        LB_DOM_ST_CD ,
                        LB_POSTAL_CD ,
                        LB_LGL_NM ,
                        LB_ADDR_NM ,
                        LB_ADDR_LINE2 ,
                        LB_ADDR_LINE1 ,
                        LB_MKT_CAP ,
                        LB_ADDR_LINE4 ,
                        LB_FAX_NBR ,
                        LB_ADDR ,
                        LB_DOM_CTRY_NM ,
                        LB_DOM_ST_NM ,
                        LB_ADDR_LINE3 ,
                        LB_ADDR_LINE5 ,
                        LB_D_AND_B ,
                        CA ,
                        CA_NAME ,
                        CA_CD ,
                        CA_ADDR_LINE5 ,
                        CA_POSTAL_CD ,
                        CA_ADDR_LINE3 ,
                        CA_ADDR_LINE1 ,
                        CA_ADDR_NM ,
                        CA_ADDR_LINE4 ,
                        CA_DOM_CTRY_NM ,
                        CA_D_AND_B ,
                        CA_SIC_CD ,
                        CA_FAX_NBR ,
                        CA_PHONE_NBR ,
                        CA_ANN_REV ,
                        CA_MKT_CAP ,
                        CA_NAIC ,
                        CA_FORTUNE_500 ,
                        CA_ADDR ,
                        CA_ADDR_LINE2 ,
                        CA_DOM_ST_NM ,
                        CA_DOM_RGN_CD ,
                        CA_LGL_NM ,
                        CA_DOM_CTRY_CD ,
                        CA_DOM_ST_CD ,
                        CA_DOM_RGN_NM ,
                        HNDL_BRNCH ,
                        HNDL_BRNCH_NAME ,
                        HNDL_BRNCH_CD ,
                        ULU ,
                        ULU_NAME ,
                        ULU_CD ,
                        ULU_FIRST_NM ,
                        ULU_LAST_NM ,
                        ECH ,
                        ECH_NAME ,
                        ECH_FIRST_NM ,
                        ECH_LAST_NM ,
                        ECH_CD ,
                        CLM ,
                        CLM_NAME ,
                        CLM_CD ,
                        DT_LAST_UPDT ,
                        NEXT_RVW_DT ,
                        ADVSD_DT ,
                        LOSS_BRKR_REF2 ,
                        DT_LAST_MVMT ,
                        LOSS_BRKR_REF1 ,
                        CLAIM_CLOSED_DATE ,
                        EVNT_DT ,
                        ATTCH_DT ,
                        CLM_MSTR_REF ,
                        DT_LOSS_FROM ,
                        DT_LOSS_TO ,
                        DT_LAST_SEEN ,
                        ADVISE_TYPE_QUALIFIER ,
                        CLM_SECT ,
                        CLM_SECT_NAME ,
                        CLM_SECT_CD ,
                        MJR_PART_TYPE_CD ,
                        UA_LN_TYPE ,
                        PART_GRP_NBR ,
                        MJR_PART_TYPE ,
                        MSTR_PLCY_PARENT ,
                        BE_START_DATE ,
                        BE_END_DATE ,
                        SEVERITY_CODE ,
                        SEVERE_REPORTABLE ,
                        INSURANCE_TYPE_DESC ,
                        INSURANCE_TYPE_CODE ,
                        CLAIM_CAUSE_GROUP_CODE ,
                        CLAIM_CAUSE_GROUP_DESC ,
                        LITIGATION_TYPE_DESC ,
                        NATURE_OF_INJURY_DESC ,
                        NATURE_OF_INJURY_GROUP ,
                        NATURE_OF_ALLEGATION ,
                        NATURE_OF_ALLEGATION_GROU ,
                        FILE_TYPE ,
                        INCIDENT_DESC ,
                        CLAIM_SOURCE ,
                        ACCIDENT_DATE ,
                        DATE_REPORTED_TO_DARWIN ,
                        CLAIM_MADE_DATE ,
                        IVOS_PRODUCT ,
                        FINPRODGRP ,
                        CLAIM_ALTERNATE_CAUSE_CODE ,
                        CLAIM_ALTERNATE_CAUSE_DESC ,
                        CLAIM_ALT_CAUSE_GROUP_CODE ,
                        CLAIM_ALT_CAUSE_GROUP_DESC ,
                        EXAMINER1 ,
                        CLAIMANTLOSSDESCRIPTION ,
                        INCIDENT_LOCATION_DESC ,
                        LITIGATED ,
                        REPRESENTED ,
                        MASTER_CLAIM_NUMBER ,
                        MASTERCLAIM ,
                        INSURED_STATE
                FROM    EDW_PREPROD.dbo.MAP_CLM_LLYDS;
  
	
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


