-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Map_Policy_LLYDS


CREATE PROCEDURE SSIS.usp_LLYDS_RI_Map_Policy_LLYDS
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;


        IF EXISTS
        (
            SELECT *
            FROM EDW_PREPROD.dbo.sysobjects
            WHERE name = 'MAP_POLICY_RI_BASE_LLYDS'
        )
            DROP TABLE EDW_PREPROD.dbo.MAP_POLICY_RI_BASE_LLYDS;

        SELECT al1.BE_ID AS BE_ID,
            CONVERT(CHAR(19), al1.START_DATE, 120) AS START_DATE,
            CONVERT(CHAR(19), al1.END_DATE, 120) AS END_DATE,
            al1.UL AS UL,
            al1.BRCH_GRP AS BRCH_GRP,
            al1.HIGHLVL_BRKRGRP AS HIGHLVL_BRKRGRP,
            al1.SKELETON_RISK_FLG AS SKELETON_RISK_FLG,
            al1.AUTHORIZED_FLG AS AUTHORIZED_FLG,
            al1.MASTERCLASS1 AS MASTERCLASS1,
            al1.RENEW_BUS AS RENEW_BUS,
            al1.ASSMD_DIRECT AS ASSMD_DIRECT,
            al1.RISK_LOC_REG AS RISK_LOC_REG,
            al1.RISK_LOC_CTRY AS RISK_LOC_CTRY,
            al1.RISK_LOC_ST AS RISK_LOC_ST,
            al1.GEO_CLASS AS GEO_CLASS,
            al1.CONST AS CONST,
            al1.PLCY_INTRNL_STAT AS PLCY_INTRNL_STAT,
            al1.PLCY_COV_TYPE AS PLCY_COV_TYPE,
            al1.INWD_OTWD AS INWD_OTWD,
            al1.PLCY_TYPE AS PLCY_TYPE,
            al1.NEW_RENEW AS NEW_RENEW,
            al1.PLCY_FORM AS PLCY_FORM,
            al1.PLCY_TERM AS PLCY_TERM,
            al1.PROD AS PROD,
            al1.CANC_TERM AS CANC_TERM,
            al1.REASON AS REASON,
            al1.INST_FREQ AS INST_FREQ,
            al1.PLCY_STAT AS PLCY_STAT,
            al1.PLCY_REC_TYPE AS PLCY_REC_TYPE,
            al1.CTRY_OF_ORIG AS CTRY_OF_ORIG,
            al1.NBR_OF_INST AS NBR_OF_INST,
            al1.LOB AS LOB,
            al1.PUC AS PUC,
            al1.PROD_GRP AS PROD_GRP,
            al1.UW AS UW,
            al1.U_A AS U_A,
            al1.INSRD AS INSRD,
            al1.ASSRD AS ASSRD,
            al1.REASSRD AS REASSRD,
            al1.RSC AS RSC,
            al1.ORIG_BRKR AS ORIG_BRKR,
            al1.CAPTIVE AS CAPTIVE,
            al1.BRKR_CONT AS BRKR_CONT,
            CAST(al1.ORIG_BRKR_CONT_CD AS VARCHAR(30)) AS ORIG_BRKR_CONT_CD,
            al1.MSTR_PLCY AS MSTR_PLCY,
            al1.MSTR_PLCY_TYPE AS MSTR_PLCY_TYPE,
            CAST(al1.MSTR_PLCY_MTYPES AS VARCHAR(50)) AS MSTR_PLCY_MTYPES,
            al1.MSTR_PLCY_1 AS MSTR_PLCY_1,
            al1.MSTR_PLCY_TYPE_1 AS MSTR_PLCY_TYPE_1,
            CAST(al1.MSTR_PLCY_MTYPES_1 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_1,
            al1.MSTR_PLCY_2 AS MSTR_PLCY_2,
            al1.MSTR_PLCY_TYPE_2 AS MSTR_PLCY_TYPE_2,
            CAST(al1.MSTR_PLCY_MTYPES_2 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_2,
            al1.MSTR_PLCY_3 AS MSTR_PLCY_3,
            al1.MSTR_PLCY_TYPE_3 AS MSTR_PLCY_TYPE_3,
            CAST(al1.MSTR_PLCY_MTYPES_3 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_3,
            al1.PLCY_SECT_DET AS PLCY_SECT_DET,
            al1.PLCY AS PLCY,
            al1.PLCY_SECT AS PLCY_SECT,
            al1.COV AS COV,
            al1.BRKRGRP AS BRKRGRP,
            al1.BRANCH AS BRANCH,
            al1.PROD_DEPT AS PROD_DEPT,
            al1.ASLOB AS ASLOB,
            al1.NYFTZ AS NYFTZ,
            al1.BRKR AS BRKR,
            al1.SECT AS SECT,
            al1.WRDNG AS WRDNG,
            al1.LOSSADJUSTER AS LOSSADJUSTER,
            al1.SUBJ AS SUBJ,
            al1.PLCY_LOB AS PLCY_LOB,
            al1.PLCY_PUC AS PLCY_PUC,
            al1.PLCY_PROD_GRP AS PLCY_PROD_GRP,
            al1.PLCY_PROD_DEPT AS PLCY_PROD_DEPT,
            al1.PLCY_PROD_SECT AS PLCY_PROD_SECT,
            al1.RISK_LOC_CTRY_PARENT AS RISK_LOC_CTRY_PARENT,
            al1.RISK_LOC_ST_PARENT AS RISK_LOC_ST_PARENT,
            al1.RISK_LOC_REG_PARENT AS RISK_LOC_REG_PARENT
        INTO EDW_PREPROD.dbo.MAP_POLICY_RI_BASE_LLYDS
        FROM EDW_PREPROD.dbo.MAP_POLICY_LLYDS al1
            INNER JOIN EDW_PREPROD.dbo.ATT_INWD_OTWD
                ON al1.INWD_OTWD = att_inwd_otwd.BE_ID
                   AND att_inwd_otwd.END_DATE = '12/31/9999'
        WHERE INWD_OTWD_CD = '2'
              AND al1.END_DATE = '12/31/9999';

        IF EXISTS
        (
            SELECT *
            FROM EDW_PREPROD.dbo.sysobjects
            WHERE name = 'MAP_POLICY_RI_TMP_LLYDS'
        )
            DROP TABLE EDW_PREPROD.dbo.MAP_POLICY_RI_TMP_LLYDS;

        SELECT al1.BE_ID AS BE_ID,
            CONVERT(DATETIME, al1.START_DATE, 120) AS START_DATE,
            CONVERT(DATETIME, al1.END_DATE, 120) AS END_DATE,
            al1.UL AS UL,
            al1.BRCH_GRP AS BRCH_GRP,
            CAST(al2.BE_NAME AS VARCHAR(50)) AS BRCH_GRP_NAME,
            CAST(al2.BRCHGRP_CD AS VARCHAR(30)) AS BRCHGRP_CD,
            al1.HIGHLVL_BRKRGRP AS HIGHLVL_BRKRGRP,
            CAST(al3.BE_NAME AS VARCHAR(50)) AS HIGHLVL_BRKRGRP_NAME,
            CAST(al3.HIGHLVL_BRKRGRP_CD AS VARCHAR(30)) AS HIGHLVL_BRKRGRP_CD,
            al1.SKELETON_RISK_FLG AS SKELETON_RISK_FLG,
            CAST(al4.BE_NAME AS VARCHAR(50)) AS SKELETON_RISK_FLG_NAME,
            CAST(al4.SKELETON_RISK_FLG_CD AS VARCHAR(30)) AS SKELETON_RISK_FLG_CD,
            al1.AUTHORIZED_FLG AS AUTHORIZED_FLG,
            CAST(al5.BE_NAME AS VARCHAR(50)) AS AUTHORIZED_FLG_NAME,
            CAST(al5.AUTHORIZED_FLG_CD AS VARCHAR(30)) AS AUTHORIZED_FLG_CD,
            al1.MASTERCLASS1 AS MASTERCLASS1,
            CAST(al6.BE_NAME AS VARCHAR(50)) AS MASTERCLASS1_NAME,
            CAST(al6.MASTERCLASS1_CD AS VARCHAR(30)) AS MASTERCLASS1_CD,
            al1.RENEW_BUS AS RENEW_BUS,
            CAST(al7.BE_NAME AS VARCHAR(50)) AS RENEW_BUS_NAME,
            CAST(al7.RENEW_BUS_CD AS VARCHAR(30)) AS RENEW_BUS_CD,
            al1.ASSMD_DIRECT AS ASSMD_DIRECT,
            CAST(al8.BE_NAME AS VARCHAR(50)) AS ASSMD_DIRECT_NAME,
            CAST(al8.ASSMD_DIRECT_CD AS VARCHAR(30)) AS ASSMD_DIRECT_CD,
            al1.RISK_LOC_REG AS RISK_LOC_REG,
            CAST(al9.BE_NAME AS VARCHAR(50)) AS RISK_LOC_REG_NAME,
            CAST(al9.RISK_LOC_REG_CD AS VARCHAR(30)) AS RISK_LOC_REG_CD,
            al1.RISK_LOC_CTRY AS RISK_LOC_CTRY,
            CAST(al10.BE_NAME AS VARCHAR(50)) AS RISK_LOC_CTRY_NAME,
            CAST(al10.RISK_LOC_CTRY_CD AS VARCHAR(30)) AS RISK_LOC_CTRY_CD,
            al1.RISK_LOC_ST AS RISK_LOC_ST,
            CAST(al11.BE_NAME AS VARCHAR(50)) AS RISK_LOC_ST_NAME,
            CAST(al11.RISK_LOC_ST_CD AS VARCHAR(30)) AS RISK_LOC_ST_CD,
            al1.GEO_CLASS AS GEO_CLASS,
            CAST(al12.BE_NAME AS VARCHAR(50)) AS GEO_CLASS_NAME,
            CAST(al12.GEO_CLASS_CD AS VARCHAR(30)) AS GEO_CLASS_CD,
            al1.CONST AS CONST,
            CAST(al13.BE_NAME AS VARCHAR(50)) AS CONST_NAME,
            CAST(al13.CONST_CD AS VARCHAR(30)) AS CONST_CD,
            al1.PLCY_INTRNL_STAT AS PLCY_INTRNL_STAT,
            CAST(al14.BE_NAME AS VARCHAR(50)) AS PLCY_INTRNL_STAT_NAME,
            CAST(al14.PLCY_INTRNL_STAT_CD AS VARCHAR(30)) AS PLCY_INTRNL_STAT_CD,
            al1.PLCY_COV_TYPE AS PLCY_COV_TYPE,
            CAST(al15.BE_NAME AS VARCHAR(50)) AS PLCY_COV_TYPE_NAME,
            CAST(al15.PLCY_COV_TYPE_CD AS VARCHAR(30)) AS PLCY_COV_TYPE_CD,
            al1.INWD_OTWD AS INWD_OTWD,
            CAST(al16.BE_NAME AS VARCHAR(50)) AS INWD_OTWD_NAME,
            CAST(al16.INWD_OTWD_CD AS VARCHAR(30)) AS INWD_OTWD_CD,
            al1.PLCY_TYPE AS PLCY_TYPE,
            CAST(al17.BE_NAME AS VARCHAR(50)) AS PLCY_TYPE_NAME,
            CAST(al17.PLCY_TYPE_CD AS VARCHAR(30)) AS PLCY_TYPE_CD,
            al1.NEW_RENEW AS NEW_RENEW,
            CAST(al18.BE_NAME AS VARCHAR(50)) AS NEW_RENEW_NAME,
            CAST(al18.NEW_RENEW_CD AS VARCHAR(30))NEW_RENEW_CD,
            al1.PLCY_FORM AS PLCY_FORM,
            CAST(al19.BE_NAME AS VARCHAR(50)) AS PLCY_FORM_NAME,
            CAST(al19.PLCY_FORM_CD AS VARCHAR(30)) AS PLCY_FORM_CD,
            al1.PLCY_TERM AS PLCY_TERM,
            CAST(al20.BE_NAME AS VARCHAR(50)) AS PLCY_TERM_NAME,
            CAST(al20.PLCY_TERM_CD AS VARCHAR(30)) AS PLCY_TERM_CD,
            al1.PROD AS PROD,
            CAST(al21.BE_NAME AS VARCHAR(50)) AS PROD_NAME,
            CAST(al21.PROD_CD AS VARCHAR(30)) AS PROD_CD,
            al1.CANC_TERM AS CANC_TERM,
            CAST(al22.BE_NAME AS VARCHAR(50)) AS CANC_TERM_NAME,
            CAST(al22.CANC_TERM_CD AS VARCHAR(30)) AS CANC_TERM_CD,
            al1.REASON AS REASON,
            CAST(al23.BE_NAME AS VARCHAR(50)) AS REASON_NAME,
            CAST(al23.REASON_CD AS VARCHAR(30)) AS REASON_CD,
            al1.INST_FREQ AS INST_FREQ,
            CAST(al24.BE_NAME AS VARCHAR(50)) AS INST_FREQ_NAME,
            CAST(al24.INST_FREQ_CD AS VARCHAR(30)) AS INST_FREQ_CD,
            al1.PLCY_STAT AS PLCY_STAT,
            CAST(al25.BE_NAME AS VARCHAR(50)) AS PLCY_STAT_NAME,
            CAST(al25.PLCY_STAT_CD AS VARCHAR(30)) AS PLCY_STAT_CD,
            al1.PLCY_REC_TYPE AS PLCY_REC_TYPE,
            CAST(al26.BE_NAME AS VARCHAR(50)) AS PLCY_REC_TYPE_NAME,
            CAST(al26.PLCY_REC_TYPE_CD AS VARCHAR(30)) AS PLCY_REC_TYPE_CD,
            al1.CTRY_OF_ORIG AS CTRY_OF_ORIG,
            CAST(al27.BE_NAME AS VARCHAR(50)) AS CTRY_OF_ORIG_NAME,
            CAST(al27.CTRY_OF_ORIG_CD AS VARCHAR(30)) AS CTRY_OF_ORIG_CD,
            al1.NBR_OF_INST AS NBR_OF_INST,
            CAST(al28.BE_NAME AS VARCHAR(50)) AS NBR_OF_INST_NAME,
            CAST(al28.NBR_OF_INST_CD AS VARCHAR(30)) AS NBR_OF_INST_CD,
            al1.LOB AS LOB,
            CAST(al29.BE_NAME AS VARCHAR(50)) AS LOB_NAME,
            CAST(al29.LOB_CD AS VARCHAR(30)) AS LOB_CD,
            al1.PUC AS PUC,
            CAST(al30.BE_NAME AS VARCHAR(50)) AS PUC_NAME,
            CAST(al30.PUC_CD AS VARCHAR(30)) AS PUC_CD,
            al1.PROD_GRP AS PROD_GRP,
            CAST(al31.BE_NAME AS VARCHAR(50)) AS PROD_GRP_NAME,
            CAST(al31.PROD_GRP_CD AS VARCHAR(30)) AS PROD_GRP_CD,
            al1.UW AS UW,
            CAST(al32.BE_NAME AS VARCHAR(50)) AS UW_NAME,
            CAST(al32.UW_FIRST_NM AS VARCHAR(30)) AS UW_FIRST_NM,
            CAST(al32.UW_LAST_NM AS VARCHAR(30)) AS UW_LAST_NM,
            CAST(al32.UW_CD AS VARCHAR(30)) AS UW_CD,
            al1.U_A AS U_A,
            CAST(al33.BE_NAME AS VARCHAR(50)) AS U_A_NAME,
            CAST(al33.U_A_FIRST_NM AS VARCHAR(30)) AS U_A_FIRST_NM,
            CAST(al33.U_A_LAST_NM AS VARCHAR(30)) AS U_A_LAST_NM,
            CAST(al33.U_A_CD AS VARCHAR(30)) AS U_A_CD,
            al1.INSRD AS INSRD,
            CAST(al34.BE_NAME AS VARCHAR(50)) AS INSRD_NAME,
            CAST(al34.INSRD_REG AS VARCHAR(50)) AS INSRD_REG,
            CAST(al34.INSRD_CTRY AS VARCHAR(50)) AS INSRD_CTRY,
            CAST(al34.INSRD_ST AS VARCHAR(50)) AS INSRD_ST,
            CAST(al34.INSRD_NAIC AS VARCHAR(50)) AS INSRD_NAIC,
            CAST(al34.INSRD_LEGAL_NM AS VARCHAR(50)) AS INSRD_LEGAL_NM,
            CAST(al34.INSRD_ADDR_NM AS VARCHAR(50)) AS INSRD_ADDR_NM,
            CAST(al34.INSRD_ADDR AS VARCHAR(50)) AS INSRD_ADDR,
            CAST(al34.INSRED_POSTAL_CD AS VARCHAR(30)) AS INSRED_POSTAL_CD,
            CAST(al34.INSRD_FORTUNE_500 AS VARCHAR(30)) AS INSRD_FORTUNE_500,
            CAST(al34.INSRD_MKT_CAP AS VARCHAR(30)) AS INSRD_MKT_CAP,
            CAST(al34.INSRD_ANN_REV AS VARCHAR(30)) AS INSRD_ANN_REV,
            CAST(al34.INSRD_D_AND_B AS VARCHAR(30)) AS INSRD_D_AND_B,
            CAST(al34.INSRD_PHONE_NBR AS VARCHAR(30)) AS INSRD_PHONE_NBR,
            CAST(al34.INSRD_FAX_NBR AS VARCHAR(30)) AS INSRD_FAX_NBR,
            CAST(al34.INSRD_CD AS VARCHAR(30)) AS INSRD_CD,
            CAST(al1.ASSRD AS VARCHAR(50)) AS ASSRD,
            CAST(al35.be_name AS VARCHAR(50)) AS ASSRD_NAME,
            CAST(al35.ASSRD_ADDR_1 AS VARCHAR(50)) AS ASSRD_ADDR_1,
            CAST(al35.ASSRD_ADDR_2 AS VARCHAR(50)) AS ASSRD_ADDR_2,
            CAST(al35.ASSRD_ADDR_3 AS VARCHAR(50)) AS ASSRD_ADDR_3,
            CAST(al35.ASSRD_ADDR_4 AS VARCHAR(50)) AS ASSRD_ADDR_4,
            CAST(al35.ASSRD_ADDR_5 AS VARCHAR(50)) AS ASSRD_ADDR_5,
            CAST(al35.ASSRD_REG AS VARCHAR(50)) AS ASSRD_REG,
            CAST(al35.ASSRD_CTRY AS VARCHAR(50)) AS ASSRD_CTRY,
            CAST(al35.ASSRD_ST AS VARCHAR(50)) AS ASSRD_ST,
            al35.ASSRD_NAIC AS ASSRD_NAIC,
            CAST(al35.ASSRD_LEGAL_NM AS VARCHAR(50)) AS ASSRD_LEGAL_NM,
            CAST(al35.ASSRD_ADDR_NM AS VARCHAR(50)) AS ASSRD_ADDR_NM,
            CAST(al35.ASSRD_ADDR AS VARCHAR(50)) AS ASSRD_ADDR,
            CAST(al35.ASSRD_POSTAL_CD AS VARCHAR(30)) AS ASSRD_POSTAL_CD,
            CAST(al35.ASSRD_FORTUNE_500 AS VARCHAR(30)) AS ASSRD_FORTUNE_500,
            CAST(al35.ASSRD_MKT_CAP AS VARCHAR(30)) AS ASSRD_MKT_CAP,
            CAST(al35.ASSRD_ANN_REV AS VARCHAR(30)) AS ASSRD_ANN_REV,
            CAST(al35.ASSRD_D_AND_B AS VARCHAR(30)) AS ASSRD_D_AND_B,
            CAST(al35.ASSRD_PHONE_NBR AS VARCHAR(30)) AS ASSRD_PHONE_NBR,
            CAST(al35.ASSRD_NFP_FLG AS VARCHAR(30)) AS ASSRD_NFP_FLG,
            CAST(al35.ASSRD_FAX_NBR AS VARCHAR(30)) AS ASSRD_FAX_NBR,
            CAST(al35.assrd_cd AS VARCHAR(30)) AS ASSRD_CD,
            CAST(al35.ASSR_RPII_FLG AS VARCHAR(30)) AS ASSR_RPII_FLG,
            CAST(al35.ASSURED_TOTAL_REVENUE AS VARCHAR(30)) AS ASSURED_TOTAL_REVENUE,
            CAST(al35.ASSURED_GENERAL_2 AS VARCHAR(50)) AS ASSURED_GENERAL_2,
            CAST(al35.ASSURED_GENERAL_1 AS VARCHAR(50)) AS ASSURED_GENERAL_1,
            al1.REASSRD AS REASSRD,
            CAST(al36.BE_NAME AS VARCHAR(50)) AS REASSRD_NAME,
            CAST(al36.REASSRD_REG AS VARCHAR(50)) AS REASSRD_REG,
            CAST(al36.REASSRD_CTRY AS VARCHAR(50)) AS REASSRD_CTRY,
            CAST(al36.REASSRD_ST AS VARCHAR(50)) AS REASSRD_ST,
            al36.REASSRD_NAIC AS REASSRD_NAIC,
            CAST(al36.REASSRD_LEGAL_NM AS VARCHAR(50)) AS REASSRD_LEGAL_NM,
            CAST(al36.REASSRD_ADDR_NM AS VARCHAR(50)) AS REASSRD_ADDR_NM,
            CAST(al36.REASSRD_ADDR AS VARCHAR(50)) AS REASSRD_ADDR,
            CAST(al36.REASSRD_POSTAL_CD AS VARCHAR(50)) AS REASSRD_POSTAL_CD,
            CAST(al36.REASSRD_FORTUNE_500 AS VARCHAR(50)) AS REASSRD_FORTUNE_500,
            CAST(al36.REASSRD_MKT_CAP AS VARCHAR(50)) AS REASSRD_MKT_CAP,
            CAST(al36.REASSRD_ANN_REV AS VARCHAR(50)) AS REASSRD_ANN_REV,
            CAST(al36.REASSRD_D_AND_B AS VARCHAR(50)) AS REASSRD_D_AND_B,
            CAST(al36.REASSRD_PHONE_NBR AS VARCHAR(50)) AS REASSRD_PHONE_NBR,
            CAST(al36.REASSRD_FAX_NBR AS VARCHAR(50)) AS REASSRD_FAX_NBR,
            CAST(al36.REASSRD_NFP_FLG AS VARCHAR(50)) AS REASSRD_NFP_FLG,
            CAST(al36.REASSRD_CODE AS VARCHAR(30)) AS REASSRD_CODE,
            CAST(al36.REASSURED_RPII_FLAG AS VARCHAR(30)) AS REASSURED_RPII_FLAG,
            CAST(al36.REASSURED_GENERAL_1 AS VARCHAR(50)) AS REASSURED_GENERAL_1,
            CAST(al36.REASSURED_GENERAL_2 AS VARCHAR(50)) AS REASSURED_GENERAL_2,
            CAST(al36.REASSURED_TOTAL_REVENUE AS VARCHAR(30)) AS REASSURED_TOTAL_REVENUE,
            al1.RSC AS RSC,
            CAST(al37.BE_NAME AS VARCHAR(50)) AS RSC_NAME,
            CAST(al37.RSC_REG AS VARCHAR(50)) AS RSC_REG,
            CAST(al37.RSC_OTRY AS VARCHAR(50)) AS RSC_OTRY,
            CAST(al37.RSC_ST AS VARCHAR(50)) AS RSC_ST,
            al37.RSC_NAIC AS RSC_NAIC,
            CAST(al37.RSC_LEGAL_NM AS VARCHAR(50)) AS RSC_LEGAL_NM,
            CAST(al37.RSC_ADDR_NM AS VARCHAR(50)) AS RSC_ADDR_NM,
            CAST(al37.RSC_ADDR AS VARCHAR(50)) AS RSC_ADDR,
            CAST(al37.RSC_POSTAL_CD AS VARCHAR(30)) AS RSC_POSTAL_CD,
            CAST(al37.RSC__FORTUNE_500 AS VARCHAR(30)) AS RSC__FORTUNE_500,
            CAST(al37.RSC_MKT_CAP AS VARCHAR(30)) AS RSC_MKT_CAP,
            CAST(al37.RSC_ANN_REV AS VARCHAR(30)) AS RSC_ANN_REV,
            CAST(al37.RSC_D_AND_B AS VARCHAR(30)) AS RSC_D_AND_B,
            CAST(al37.RSC_PHONE_NBR AS VARCHAR(30)) AS RSC_PHONE_NBR,
            CAST(al37.RSC_FAX_NBR AS VARCHAR(30)) AS RSC_FAX_NBR,
            CAST(al37.RSC_CD AS VARCHAR(30)) AS RSC_CD,
            al1.ORIG_BRKR AS ORIG_BRKR,
            CAST(al38.BE_NAME AS VARCHAR(50)) AS ORIG_BRKR_NAME,
            CAST(al38.ORIG_BRKR_ADDR_1 AS VARCHAR(50)) AS ORIG_BRKR_ADDR_1,
            CAST(al38.ORIG_BRKR_ADDR_2 AS VARCHAR(50)) AS ORIG_BRKR_ADDR_2,
            CAST(al38.ORIG_BRKR_CITY AS VARCHAR(50)) AS ORIG_BRKR_CITY,
            CAST(al38.ORIG_BRKR_POSTAL_CD AS VARCHAR(30)) AS ORIG_BRKR_POSTAL_CD,
            CAST(al38.ORIG_BRKR_CTRY AS VARCHAR(30)) AS ORIG_BRKR_CTRY,
            CAST(al38.ORIG_BRKR_PHONE_NBR AS VARCHAR(30)) AS ORIG_BRKR_PHONE_NBR,
            CAST(al38.ORIG_BRKR_FAX_NBR AS VARCHAR(30)) AS ORIG_BRKR_FAX_NBR,
            CAST(al38.ORIG_BRKR_CD AS VARCHAR(30)) AS ORIG_BRKR_CD,
            al1.CAPTIVE AS CAPTIVE,
            CAST(al39.BE_NAME AS VARCHAR(50)) AS CAPTIVE_NAME,
            CAST(al39.CAPTIVE_STREET_1 AS VARCHAR(50)) AS CAPTIVE_STREET_1,
            CAST(al39.CAPTIVE_STREET_2 AS VARCHAR(50)) AS CAPTIVE_STREET_2,
            CAST(al39.CAPTIVE_CITY AS VARCHAR(30)) AS CAPTIVE_CITY,
            CAST(al39.CAPTIVE_ST AS VARCHAR(50)) AS CAPTIVE_ST,
            CAST(al39.CAPTIVE_POSTAL_CD AS VARCHAR(30)) AS CAPTIVE_POSTAL_CD,
            CAST(al39.CAPTIVE_CTRY AS VARCHAR(50)) AS CAPTIVE_CTRY,
            CAST(al39.CAPTIVE_CD AS VARCHAR(30)) AS CAPTIVE_CD,
            al1.BRKR_CONT AS BRKR_CONT,
            CAST(al40.BE_NAME AS VARCHAR(50)) AS BRKR_CONT_NAME,
            CAST(al40.BRKR_CONT_COMP_CD AS VARCHAR(30)) AS BRKR_CONT_COMP_CD,
            CAST(al40.BRKR_CONT_COMP_NM AS VARCHAR(50)) AS BRKR_CONT_COMP_NM,
            CAST(al40.BRKR_CONT_CD AS VARCHAR(30)) AS BRKR_CONT_CD,
            CAST(al1.ORIG_BRKR_CONT_CD AS VARCHAR(30)) AS ORIG_BRKR_CONT_CD,
            al1.MSTR_PLCY AS MSTR_PLCY,
            CAST(al41.BE_NAME AS VARCHAR(50)) AS MSTR_PLCY_NAME,
            CAST(al41.MSTR_PLCY_CD AS VARCHAR(50)) AS MSTR_PLCY_CD,
            al1.MSTR_PLCY_TYPE AS MSTR_PLCY_TYPE,
            CAST(al1.MSTR_PLCY_MTYPES AS VARCHAR(50)) AS MSTR_PLCY_MTYPES,
            al1.MSTR_PLCY_1 AS MSTR_PLCY_1,
            CAST(al42.BE_NAME AS VARCHAR(50)) AS MSTR_PLCY_NAME_1,
            CAST(al42.MSTR_PLCY_CD AS VARCHAR(30)) AS MSTR_PLCY_CD_1,
            al1.MSTR_PLCY_TYPE_1 AS MSTR_PLCY_TYPE_1,
            CAST(al1.MSTR_PLCY_MTYPES_1 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_1,
            al1.MSTR_PLCY_2 AS MSTR_PLCY_2,
            CAST(al43.BE_NAME AS VARCHAR(50)) AS MSTR_PLCY_NAME_2,
            CAST(al43.MSTR_PLCY_CD AS VARCHAR(30)) AS MSTR_PLCY_CD_2,
            al1.MSTR_PLCY_TYPE_2 AS MSTR_PLCY_TYPE_2,
            CAST(al1.MSTR_PLCY_MTYPES_2 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_2,
            al1.MSTR_PLCY_3 AS MSTR_PLCY_3,
            CAST(al44.BE_NAME AS VARCHAR(50)) AS MSTR_PLCY_NAME_3,
            CAST(al44.MSTR_PLCY_CD AS VARCHAR(30)) AS MSTR_PLCY_CD_3,
            al1.MSTR_PLCY_TYPE_3 AS MSTR_PLCY_TYPE_3,
            CAST(al1.MSTR_PLCY_MTYPES_3 AS VARCHAR(50)) AS MSTR_PLCY_MTYPES_3,
            al1.PLCY_SECT_DET AS PLCY_SECT_DET,
            al1.PLCY AS PLCY,
            CAST(al45.BE_NAME AS VARCHAR(50)) AS PLCY_NAME,
            CAST(al45.PLCY_ENDRSMNT_NUM AS VARCHAR(50)) AS PLCY_ENDRSMNT_NUM,
            CAST(al45.PLCY_NBR AS VARCHAR(75)) AS PLCY_NBR,
            CAST(al45.PLCY_RENEW_OF AS VARCHAR(30)) AS PLCY_RENEW_OF,
            CONVERT(DATETIME, al45.LAST_UPDT_DT, 120) AS LAST_UPDT_DT,
            CAST(al45.AWAC_PCT_SHARE AS VARCHAR(50)) AS AWAC_PCT_SHARE,
            CAST(al45.COMM_P_1 AS VARCHAR(50)) AS COMM_P_1,
            CONVERT(DATETIME, al45.INCEPT__1, 120) AS INCEPT__1,
            CONVERT(DATETIME, al45.EXP__1, 120) AS EXP__1,
            CONVERT(DATETIME, al45.WRTTN_DT, 120) AS WRTTN_DT,
            CONVERT(DATETIME, al45.RECVD_DT, 120) AS RECVD_DT,
            CONVERT(DATETIME, al45.BOUND_DT, 120) AS BOUND_DT,
            CONVERT(DATETIME, al45.QUOTE_DT, 120) AS QUOTE_DT,
            CONVERT(DATETIME, al45.PENDLIT_DT, 120) AS PENDLIT_DT,
            CAST(al45.PLCY_CD AS VARCHAR(50)) AS PLCY_CD,
            CAST(al45.UW__1 AS VARCHAR(50)) AS UW__1,
            CAST(al45.PLCY_ADMITTED_FLAG AS VARCHAR(30)) AS PLCY_ADMITTED_FLAG,
            al1.PLCY_SECT AS PLCY_SECT,
            CAST(al46.BE_NAME AS VARCHAR(50)) AS PLCY_SECT_NAME,
            CAST(al46.SECT_STAT AS VARCHAR(50)) AS SECT_STAT,
            CAST(al46.SECT_TYPE AS VARCHAR(50)) AS SECT_TYPE,
            CAST(al46.PLCY_SECT_CD AS VARCHAR(30)) AS PLCY_SECT_CD,
            al1.COV AS COV,
            al1.BRKRGRP AS BRKRGRP,
            CAST(al47.BE_NAME AS VARCHAR(50)) AS BRKRGRP_NAME,
            CAST(al47.BRKRGRP_CD AS VARCHAR(30)) AS BRKRGRP_CD,
            al1.BRANCH AS BRANCH,
            CAST(al48.BE_NAME AS VARCHAR(50)) AS BRANCH_NAME,
            CAST(al48.BRANCH_CD AS VARCHAR(30)) AS BRANCH_CD,
            al1.PROD_DEPT AS PROD_DEPT,
            CAST(al49.BE_NAME AS VARCHAR(50)) AS PROD_DEPT_NAME,
            CAST(al49.PROD_DEPT_CD AS VARCHAR(30)) AS PROD_DEPT_CD,
            al1.ASLOB AS ASLOB,
            CAST(al50.BE_NAME AS VARCHAR(50)) AS ASLOB_NAME,
            CAST(al50.ASLOB_CODE AS VARCHAR(30)) AS ASLOB_CODE,
            al1.NYFTZ AS NYFTZ,
            al1.BRKR AS BRKR,
            CAST(al51.BE_NAME AS VARCHAR(50)) AS BRKR_NAME,
            CAST(al51.BRKR_ADDR_LN_5 AS VARCHAR(50)) AS BRKR_ADDR_LN_5,
            CAST(al51.BRKR_ADDR_LN_1 AS VARCHAR(50)) AS BRKR_ADDR_LN_1,
            CAST(al51.BRKR_RPII_FLG AS VARCHAR(30)) AS BRKR_RPII_FLG,
            CAST(al51.BRKR_ADDR_LN_2 AS VARCHAR(50)) AS BRKR_ADDR_LN_2,
            CAST(al51.BRKR_ADDR_LN_3 AS VARCHAR(50)) AS BRKR_ADDR_LN_3,
            CAST(al51.BRKR_ADDR_LN_4 AS VARCHAR(50)) AS BRKR_ADDR_LN_4,
            CAST(al51.BRKR_REG AS VARCHAR(50)) AS BRKR_REG,
            CAST(al51.BRKR_CTRY AS VARCHAR(50)) AS BRKR_CTRY,
            CAST(al51.BRKR_LEGAL_NM AS VARCHAR(50)) AS BRKR_LEGAL_NM,
            CAST(al51.BRKR_ADDR AS VARCHAR(50)) AS BRKR_ADDR,
            CAST(al51.BRKR_POSTAL_CD AS VARCHAR(50)) AS BRKR_POSTAL_CD,
            CAST(al51.BRKR_PHONE_NBR AS VARCHAR(50)) AS BRKR_PHONE_NBR,
            CAST(al51.BRKR_FAX_NBR AS VARCHAR(50)) AS BRKR_FAX_NBR,
            CAST(al51.BRKR_FORTUNE_500 AS VARCHAR(50)) AS BRKR_FORTUNE_500,
            CAST(al51.BRKR_MKT_CAP AS VARCHAR(50)) AS BRKR_MKT_CAP,
            CAST(al51.BRKR_ANN_REV AS VARCHAR(50)) AS BRKR_ANN_REV,
            CAST(al51.BRKR_D_AND_B AS VARCHAR(50)) AS BRKR_D_AND_B,
            CAST(al51.BRKR_ST AS VARCHAR(50)) AS BRKR_ST,
            CAST(al51.BRKR_ADDR_NM AS VARCHAR(50)) AS BRKR_ADDR_NM,
            CAST(al51.BRKR_CD AS VARCHAR(30)) AS BRKR_CD,
            al51.BRKR_NAIC AS BRKR_NAIC,
            CAST(al51.BROKER_GENERAL_1 AS VARCHAR(50)) AS BROKER_GENERAL_1,
            CAST(al51.BROKER_GENERAL_2 AS VARCHAR(50)) AS BROKER_GENERAL_2,
            CAST(al51.BROKER_TOTAL_REVENUE AS VARCHAR(50)) AS BROKER_TOTAL_REVENUE,
            al1.SECT AS SECT,
            CAST(al52.BE_NAME AS VARCHAR(50)) AS SECT_NAME,
            CAST(al52.SECT_CD AS VARCHAR(30)) AS SECT_CD,
            al1.WRDNG AS WRDNG,
            al1.LOSSADJUSTER AS LOSSADJUSTER,
            al1.SUBJ AS SUBJ,
            al1.PLCY_LOB AS PLCY_LOB,
            CAST(al53.BE_NAME AS VARCHAR(50)) AS PLCY_LOB_NAME,
            CAST(al53.PLCY_LOB_CD AS VARCHAR(30)) AS PLCY_LOB_CD,
            al1.PLCY_PUC AS PLCY_PUC,
            CAST(al54.BE_NAME AS VARCHAR(50)) AS PLCY_PUC_NAME,
            CAST(al54.PLCY_PUC_CD AS VARCHAR(30)) AS PLCY_PUC_CD,
            al1.PLCY_PROD_GRP AS PLCY_PROD_GRP,
            CAST(al55.BE_NAME AS VARCHAR(50)) AS PLCY_PROD_GRP_NAME,
            CAST(al55.PLCY_PROD_GRP_CD AS VARCHAR(30)) AS PLCY_PROD_GRP_CD,
            al1.PLCY_PROD_DEPT AS PLCY_PROD_DEPT,
            CAST(al56.BE_NAME AS VARCHAR(50)) AS PLCY_PROD_DEPT_NAME,
            CAST(al56.PLCY_PROD_DEPT_CD AS VARCHAR(30)) AS PLCY_PROD_DEPT_CD,
            al1.PLCY_PROD_SECT AS PLCY_PROD_SECT,
            CAST(al57.BE_NAME AS VARCHAR(50)) AS PLCY_PROD_SECT_NAME,
            CAST(al57.PLCY_PROD_SECT_CD AS VARCHAR(30)) AS PLCY_PROD_SECT_CD,
            al1.RISK_LOC_CTRY_PARENT AS RISK_LOC_CTRY_PARENT,
            al1.RISK_LOC_ST_PARENT AS RISK_LOC_ST_PARENT,
            al1.RISK_LOC_REG_PARENT AS RISK_LOC_REG_PARENT,
            al51.BROKER_EMAIL AS BROKER_EMAIL
        INTO EDW_PREPROD.dbo.MAP_POLICY_RI_TMP_LLYDS
        FROM EDW_PREPROD.dbo.MAP_POLICY_RI_BASE_LLYDS al1
            INNER JOIN EDW_PREPROD.dbo.ATT_BRCH_GRP al2
                ON al1.BRCH_GRP = al2.BE_ID
                   AND (al2.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_HIGHLVL_BRKRGRP al3
                ON al1.HIGHLVL_BRKRGRP = al3.BE_ID
                   AND (al3.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_SKELETON_RISK_FLG al4
                ON al1.SKELETON_RISK_FLG = al4.BE_ID
                   AND (al4.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_AUTHORIZED_FLG al5
                ON al1.AUTHORIZED_FLG = al5.BE_ID
                   AND (al5.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_MASTERCLASS1 al6
                ON al1.MASTERCLASS1 = al6.BE_ID
                   AND (al6.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_RENEW_BUS al7
                ON al1.RENEW_BUS = al7.BE_ID
                   AND (al7.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_ASSMD_DIRECT al8
                ON al1.ASSMD_DIRECT = al8.BE_ID
                   AND (al8.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_REG al9
                ON al1.RISK_LOC_REG = al9.BE_ID
                   AND (al9.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY al10
                ON al1.RISK_LOC_CTRY = al10.BE_ID
                   AND (al10.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST al11
                ON al1.RISK_LOC_ST = al11.BE_ID
                   AND (al11.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_GEO_CLASS al12
                ON al1.GEO_CLASS = al12.BE_ID
                   AND (al12.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_CONST al13
                ON al1.CONST = al13.BE_ID
                   AND (al13.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_INTRNL_STAT al14
                ON al1.PLCY_INTRNL_STAT = al14.BE_ID
                   AND (al14.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_COV_TYPE al15
                ON al1.PLCY_COV_TYPE = al15.BE_ID
                   AND (al15.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_INWD_OTWD al16
                ON al1.INWD_OTWD = al16.BE_ID
                   AND (al16.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_TYPE al17
                ON al1.PLCY_TYPE = al17.BE_ID
                   AND (al17.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_NEW_RENEW al18
                ON al1.NEW_RENEW = al18.BE_ID
                   AND (al18.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_FORM al19
                ON al1.PLCY_FORM = al19.BE_ID
                   AND (al19.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_TERM al20
                ON al1.PLCY_TERM = al20.BE_ID
                   AND (al20.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PROD al21
                ON al1.PROD = al21.BE_ID
                   AND (al21.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_CANC_TERM al22
                ON al1.CANC_TERM = al22.BE_ID
                   AND (al22.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_REASON al23
                ON al1.REASON = al23.BE_ID
                   AND (al23.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_INST_FREQ al24
                ON al1.INST_FREQ = al24.BE_ID
                   AND (al24.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_STAT al25
                ON al1.PLCY_STAT = al25.BE_ID
                   AND (al25.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_REC_TYPE al26
                ON al1.PLCY_REC_TYPE = al26.BE_ID
                   AND (al26.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_CTRY_OF_ORIG al27
                ON al1.CTRY_OF_ORIG = al27.BE_ID
                   AND (al27.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_NBR_OF_INST al28
                ON al1.NBR_OF_INST = al28.BE_ID
                   AND (al28.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_LOB al29
                ON al1.LOB = al29.BE_ID
                   AND (al29.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PUC al30
                ON al1.PUC = al30.BE_ID
                   AND (al30.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PROD_GRP al31
                ON al1.PROD_GRP = al31.BE_ID
                   AND (al31.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_UW al32
                ON al1.UW = al32.BE_ID
                   AND (al32.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_U_A al33
                ON al1.U_A = al33.BE_ID
                   AND (al33.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_INSRD al34
                ON al1.INSRD = al34.BE_ID
                   AND (al34.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.cognos.att_assrd al35
                ON al1.ASSRD = al35.old_be_id
                   AND (al35.end_date = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_REASSRD al36
                ON al1.REASSRD = al36.BE_ID
                   AND (al36.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_RSC al37
                ON al1.RSC = al37.BE_ID
                   AND (al37.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_ORIG_BRKR al38
                ON al1.ORIG_BRKR = al38.BE_ID
                   AND (al38.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_CAPTIVE al39
                ON al1.CAPTIVE = al39.BE_ID
                   AND (al39.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT al40
                ON al1.BRKR_CONT = al40.BE_ID
                   AND (al40.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS al41
                ON al1.MSTR_PLCY = al41.BE_ID
                   AND (al41.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS al42
                ON al1.MSTR_PLCY_1 = al42.BE_ID
                   AND (al42.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS al43
                ON al1.MSTR_PLCY_2 = al43.BE_ID
                   AND (al43.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS al44
                ON al1.MSTR_PLCY_3 = al44.BE_ID
                   AND (al44.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_LLYDS al45
                ON al1.PLCY = al45.BE_ID
                   AND (al45.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_LLYDS al46
                ON al1.PLCY_SECT = al46.BE_ID
                   AND (al46.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_BRKRGRP al47
                ON al1.BRKRGRP = al47.BE_ID
                   AND (al47.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_BRANCH al48
                ON al1.BRANCH = al48.BE_ID
                   AND (al48.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PROD_DEPT al49
                ON al1.PROD_DEPT = al49.BE_ID
                   AND (al49.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_ASLOB al50
                ON al1.ASLOB = al50.BE_ID
                   AND (al50.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_BRKR al51
                ON al1.BRKR = al51.BE_ID
                   AND (al51.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_SECT al52
                ON al1.SECT = al52.BE_ID
                   AND (al52.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_LOB al53
                ON al1.PLCY_LOB = al53.BE_ID
                   AND (al53.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PUC al54
                ON al1.PLCY_PUC = al54.BE_ID
                   AND (al54.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PROD_GRP al55
                ON al1.PLCY_PROD_GRP = al55.BE_ID
                   AND (al55.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT al56
                ON al1.PLCY_PROD_DEPT = al56.BE_ID
                   AND (al56.END_DATE = '12/31/9999')
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PROD_SECT al57
                ON al1.PLCY_PROD_SECT = al57.BE_ID
                   AND (al57.END_DATE = '12/31/9999');

        IF EXISTS
        (
            SELECT *
            FROM EDW_PREPROD.dbo.sysobjects
            WHERE name = 'MAP_POLICY_RI_LLYDS'
        )
            DROP TABLE EDW_PREPROD.dbo.MAP_POLICY_RI_LLYDS;

        IF EXISTS
        (
            SELECT *
            FROM EDW_PREPROD.dbo.sysobjects
            WHERE name = 'MAP_POLICY_RI_TMP_LLYDS'
        )
           AND NOT EXISTS
        (
            SELECT *
            FROM EDW_PREPROD.dbo.sysobjects
            WHERE name = 'MAP_POLICY_RI_LLYDS'
        )
            EXEC EDW_PREPROD.dbo.sp_rename 'MAP_POLICY_RI_TMP_LLYDS',
                'MAP_POLICY_RI_LLYDS';


        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;



