-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Clm_Claims_Master


CREATE PROC SSIS.usp_LLYDS_Clm_Claims_Master
AS

--EXEC SRC_LLOYDS_DB.SSIS.usp_LLYDS_Clm_Claims_Master

    /*****************************************************************************
  **   Name:  ssis.usp_LLYDS_Clm_Claims_Master
  **   Desc:     Refreshes table data from source
  **   Tables:  EDW_PREPROD.dbo.MAP_CLM_LLYDS
  **              EDW_PREPROD.dbo.MAP_CLM_EDW 
  **
  **    Date:			Author:             Description:
  **    ----------    ------------        ---------------------------------------
  **    17Jan2012    Suzanne Hirbour       alter proc/correct actn cd mapping
  **
  **
  **    06/23/2015  Robert Mc Gonigle  Removed code that was being duplicated in
  **                                   edw_preprod.dbo.usp_lloyds_post_build
  **                                   AccuRev 1502, INC0214564, CCB #5229.
  **    05/22/2017  Robert Mc Gonigle  Use Fineos Action Name and Claim Handler
  **                                   when no Openbox values are available.
  **                                   AccuRev 3551, SD-1278, CCB #5229.
  **    07/05/2017  Robert Mc Gonigle  Simplify Fineos code block.
  **                                   Unneccessary JOINs were preventing data from showing up.
  **                                   AccuRev 3707, SD-5682, CCB #8855.  
  ******************************************************************************/

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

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

    IF NOT EXISTS
    (
        SELECT etl_controller_key
        FROM ETL.dbo.etl_controller
        WHERE process_name = @vs_process_name
    )
    BEGIN

        SET @vs_user_message = 'Error: Initial logging failed ' + @vs_process_name + '.  Process was halted.';

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/


        SET @vn_error_severity = 1;
        SET @vn_error_state = 10;
        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);
    END;

    ELSE

    BEGIN


        BEGIN TRY

            BEGIN TRANSACTION;



            TRUNCATE TABLE EDW_PREPROD.dbo.MAP_CLM_LLYDS;


            /*
alter table EDW_PREPROD.dbo.MAP_CLM_LLYDS
alter column ACTN varchar(50)

alter table EDW_PREPROD.dbo.MAP_CLM_LLYDS
alter column ACTN_CD varchar(50)

alter table EDW_PREPROD.dbo.MAP_CLM_LLYDS
alter column ACTN_NAME varchar(50)
*/


            INSERT INTO EDW_PREPROD.dbo.MAP_CLM_LLYDS
            SELECT CLS.SECT_CD AS BE_ID,
                '01/01/2008' AS START_DATE,
                '12/31/9999' AS END_DATE,
                '7203434' AS AUTH_BY,           -- [EDW_PREPROD].[dbo].[ATT_AUTH_BY].AUTHORIZED_BY_CODE = '-9999'
                'Uncoded' AS AUTH_BY_NAME,
                '-9999' AS AUTHORIZED_BY_CODE,
                '7113054' AS CLM_TYP,           -- [EDW_PREPROD].[dbo].[ATT_CLM_TYP].CLM_TYPE_CD = '-9999'
                'Claim' AS CLM_TYP_NAME,
                '-9999' AS CLM_TYPE_CD,
                CLMSTAT.BE_ID AS CLM_STAT,
                COALESCE(NULLIF(CLMSTAT.BE_NAME, ''), 'Uncoded') AS CLM_STAT_NAME,
                COALESCE(NULLIF(CLMSTAT.CLM_STATUS_CD, ''), '-9999') AS CLM_STATUS_CD,
                '7152439' AS DT_LOSS_QUAL,      -- [EDW_PREPROD].[dbo].[ATT_DT_LOSS_QUAL].DT_LOSS_QUAL_CD = '-9999'
                'Uncoded' AS DT_LOSS_QUAL_NAME,
                '-9999' AS DT_LOSS_QUAL_CD,
                LOSSCAUSE.BE_ID AS LOSS_CAUSE,
                COALESCE(NULLIF(LOSSCAUSE.BE_NAME, ''), 'Uncoded') AS LOSS_CAUSE_NAME,
                COALESCE(NULLIF(LOSSCAUSE.LOSS_CAUSE_CD, ''), '-9999') AS LOSS_CAUSE_CD,
                ORGBRCH.BE_ID AS ORIGIN_BRCH,
                COALESCE(NULLIF(ORGBRCH.BE_NAME, ''), 'Uncoded') AS ORIGIN_BRCH_NAME,
                COALESCE(NULLIF(ORGBRCH.ORIGIN_BRCH_CD, ''), '-9999') AS ORIGIN_BRCH_CD,
                '7203014' AS SBRGTN,            -- [EDW_PREPROD].[dbo].[ATT_SBRGTN].SBRGTN_CD = '-9999'
                'Uncoded' AS SBRGTN_NAME,
                '-9999' AS SBRGTN_CD,
                '7152469' AS DNL_RSN,
                'Uncoded' AS DNL_RSN_NAME,
                '-9999' AS DNL_RSN_CD,
                COALESCE(NULLIF(edwactn.BE_ID, ''), '-9999') AS ACTN,
                CASE
                    WHEN edwactn.BE_NAME IS NOT NULL THEN
                        CASE
                            WHEN edwactn.BE_NAME = 'Uncoded' -- if uncoded, try to get a value from fineos
                THEN
                                CASE
                                    WHEN fineos.[Action] IS NULL THEN
                                        'Uncoded'
                                    WHEN fineos.[Action] IS NOT NULL THEN
                                        CASE
                                            WHEN fineos.[Action] = 'B - Not Reached Limit' THEN
                                                'Not Reached Limit'
                                            WHEN fineos.[Action] = 'C - Unlikely Exposure' THEN
                                                'Unlikely Exposure'
                                            WHEN fineos.[Action] = 'D - Potential Exposure' THEN
                                                'Potential Exposure'
                                            WHEN fineos.[Action] = 'R - Case Reserved' THEN
                                                'Case Reserved'
                                            ELSE
                                                'Uncoded'
                                        END
                                END
                            ELSE
                                edwactn.BE_NAME
                        END
                    ELSE
                        'Uncoded'
                END AS ACTN_NAME,
                CASE
                    WHEN CL.ACTN_CD IS NOT NULL THEN
                        CASE
                            WHEN CL.ACTN_CD = '-9999' THEN
                                CASE
                                    WHEN fineos.[Action] IS NULL THEN
                                        '-9999'
                                    WHEN fineos.[Action] IS NOT NULL THEN
                                        CASE
                                            WHEN fineos.[Action] = 'B - Not Reached Limit' THEN
                                                'CSB'
                                            WHEN fineos.[Action] = 'C - Unlikely Exposure' THEN
                                                'CSC'
                                            WHEN fineos.[Action] = 'D - Potential Exposure' THEN
                                                'CSD'
                                            WHEN fineos.[Action] = 'R - Case Reserved' THEN
                                                'CSR'
                                            ELSE
                                                '-9999'
                                        END
                                END
                            ELSE
                                CL.ACTN_CD
                        END
                    ELSE
                        '-9999'
                END AS ACTN_CD,
                '7155654' AS INTGRTD_OCC,       -- [EDW_PREPROD].[dbo].[ATT_INTGRTD_OCC].INTGRTD_OCC_CD = '-9999'
                'Uncoded' AS INTGRTD_OCC_NAME,
                '-9999' AS INTGRTD_OCC_CD,
                '7153124' AS FRST_MVMT_LST_MVD, -- [EDW_PREPROD].[dbo].[ATT_FRST_MVMT_LST_MVD].FRST_MVMT_LST_MVD_CD = '-9999'
                'Uncoded' AS FRST_MVMT_LST_MVD_NAME,
                '-9999' AS FRST_MVMT_LST_MVD_CD,
                LA.BE_ID AS LOSS_AREA,
                COALESCE(NULLIF(CL.LOSS_AREA_DESC COLLATE DATABASE_DEFAULT, ''), 'Uncoded') AS LOSS_AREA_NAME,
                COALESCE(NULLIF(LA.LOSS_AREA_CD, ''), '-9999') AS LOSS_AREA_CD,
                '7160714' AS NRTV_GRP,          -- [EDW_PREPROD].[dbo].[ATT_NRTV_GRP].NRTV_GRP_CD = '-9999'
                'Uncoded' AS NRTV_GRP_NAME,
                '-9999' AS NRTV_GRP_CD,
                'Uncoded' AS DOC_PATH,
                '7159114' AS LOSS_ANAL2,        -- [EDW_PREPROD].[dbo].[ATT_LOSS_ANAL2].LOSS_ANAL2_CD = '-9999'
                'Uncoded' AS LOSS_ANAL2_NAME,
                '-9999' AS LOSS_ANAL2_CD,
                '7159144' AS LOSS_ANAL3,        -- [EDW_PREPROD].[dbo].[ATT_LOSS_ANAL3].LOSS_ANAL3_CD = '-9999'
                'Uncoded' AS LOSS_ANAL3_NAME,
                '-9999' AS LOSS_ANAL3_CD,
                '7159164' AS LOSS_ANAL4,        -- [EDW_PREPROD].[dbo].[ATT_LOSS_ANAL4].LOSS_ANAL4_CD = '-9999'
                'Uncoded' AS LOSS_ANAL4_NAME,
                '-9999' AS LOSS_ANAL4_CD,
                LVL1.BE_ID AS LVL1_CAT,
                COALESCE(NULLIF(LVL1.BE_NAME, ''), 'Uncoded') AS LVL1_CAT_NAME,
                COALESCE(NULLIF(LVL1.LVL1_CAT_CD, ''), '-9999') AS LVL1_CAT_CD,
                COALESCE(NULLIF(LVL1.LVL1_CAT_QUAL, ''), 'Uncoded') AS LVL1_CAT_QUAL,
                LVL2.BE_ID AS LVL2_CAT,
                COALESCE(NULLIF(LVL2.BE_NAME, ''), 'Uncoded') AS LVL2_CAT_NAME,
                COALESCE(NULLIF(LVL2.LVL2_CAT_CD, ''), '-9999') AS LVL2_CAT_CD,
                COALESCE(NULLIF(LVL2.LVL2_CAT_QUAL, ''), 'Uncoded') AS LVL2_CAT_QUAL,
                LVL3.BE_ID AS LVL3_CAT,
                COALESCE(NULLIF(LVL3.BE_NAME, ''), 'Uncoded') AS LVL3_CAT_NAME,
                COALESCE(NULLIF(LVL3.LVL3_CAT_CD, ''), '-9999') AS LVL3_CAT_CD,
                COALESCE(NULLIF(LVL3.LVL3_CAT_QUAL, ''), 'Uncoded') AS LVL3_CAT_QUAL,
                HNDLR.BE_ID AS CLM_HNDLR,
                CASE
                    WHEN HNDLR.BE_NAME IS NOT NULL THEN
                        CASE
                            WHEN HNDLR.BE_NAME = 'Uncoded' -- if uncoded, try to get a value from fineos
                THEN
                                CASE
                                    WHEN fineos.[Claim Handler] IS NULL THEN
                                        'Uncoded' COLLATE DATABASE_DEFAULT
                                    ELSE
                                        fineos.[Claim Handler]
                                END
                        END
                    ELSE
                        HNDLR.BE_NAME
                END AS CLM_HNDLR_NAME,
                COALESCE(NULLIF(HNDLR.CLM_HNDLR_CD, ''), '-9999') AS CLM_HNDLR_CD,
                                                --	fineos.[Claim Handler]	

                '7202794' AS SCND_MVMT_LST_MVD, -- [EDW_PREPROD].[dbo].[ATT_SCND_MVMT_LST_MVD].SCND_MVMT_LST_MVD_CD = '-9999'
                'Uncoded' AS SCND_MVMT_LST_MVD_NAME,
                '-9999' AS SCND_MVMT_LST_MVD_CD,
                '7203044' AS THRD_MVMT_LST_MVD, --[EDW_PREPROD].[dbo].[ATT_THRD_MVMT_LST_MVD].THRD_MVMT_LST_MVD_CD = '-9999'
                'Uncoded' AS THRD_MVMT_LST_MVD_NAME,
                '-9999' AS THRD_MVMT_LST_MVD_CD,
                CLMNT.BE_ID AS CLAIMANT,
                COALESCE(NULLIF(CLMNT.BE_NAME, ''), 'Uncoded') AS CLAIMANT_NAME,
                COALESCE(NULLIF(CLMNT.CLMT_CODE, ''), 'Uncoded') AS CLMT_CODE,
                COALESCE(NULLIF(CLMNT.CLMT_LGL_NAME, ''), 'Uncoded') AS CLMT_LGL_NAME,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_LINE5, ''), 'Uncoded') AS CLMT_ADDR_LINE5,
                COALESCE(NULLIF(CLMNT.CLMT_D_AND_B, ''), 'Uncoded') AS CLMT_D_AND_B,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_RGN_CD, ''), 'Uncoded') AS CLMT_DOM_RGN_CD,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_LINE3, ''), 'Uncoded') AS CLMT_ADDR_LINE3,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_LINE2, ''), 'Uncoded') AS CLMT_ADDR_LINE2,
                COALESCE(NULLIF(CLMNT.CLMT_MKT_CAP, ''), 'Uncoded') AS CLMT_MKT_CAP,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_CTRY_CD, ''), '-9999') AS CLMT_DOM_CTRY_CD,
                COALESCE(NULLIF(CLMNT.CLMT_SIC_CD, ''), '-9999') AS CLMT_SIC_CD,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_ST_CD, ''), '-9999') AS CLMT_DOM_ST_CD,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_LINE1, ''), 'Uncoded') AS CLMT_ADDR_LINE1,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_ST_NM, ''), 'Uncoded') AS CLMT_DOM_ST_NM,
                COALESCE(NULLIF(CLMNT.CLMT_PHONE_NBR, ''), 'Uncoded') AS CLMT_PHONE_NBR,
                COALESCE(NULLIF(CLMNT.CLMT_ANN_REV, ''), 'Uncoded') AS CLMT_ANN_REV,
                COALESCE(NULLIF(CLMNT.CLMT_FORTUNE_500, ''), 'Uncoded') AS CLMT_FORTUNE_500,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_NM, ''), 'Uncoded') AS CLMT_ADDR_NM,
                COALESCE(NULLIF(CLMNT.CLMT_POST_CD, ''), 'Uncoded') AS CLMT_POST_CD,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR, ''), 'Uncoded') AS CLMT_ADDR,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_CTRY_NM, ''), 'Uncoded') AS CLMT_DOM_CTRY_NM,
                COALESCE(NULLIF(CLMNT.CLMT_NAIC, ''), 'Uncoded') AS CLMT_NAIC,
                COALESCE(NULLIF(CLMNT.CLMT_FAX_NBR, ''), 'Uncoded') AS CLMT_FAX_NBR,
                COALESCE(NULLIF(CLMNT.CLMT_DOM_REG_NM, ''), 'Uncoded') AS CLMT_DOM_REG_NM,
                COALESCE(NULLIF(CLMNT.CLMT_ADDR_LINE4, ''), 'Uncoded') AS CLMT_ADDR_LINE4,
                BRKR.BE_ID AS LB,
                COALESCE(NULLIF(BRKR.BE_NAME, ''), 'Uncoded') AS LB_NAME,
                COALESCE(NULLIF(BRKR.BRKR_CD, ''), '-9999') AS LB_CD,
                COALESCE(NULLIF(BRKR.BRKR_REG, ''), 'Uncoded') AS LB_DOM_RGN_NM,
                '' AS LB_DOM_RGN_CD,            -- Not in reporting layer and doesn't exist in Broker table
                COALESCE(NULLIF(BRKR.BRKR_PHONE_NBR, ''), 'Uncoded') AS LB_PHONE_NBR,
                '' AS LB_DOM_CTRY_CD,
                'Uncoded' AS LB_SIC_CD,
                COALESCE(NULLIF(BRKR.BRKR_FORTUNE_500, ''), 'Uncoded') AS LB_FORTUNE_500,
                COALESCE(NULLIF(BRKR.BRKR_NAIC, ''), 'Uncoded') AS LB_NAIC,
                COALESCE(NULLIF(BRKR.BRKR_ANN_REV, ''), 'Uncoded') AS LB_ANN_REV,
                '' AS LB_DOM_ST_CD,
                COALESCE(NULLIF(BRKR.BRKR_POSTAL_CD, ''), '-9999') AS LB_POSTAL_CD,
                COALESCE(NULLIF(BRKR.BRKR_LEGAL_NM, ''), 'Uncoded') AS LB_LGL_NM,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_NM, ''), 'Uncoded') AS LB_ADDR_NM,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_LN_2, ''), 'Uncoded') AS LB_ADDR_LINE2,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_LN_1, ''), 'Uncoded') AS LB_ADDR_LINE1,
                COALESCE(NULLIF(BRKR.BRKR_MKT_CAP, ''), 'Uncoded') AS LB_MKT_CAP,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_LN_4, ''), 'Uncoded') AS LB_ADDR_LINE4,
                COALESCE(NULLIF(BRKR.BRKR_FAX_NBR, ''), 'Uncoded') AS LB_FAX_NBR,
                COALESCE(NULLIF(BRKR.BRKR_ADDR, ''), 'Uncoded') AS LB_ADDR,
                COALESCE(NULLIF(BRKR.BRKR_CTRY, ''), 'Uncoded') AS LB_DOM_CTRY_NM,
                COALESCE(NULLIF(BRKR.BRKR_ST, ''), 'Uncoded') AS LB_DOM_ST_NM,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_LN_3, ''), 'Uncoded') AS LB_ADDR_LINE3,
                COALESCE(NULLIF(BRKR.BRKR_ADDR_LN_5, ''), 'Uncoded') AS LB_ADDR_LINE5,
                COALESCE(NULLIF(BRKR.BRKR_D_AND_B, ''), 'Uncoded') AS LB_D_AND_B,
                ASSRD.old_be_id AS CA,
                COALESCE(NULLIF(ASSRD.be_name, ''), 'Uncoded') AS CA_NAME,
                COALESCE(NULLIF(ASSRD.assrd_cd, ''), '-9999') AS CA_CD,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_5, ''), 'Uncoded') AS CA_ADDR_LINE5,
                COALESCE(NULLIF(ASSRD.ASSRD_POSTAL_CD, ''), 'Uncoded') AS CA_POSTAL_CD,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_3, ''), 'Uncoded') AS CA_ADDR_LINE3,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_1, ''), 'Uncoded') AS CA_ADDR_LINE1,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_NM, ''), 'Uncoded') AS CA_ADDR_NM,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_4, ''), 'Uncoded') AS CA_ADDR_LINE4,
                COALESCE(NULLIF(ASSRD.ASSRD_CTRY, ''), 'Uncoded') AS CA_DOM_CTRY_NM,
                COALESCE(NULLIF(ASSRD.ASSRD_D_AND_B, ''), 'Uncoded') AS CA_D_AND_B,
                'Uncoded' AS CA_SIC_CD,
                COALESCE(NULLIF(ASSRD.ASSRD_FAX_NBR, ''), 'Uncoded') AS CA_FAX_NBR,
                COALESCE(NULLIF(ASSRD.ASSRD_PHONE_NBR, ''), 'Uncoded') AS CA_PHONE_NBR,
                COALESCE(NULLIF(ASSRD.ASSRD_ANN_REV, ''), 'Uncoded') AS CA_ANN_REV,
                COALESCE(NULLIF(ASSRD.ASSRD_MKT_CAP, ''), 'Uncoded') AS CA_MKT_CAP,
                COALESCE(NULLIF(ASSRD.ASSRD_NAIC, ''), 'Uncoded') AS CA_NAIC,
                COALESCE(NULLIF(ASSRD.ASSRD_FORTUNE_500, ''), 'Uncoded') AS CA_FORTUNE_500,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR, ''), 'Uncoded') AS CA_ADDR,
                COALESCE(NULLIF(ASSRD.ASSRD_ADDR_2, ''), 'Uncoded') AS CA_ADDR_LINE2,
                COALESCE(NULLIF(ASSRD.ASSRD_ST, ''), 'Uncoded') AS CA_DOM_ST_NM,
                '' AS CA_DOM_RGN_CD,
                COALESCE(NULLIF(ASSRD.ASSRD_LEGAL_NM, ''), 'Uncoded') AS CA_LGL_NM,
                '' AS CA_DOM_CTRY_CD,
                '' AS CA_DOM_ST_CD,
                COALESCE(NULLIF(ASSRD.ASSRD_REG, ''), 'Uncoded') AS CA_DOM_RGN_NM,
                HBRCH.BE_ID AS HNDL_BRNCH,
                COALESCE(NULLIF(HBRCH.BE_NAME, ''), 'Uncoded') AS HNDL_BRNCH_NAME,
                COALESCE(NULLIF(HBRCH.HNDL_BRNCH_CD, ''), '-9999') AS HNDL_BRNCH_CD,
                '7203084' AS ULU,
                'Uncoded' AS ULU_NAME,
                '-9999' AS ULU_CD,
                'Uncoded' AS ULU_FIRST_NM,
                'Uncoded' AS ULU_LAST_NM,
                COALESCE(NULLIF(SS.UW, ''), 'Uncoded') AS ECH,
                COALESCE(NULLIF(SS.UW_NAME, ''), 'Uncoded') AS ECH_NAME,
                COALESCE(NULLIF(SS.UW_FIRST_NM, ''), 'Uncoded') AS ECH_FIRST_NM,
                COALESCE(NULLIF(SS.UW_LAST_NM, ''), 'Uncoded') AS ECH_LAST_NM,
                COALESCE(NULLIF(SS.UW_CD, ''), '-9999') AS ECH_CD,
                CLS.CLM_CD AS CLM,
                COALESCE(NULLIF(CL.CLM_NAME, ''), 'Uncoded') AS CLM_NAME,
                CLS.CLM_CD AS CLM_CD,
                CAST('01/01/1900' AS DATETIME) AS DT_LAST_UPDT,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.NEXT_REV_DT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.NEXT_REV_DT AS DATETIME)
                END AS NEXT_RVW_DT,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.ADVSD_DT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.ADVSD_DT AS DATETIME)
                END AS ADVSD_DT,
                'Uncoded' AS LOSS_BRKR_REF2,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.DT_LAST_MVMT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.DT_LAST_MVMT AS DATETIME)
                END AS DT_LAST_MVMT,
                'Uncoded' AS LOSS_BRKR_REF1,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.CLM_CLSD_DT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.CLM_CLSD_DT AS DATETIME)
                END AS CLAIM_CLOSED_DATE,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.EVNT_DT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.EVNT_DT AS DATETIME)
                END AS EVNT_DT,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.ATTACH_DT, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.ATTACH_DT AS DATETIME)
                END AS ATTCH_DT,
                LTRIM(RTRIM(CL.CLM_MST_REF)) AS CLM_MSTR_REF,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.DT_LOSS_FROM, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.DT_LOSS_FROM AS DATETIME)
                END AS DT_LOSS_FROM,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.DT_LOSS_TO, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.DT_LOSS_TO AS DATETIME)
                END AS DT_LOSS_TO,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.DT_LAST_SEEN, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.DT_LAST_SEEN AS DATETIME)
                END AS DT_LAST_SEEN,
                'Uncoded' AS ADVISE_TYPE_QUALIFIER,
                CLS.SECT_CD AS CLM_SECT,
                COALESCE(NULLIF(CLS.SECT_NAME, ''), 'Uncoded') AS CLM_SECT_NAME,
                CLS.SECT_CD AS CLM_SECT_CD,
                COALESCE(NULLIF(CLS.MJR_PART_TYP_CD, ''), '-9999') AS MJR_PART_TYPE_CD,
                COALESCE(NULLIF(CLS.UALN_TYP, ''), '-9999') AS UA_LN_TYPE,
                COALESCE(NULLIF(CLS.PART_GRP_NUM, ''), '-9999') AS PART_GRP_NBR,
                COALESCE(NULLIF(CLS.MJR_PART_TYP, ''), '-9999') AS MJR_PART_TYPE,
                COALESCE(NULLIF(CL.MSTR_PLCY_CD, ''), '-9999') AS MSTR_PLCY_PARENT,
                '01/01/2008' AS BE_START_DATE,
                '12/31/9999' AS BE_END_DATE,
                '-9999' AS SEVERITY_CODE,
                'Uncoded' AS SEVERE_REPORTABLE,
                'Uncoded' AS INSURANCE_TYPE_DESC,
                '-9999' AS INSURANCE_TYPE_CODE,
                '-9999' AS CLAIM_CAUSE_GROUP_CODE,
                'Uncoded' AS CLAIM_CAUSE_GROUP_DESC,
                'Uncoded' AS LITIGATION_TYPE_DESC,
                'Uncoded' AS NATURE_OF_INJURY_DESC,
                'Uncoded' AS NATURE_OF_INJURY_GROUP,
                'Uncoded' AS NATURE_OF_ALLEGATION,
                'Uncoded' AS NATURE_OF_ALLEGATION_GROU,
                'Uncoded' AS FILE_TYPE,
                'Uncoded' AS INCIDENT_DESC,
                'OPENBOX' AS CLAIM_SOURCE,
                CASE
                    WHEN LEN(ISNULL(CONVERT(VARCHAR(10), CL.DT_LOSS_FROM, 101), '')) = 0 THEN
                        CAST('01/01/1900' AS DATETIME)
                    ELSE
                        CAST(CL.DT_LOSS_FROM AS DATETIME)
                END AS ACCIDENT_DATE,
                '12/31/9999' AS DATE_REPORTED_TO_DARWIN,
                '12/31/9999' AS CLAIM_MADE_DATE,
                'Uncoded' AS IVOS_PRODUCT,
                'Uncoded' AS FINPRODGRP,
                '-9999' AS CLAIM_ALTERNATE_CAUSE_CODE,
                'Uncoded' AS CLAIM_ALTERNATE_CAUSE_DESC,
                '-9999' AS CLAIM_ALT_CAUSE_GROUP_CODE,
                'Uncoded' AS CLAIM_ALT_CAUSE_GROUP_DESC,
                COALESCE(NULLIF(HNDLR.BE_NAME, ''), 'Uncoded') AS EXAMINER1,
                'Uncoded' AS CLAIMANTLOSSDESCRIPTION,
                'Uncoded' AS INCIDENT_LOCATION_DESC,
                '' AS LITIGATED,
                '' AS REPRESENTED,
                'Uncoded' AS MASTER_CLAIM_NUMBER,
                '' AS MASTERCLAIM,
                'Uncoded' AS INSURED_STATE


                                                --into EDW_PREPROD.dbo.MAP_CLM_LLYDS_TQ
            FROM EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS CL
                INNER JOIN EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS CLS
                    ON CL.CLM_CD = CLS.CLM_CD
                INNER JOIN EDW_PREPROD.dbo.ATT_LOSS_CAUSE LOSSCAUSE
                    ON CL.LOSS_CAUSE_CD = LOSSCAUSE.LOSS_CAUSE_CD COLLATE DATABASE_DEFAULT
                       AND LOSSCAUSE.END_DATE = '12/31/9999'
                INNER JOIN
                 (
                     SELECT MIN(BE_ID) AS BE_ID,
                         BE_NAME,
                         HNDL_BRNCH_CD
                     FROM EDW_PREPROD.dbo.ATT_HNDL_BRNCH
                     WHERE END_DATE = '12/31/9999'
                     GROUP BY HNDL_BRNCH_CD,
                         BE_NAME
                 ) HBRCH
                    ON CL.HNDL_BRANCH_CD = HBRCH.HNDL_BRNCH_CD COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.ATT_LOSS_AREA LA
                    ON CL.LOSS_AREA_CD = LA.LOSS_AREA_CD COLLATE DATABASE_DEFAULT
                       AND LA.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_LVL1_CAT LVL1
                    ON LTRIM(RTRIM(CL.LVL1_CAT_CD)) = LVL1.LVL1_CAT_CD COLLATE DATABASE_DEFAULT
                       AND LVL1.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_LVL2_CAT LVL2
                    ON LTRIM(RTRIM(CL.LVL2_CAT_CD)) = LVL2.LVL2_CAT_CD COLLATE DATABASE_DEFAULT
                       AND LVL2.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_LVL3_CAT LVL3
                    ON LTRIM(RTRIM(CL.LVL3_CAT_CD)) = LVL3.LVL3_CAT_CD COLLATE DATABASE_DEFAULT
                       AND LVL3.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_CLM_HNDLR HNDLR
                    ON CL.CLM_HNDLR_CD = HNDLR.CLM_HNDLR_CD COLLATE DATABASE_DEFAULT
                       AND HNDLR.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_BRKR BRKR
                    ON CL.LOSS_BRKR_CD = BRKR.BRKR_CD COLLATE DATABASE_DEFAULT
                       AND BRKR.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_assrd ASSRD
                    ON CL.ASSRD_CD = ASSRD.assrd_cd COLLATE DATABASE_DEFAULT
                       AND ASSRD.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_CLM_STAT CLMSTAT
                    ON CL.CLM_STAT_CD = CLMSTAT.CLM_STATUS_CD COLLATE DATABASE_DEFAULT
                       AND CLMSTAT.END_DATE = '12/31/9999'
                INNER JOIN
                 (
                     SELECT MIN(BE_ID) AS BE_ID,
                         BE_NAME,
                         ORIGIN_BRCH_CD
                     FROM EDW_PREPROD.dbo.ATT_ORIGIN_BRCH
                     WHERE END_DATE = '12/31/9999'
                     GROUP BY ORIGIN_BRCH_CD,
                         BE_NAME
                 ) ORGBRCH
                    ON CL.ORGN_BRANCH_CD = ORGBRCH.ORIGIN_BRCH_CD COLLATE DATABASE_DEFAULT
                INNER JOIN SRC_LLOYDS_DB.dbo.Claim Claim
                    ON CL.lClaimKey = Claim.lClaimKey
                INNER JOIN
                 (
                     SELECT DISTINCT
                         P.lPolicyKey,
                         MP.BE_ID,
                         MP.UW,
                         MP.UW_NAME,
                         MP.UW_FIRST_NM,
                         MP.UW_LAST_NM,
                         MP.UW_CD,
                         MP.BRKR,
                         MP.ASSRD
                     FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS MP
                         INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
                             ON P.PolicyCode = MP.BE_ID COLLATE SQL_Latin1_General_CP1_CI_AS
                 ) SS
                    ON SS.lPolicyKey = Claim.lPolicyKey
                LEFT JOIN
                 (
                     SELECT BE_ID,
                         BE_NAME,
                         CLMT_CODE,
                         CLMT_LGL_NAME,
                         CLMT_ADDR_LINE5,
                         CLMT_D_AND_B,
                         CLMT_DOM_RGN_CD,
                         CLMT_ADDR_LINE3,
                         CLMT_ADDR_LINE2,
                         CLMT_MKT_CAP,
                         CLMT_DOM_CTRY_CD,
                         CLMT_SIC_CD,
                         CLMT_DOM_ST_CD,
                         CLMT_ADDR_LINE1,
                         CLMT_DOM_ST_NM,
                         CLMT_PHONE_NBR,
                         CLMT_ANN_REV,
                         CLMT_FORTUNE_500,
                         CLMT_ADDR_NM,
                         CLMT_POST_CD,
                         CLMT_ADDR,
                         CLMT_DOM_CTRY_NM,
                         CLMT_NAIC,
                         CLMT_FAX_NBR,
                         CLMT_DOM_REG_NM,
                         CLMT_ADDR_LINE4
                     FROM EDW_PREPROD.dbo.ATT_CLAIMANT
                     WHERE END_DATE = '12/31/9999'
                 ) CLMNT
                    ON CL.CLMT_CD = CLMNT.CLMT_CODE COLLATE DATABASE_DEFAULT
                LEFT JOIN EDW_PREPROD.dbo.ATT_ACTN edwactn
                    ON edwactn.ACTN_CD = CL.ACTN_CD COLLATE DATABASE_DEFAULT
                       AND edwactn.END_DATE = '12/31/9999'
                LEFT JOIN
                 (
                     SELECT tcd.UCR 'UCR',
                         toff.Name 'Action',
                         tusr.Name AS [Claim Handler]
                     FROM AW_SRC.fineos.TOCCase tc
                         JOIN AW_SRC.fineos.TOCProcessInstance tpi
                             ON tpi.I_OCCASE_ResultingFrom = tc.I
                                AND tpi.C_OCCASE_ResultingFrom = tc.C
                         JOIN AW_SRC.fineos.VOSUser tusr
                             ON tpi.I_OSUSER_PWF = tusr.i
                                AND tpi.C_OSUSER_PWF = tusr.c
                          JOIN AW_SRC.fineos.TOLClaim tclm
                             ON tclm.I_OCCASE_ClaimCase = tc.I
                                AND tclm.C_OCCASE_ClaimCase = tc.C
                         JOIN  --use the most recent TCD entry
                  (
                  SELECT UCR, LASTUPDATEDATE, OfficeID, I_CLM_Claim, C_CLM_Claim
                  , RANK() OVER (PARTITION BY UCR ORDER BY LASTUPDATEDATE DESC) AS LastUpdateRank
                  FROM aw_src.fineos.TLondonMktsClaimDetails
                  ) tcd
                             ON tcd.I_CLM_Claim = tclm.I
                                AND tcd.C_CLM_Claim = tclm.C
                                AND tcd.LastUpdateRank = 1
                         JOIN AW_SRC.fineos.TlondonMktsCaseExtension tce
                             ON tce.I_OCCASE_TheCase = tc.I
                                AND tce.C_OCCASE_TheCase = tc.C
                         JOIN AW_SRC.fineos.TODomainInstance toff
                             ON toff.I = tcd.OfficeID
                                AND toff.I_ODOM_Insts = 2449
                     WHERE 1 = 1
                  --AND tcd.ucr = 'B0702AD005260KAB'
                  --AND tcd.ucr = 'B0509PL1600037ARF'
                  --AND tcd.ucr = 'B11030011342016'
                           AND toff.Name != 'Unknown'
                 ) fineos
                    ON Claim.sUCR = fineos.UCR;
			
			INSERT INTO EDW_PREPROD.dbo.MAP_CLM_LLYDS
			SELECT [BE_ID],
                [START_DATE],
                [END_DATE],
                [AUTH_BY],
                [AUTH_BY_NAME],
                [AUTHORIZED_BY_CODE],
                [CLM_TYP],
                [CLM_TYP_NAME],
                [CLM_TYPE_CD],
                [CLM_STAT],
                [CLM_STAT_NAME],
                [CLM_STATUS_CD],
                [DT_LOSS_QUAL],
                [DT_LOSS_QUAL_NAME],
                [DT_LOSS_QUAL_CD],
                [LOSS_CAUSE],
                [LOSS_CAUSE_NAME],
                [LOSS_CAUSE_CD],
                [ORIGIN_BRCH],
                [ORIGIN_BRCH_NAME],
                [ORIGIN_BRCH_CD],
                [SBRGTN],
                [SBRGTN_NAME],
                [SBRGTN_CD],
                [DNL_RSN],
                [DNL_RSN_NAME],
                [DNL_RSN_CD],
                [ACTN],
                [ACTN_NAME],
                [ACTN_CD],
                [INTGRTD_OCC],
                [INTGRTD_OCC_NAME],
                [INTGRTD_OCC_CD],
                [FRST_MVMT_LST_MVD],
                [FRST_MVMT_LST_MVD_NAME],
                [FRST_MVMT_LST_MVD_CD],
                [LOSS_AREA],
                [LOSS_AREA_NAME],
                [LOSS_AREA_CD],
                [NRTV_GRP],
                [NRTV_GRP_NAME],
                [NRTV_GRP_CD],
                [DOC_PATH],
                [LOSS_ANAL2],
                [LOSS_ANAL2_NAME],
                [LOSS_ANAL2_CD],
                [LOSS_ANAL3],
                [LOSS_ANAL3_NAME],
                [LOSS_ANAL3_CD],
                [LOSS_ANAL4],
                [LOSS_ANAL4_NAME],
                [LOSS_ANAL4_CD],
                [LVL1_CAT],
                [LVL1_CAT_NAME],
                [LVL1_CAT_CD],
                [LVL1_CAT_QUAL],
                [LVL2_CAT],
                [LVL2_CAT_NAME],
                [LVL2_CAT_CD],
                [LVL2_CAT_QUAL],
                [LVL3_CAT],
                [LVL3_CAT_NAME],
                [LVL3_CAT_CD],
                [LVL3_CAT_QUAL],
                [CLM_HNDLR],
                [CLM_HNDLR_NAME],
                [CLM_HNDLR_CD],
                [SCND_MVMT_LST_MVD],
                [SCND_MVMT_LST_MVD_NAME],
                [SCND_MVMT_LST_MVD_CD],
                [THRD_MVMT_LST_MVD],
                [THRD_MVMT_LST_MVD_NAME],
                [THRD_MVMT_LST_MVD_CD],
                [CLAIMANT],
                [CLAIMANT_NAME],
                [CLMT_CODE],
                [CLMT_LGL_NAME],
                [CLMT_ADDR_LINE5],
                [CLMT_D_AND_B],
                [CLMT_DOM_RGN_CD],
                [CLMT_ADDR_LINE3],
                [CLMT_ADDR_LINE2],
                [CLMT_MKT_CAP],
                [CLMT_DOM_CTRY_CD],
                [CLMT_SIC_CD],
                [CLMT_DOM_ST_CD],
                [CLMT_ADDR_LINE1],
                [CLMT_DOM_ST_NM],
                [CLMT_PHONE_NBR],
                [CLMT_ANN_REV],
                [CLMT_FORTUNE_500],
                [CLMT_ADDR_NM],
                [CLMT_POST_CD],
                [CLMT_ADDR],
                [CLMT_DOM_CTRY_NM],
                [CLMT_NAIC],
                [CLMT_FAX_NBR],
                [CLMT_DOM_REG_NM],
                [CLMT_ADDR_LINE4],
                [LB],
                [LB_NAME],
                [LB_CD],
                [LB_DOM_RGN_NM],
                [LB_DOM_RGN_CD],
                [LB_PHONE_NBR],
                [LB_DOM_CTRY_CD],
                [LB_SIC_CD],
                [LB_FORTUNE_500],
                [LB_NAIC],
                [LB_ANN_REV],
                [LB_DOM_ST_CD],
                [LB_POSTAL_CD],
                [LB_LGL_NM],
                [LB_ADDR_NM],
                [LB_ADDR_LINE2],
                [LB_ADDR_LINE1],
                [LB_MKT_CAP],
                [LB_ADDR_LINE4],
                [LB_FAX_NBR],
                [LB_ADDR],
                [LB_DOM_CTRY_NM],
                [LB_DOM_ST_NM],
                [LB_ADDR_LINE3],
                [LB_ADDR_LINE5],
                [LB_D_AND_B],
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
                [CA_SIC_CD],
                [CA_FAX_NBR],
                [CA_PHONE_NBR],
                [CA_ANN_REV],
                [CA_MKT_CAP],
                [CA_NAIC],
                [CA_FORTUNE_500],
                [CA_ADDR],
                [CA_ADDR_LINE2],
                [CA_DOM_ST_NM],
                [CA_DOM_RGN_CD],
                [CA_LGL_NM],
                [CA_DOM_CTRY_CD],
                [CA_DOM_ST_CD],
                [CA_DOM_RGN_NM],
                [HNDL_BRNCH],
                [HNDL_BRNCH_NAME],
                [HNDL_BRNCH_CD],
                [ULU],
                [ULU_NAME],
                [ULU_CD],
                [ULU_FIRST_NM],
                [ULU_LAST_NM],
                [ECH],
                [ECH_NAME],
                [ECH_FIRST_NM],
                [ECH_LAST_NM],
                [ECH_CD],
                [CLM],
                [CLM_NAME],
                [CLM_CD],
                [DT_LAST_UPDT],
                [NEXT_RVW_DT],
                [ADVSD_DT],
                [LOSS_BRKR_REF2],
                [DT_LAST_MVMT],
                [LOSS_BRKR_REF1],
                [CLAIM_CLOSED_DATE],
                [EVNT_DT],
                [ATTCH_DT],
                [CLM_MSTR_REF],
                [DT_LOSS_FROM],
                [DT_LOSS_TO],
                [DT_LAST_SEEN],
                [ADVISE_TYPE_QUALIFIER],
                [CLM_SECT],
                [CLM_SECT_NAME],
                [CLM_SECT_CD],
                [MJR_PART_TYPE_CD],
                [UA_LN_TYPE],
                [PART_GRP_NBR],
                [MJR_PART_TYPE],
                [MSTR_PLCY_PARENT],
                [BE_START_DATE],
                [BE_END_DATE],
                [SEVERITY_CODE],
                [SEVERE_REPORTABLE],
                [INSURANCE_TYPE_DESC],
                [INSURANCE_TYPE_CODE],
                [CLAIM_CAUSE_GROUP_CODE],
                [CLAIM_CAUSE_GROUP_DESC],
                [LITIGATION_TYPE_DESC],
                [NATURE_OF_INJURY_DESC],
                [NATURE_OF_INJURY_GROUP],
                [NATURE_OF_ALLEGATION],
                [NATURE_OF_ALLEGATION_GROU],
                [FILE_TYPE],
                [INCIDENT_DESC],
                [CLAIM_SOURCE],
                [ACCIDENT_DATE],
                [DATE_REPORTED_TO_DARWIN],
                [CLAIM_MADE_DATE],
                [IVOS_PRODUCT],
                [FINPRODGRP],
                [CLAIM_ALTERNATE_CAUSE_CODE],
                [CLAIM_ALTERNATE_CAUSE_DESC],
                [CLAIM_ALT_CAUSE_GROUP_CODE],
                [CLAIM_ALT_CAUSE_GROUP_DESC],
                [EXAMINER1],
                [CLAIMANTLOSSDESCRIPTION],
                [INCIDENT_LOCATION_DESC],
                [LITIGATED],
                [REPRESENTED],
                [MASTER_CLAIM_NUMBER],
                [MASTERCLAIM],
                [INSURED_STATE]
				FROM EDW_PREPROD.dbo.map_clm_edw_deleted;

            --WHERE COALESCE(NULLIF(edwactn.BE_ID,''),'-9999') = '-9999'
            --ORDER BY Claim.sUCR, CLS.SECT_CD



            DELETE FROM EDW_PREPROD.dbo.MAP_CLM_EDW
            WHERE BE_ID LIKE 'LCLS%';




            INSERT INTO EDW_PREPROD.dbo.MAP_CLM_EDW
            (
                [BE_ID],
                [START_DATE],
                [END_DATE],
                [AUTH_BY],
                [AUTH_BY_NAME],
                [AUTHORIZED_BY_CODE],
                [CLM_TYP],
                [CLM_TYP_NAME],
                [CLM_TYPE_CD],
                [CLM_STAT],
                [CLM_STAT_NAME],
                [CLM_STATUS_CD],
                [DT_LOSS_QUAL],
                [DT_LOSS_QUAL_NAME],
                [DT_LOSS_QUAL_CD],
                [LOSS_CAUSE],
                [LOSS_CAUSE_NAME],
                [LOSS_CAUSE_CD],
                [ORIGIN_BRCH],
                [ORIGIN_BRCH_NAME],
                [ORIGIN_BRCH_CD],
                [SBRGTN],
                [SBRGTN_NAME],
                [SBRGTN_CD],
                [DNL_RSN],
                [DNL_RSN_NAME],
                [DNL_RSN_CD],
                [ACTN],
                [ACTN_NAME],
                [ACTN_CD],
                [INTGRTD_OCC],
                [INTGRTD_OCC_NAME],
                [INTGRTD_OCC_CD],
                [FRST_MVMT_LST_MVD],
                [FRST_MVMT_LST_MVD_NAME],
                [FRST_MVMT_LST_MVD_CD],
                [LOSS_AREA],
                [LOSS_AREA_NAME],
                [LOSS_AREA_CD],
                [NRTV_GRP],
                [NRTV_GRP_NAME],
                [NRTV_GRP_CD],
                [DOC_PATH],
                [LOSS_ANAL2],
                [LOSS_ANAL2_NAME],
                [LOSS_ANAL2_CD],
                [LOSS_ANAL3],
                [LOSS_ANAL3_NAME],
                [LOSS_ANAL3_CD],
                [LOSS_ANAL4],
                [LOSS_ANAL4_NAME],
                [LOSS_ANAL4_CD],
                [LVL1_CAT],
                [LVL1_CAT_NAME],
                [LVL1_CAT_CD],
                [LVL1_CAT_QUAL],
                [LVL2_CAT],
                [LVL2_CAT_NAME],
                [LVL2_CAT_CD],
                [LVL2_CAT_QUAL],
                [LVL3_CAT],
                [LVL3_CAT_NAME],
                [LVL3_CAT_CD],
                [LVL3_CAT_QUAL],
                [CLM_HNDLR],
                [CLM_HNDLR_NAME],
                [CLM_HNDLR_CD],
                [SCND_MVMT_LST_MVD],
                [SCND_MVMT_LST_MVD_NAME],
                [SCND_MVMT_LST_MVD_CD],
                [THRD_MVMT_LST_MVD],
                [THRD_MVMT_LST_MVD_NAME],
                [THRD_MVMT_LST_MVD_CD],
                [CLAIMANT],
                [CLAIMANT_NAME],
                [CLMT_CODE],
                [CLMT_LGL_NAME],
                [CLMT_ADDR_LINE5],
                [CLMT_D_AND_B],
                [CLMT_DOM_RGN_CD],
                [CLMT_ADDR_LINE3],
                [CLMT_ADDR_LINE2],
                [CLMT_MKT_CAP],
                [CLMT_DOM_CTRY_CD],
                [CLMT_SIC_CD],
                [CLMT_DOM_ST_CD],
                [CLMT_ADDR_LINE1],
                [CLMT_DOM_ST_NM],
                [CLMT_PHONE_NBR],
                [CLMT_ANN_REV],
                [CLMT_FORTUNE_500],
                [CLMT_ADDR_NM],
                [CLMT_POST_CD],
                [CLMT_ADDR],
                [CLMT_DOM_CTRY_NM],
                [CLMT_NAIC],
                [CLMT_FAX_NBR],
                [CLMT_DOM_REG_NM],
                [CLMT_ADDR_LINE4],
                [LB],
                [LB_NAME],
                [LB_CD],
                [LB_DOM_RGN_NM],
                [LB_DOM_RGN_CD],
                [LB_PHONE_NBR],
                [LB_DOM_CTRY_CD],
                [LB_SIC_CD],
                [LB_FORTUNE_500],
                [LB_NAIC],
                [LB_ANN_REV],
                [LB_DOM_ST_CD],
                [LB_POSTAL_CD],
                [LB_LGL_NM],
                [LB_ADDR_NM],
                [LB_ADDR_LINE2],
                [LB_ADDR_LINE1],
                [LB_MKT_CAP],
                [LB_ADDR_LINE4],
                [LB_FAX_NBR],
                [LB_ADDR],
                [LB_DOM_CTRY_NM],
                [LB_DOM_ST_NM],
                [LB_ADDR_LINE3],
                [LB_ADDR_LINE5],
                [LB_D_AND_B],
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
                [CA_SIC_CD],
                [CA_FAX_NBR],
                [CA_PHONE_NBR],
                [CA_ANN_REV],
                [CA_MKT_CAP],
                [CA_NAIC],
                [CA_FORTUNE_500],
                [CA_ADDR],
                [CA_ADDR_LINE2],
                [CA_DOM_ST_NM],
                [CA_DOM_RGN_CD],
                [CA_LGL_NM],
                [CA_DOM_CTRY_CD],
                [CA_DOM_ST_CD],
                [CA_DOM_RGN_NM],
                [HNDL_BRNCH],
                [HNDL_BRNCH_NAME],
                [HNDL_BRNCH_CD],
                [ULU],
                [ULU_NAME],
                [ULU_CD],
                [ULU_FIRST_NM],
                [ULU_LAST_NM],
                [ECH],
                [ECH_NAME],
                [ECH_CD],
                [ECH_FIRST_NM],
                [ECH_LAST_NM],
                [CLM],
                [CLM_NAME],
                [CLM_CD],
                [DT_LAST_UPDT],
                [NEXT_RVW_DT],
                [ADVSD_DT],
                [LOSS_BRKR_REF2],
                [DT_LAST_MVMT],
                [LOSS_BRKR_REF1],
                [CLAIM_CLOSED_DATE],
                [EVNT_DT],
                [ATTCH_DT],
                [CLM_MSTR_REF],
                [DT_LOSS_FROM],
                [DT_LOSS_TO],
                [DT_LAST_SEEN],
                [ADVISE_TYPE_QUALIFIER],
                [CLM_SECT],
                [CLM_SECT_NAME],
                [CLM_SECT_CD],
                [MJR_PART_TYPE_CD],
                [UA_LN_TYPE],
                [PART_GRP_NBR],
                [MJR_PART_TYPE],
                [MSTR_PLCY_PARENT],
                [BE_START_DATE],
                [BE_END_DATE],
                [SEVERITY_CODE],
                [SEVERE_REPORTABLE],
                [INSURANCE_TYPE_DESC],
                [INSURANCE_TYPE_CODE],
                [CLAIM_CAUSE_GROUP_CODE],
                [CLAIM_CAUSE_GROUP_DESC],
                [LITIGATION_TYPE_DESC],
                [NATURE_OF_INJURY_DESC],
                [NATURE_OF_INJURY_GROUP],
                [NATURE_OF_ALLEGATION],
                [NATURE_OF_ALLEGATION_GROU],
                [FILE_TYPE],
                [INCIDENT_DESC],
                [CLAIM_SOURCE],
                [ACCIDENT_DATE],
                [DATE_REPORTED_TO_DARWIN],
                [CLAIM_MADE_DATE],
                [IVOS_PRODUCT],
                [FINPRODGRP],
                [CLAIM_ALTERNATE_CAUSE_CODE],
                [CLAIM_ALTERNATE_CAUSE_DESC],
                [CLAIM_ALT_CAUSE_GROUP_CODE],
                [CLAIM_ALT_CAUSE_GROUP_DESC],
                [EXAMINER1],
                [CLAIMANTLOSSDESCRIPTION],
                [INCIDENT_LOCATION_DESC],
                [LITIGATED],
                [REPRESENTED],
                [MASTER_CLAIM_NUMBER],
                [MASTERCLAIM],
                [INSURED_STATE]
            )
            SELECT [BE_ID],
                [START_DATE],
                [END_DATE],
                [AUTH_BY],
                [AUTH_BY_NAME],
                [AUTHORIZED_BY_CODE],
                [CLM_TYP],
                [CLM_TYP_NAME],
                [CLM_TYPE_CD],
                [CLM_STAT],
                [CLM_STAT_NAME],
                [CLM_STATUS_CD],
                [DT_LOSS_QUAL],
                [DT_LOSS_QUAL_NAME],
                [DT_LOSS_QUAL_CD],
                [LOSS_CAUSE],
                [LOSS_CAUSE_NAME],
                [LOSS_CAUSE_CD],
                [ORIGIN_BRCH],
                [ORIGIN_BRCH_NAME],
                [ORIGIN_BRCH_CD],
                [SBRGTN],
                [SBRGTN_NAME],
                [SBRGTN_CD],
                [DNL_RSN],
                [DNL_RSN_NAME],
                [DNL_RSN_CD],
                [ACTN],
                [ACTN_NAME],
                [ACTN_CD],
                [INTGRTD_OCC],
                [INTGRTD_OCC_NAME],
                [INTGRTD_OCC_CD],
                [FRST_MVMT_LST_MVD],
                [FRST_MVMT_LST_MVD_NAME],
                [FRST_MVMT_LST_MVD_CD],
                [LOSS_AREA],
                [LOSS_AREA_NAME],
                [LOSS_AREA_CD],
                [NRTV_GRP],
                [NRTV_GRP_NAME],
                [NRTV_GRP_CD],
                [DOC_PATH],
                [LOSS_ANAL2],
                [LOSS_ANAL2_NAME],
                [LOSS_ANAL2_CD],
                [LOSS_ANAL3],
                [LOSS_ANAL3_NAME],
                [LOSS_ANAL3_CD],
                [LOSS_ANAL4],
                [LOSS_ANAL4_NAME],
                [LOSS_ANAL4_CD],
                [LVL1_CAT],
                [LVL1_CAT_NAME],
                [LVL1_CAT_CD],
                [LVL1_CAT_QUAL],
                [LVL2_CAT],
                [LVL2_CAT_NAME],
                [LVL2_CAT_CD],
                [LVL2_CAT_QUAL],
                [LVL3_CAT],
                [LVL3_CAT_NAME],
                [LVL3_CAT_CD],
                [LVL3_CAT_QUAL],
                [CLM_HNDLR],
                [CLM_HNDLR_NAME],
                [CLM_HNDLR_CD],
                [SCND_MVMT_LST_MVD],
                [SCND_MVMT_LST_MVD_NAME],
                [SCND_MVMT_LST_MVD_CD],
                [THRD_MVMT_LST_MVD],
                [THRD_MVMT_LST_MVD_NAME],
                [THRD_MVMT_LST_MVD_CD],
                [CLAIMANT],
                [CLAIMANT_NAME],
                [CLMT_CODE],
                [CLMT_LGL_NAME],
                [CLMT_ADDR_LINE5],
                [CLMT_D_AND_B],
                [CLMT_DOM_RGN_CD],
                [CLMT_ADDR_LINE3],
                [CLMT_ADDR_LINE2],
                [CLMT_MKT_CAP],
                [CLMT_DOM_CTRY_CD],
                [CLMT_SIC_CD],
                [CLMT_DOM_ST_CD],
                [CLMT_ADDR_LINE1],
                [CLMT_DOM_ST_NM],
                [CLMT_PHONE_NBR],
                [CLMT_ANN_REV],
                [CLMT_FORTUNE_500],
                [CLMT_ADDR_NM],
                [CLMT_POST_CD],
                [CLMT_ADDR],
                [CLMT_DOM_CTRY_NM],
                [CLMT_NAIC],
                [CLMT_FAX_NBR],
                [CLMT_DOM_REG_NM],
                [CLMT_ADDR_LINE4],
                [LB],
                [LB_NAME],
                [LB_CD],
                [LB_DOM_RGN_NM],
                [LB_DOM_RGN_CD],
                [LB_PHONE_NBR],
                [LB_DOM_CTRY_CD],
                [LB_SIC_CD],
                [LB_FORTUNE_500],
                [LB_NAIC],
                [LB_ANN_REV],
                [LB_DOM_ST_CD],
                [LB_POSTAL_CD],
                [LB_LGL_NM],
                [LB_ADDR_NM],
                [LB_ADDR_LINE2],
                [LB_ADDR_LINE1],
                [LB_MKT_CAP],
                [LB_ADDR_LINE4],
                [LB_FAX_NBR],
                [LB_ADDR],
                [LB_DOM_CTRY_NM],
                [LB_DOM_ST_NM],
                [LB_ADDR_LINE3],
                [LB_ADDR_LINE5],
                [LB_D_AND_B],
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
                [CA_SIC_CD],
                [CA_FAX_NBR],
                [CA_PHONE_NBR],
                [CA_ANN_REV],
                [CA_MKT_CAP],
                [CA_NAIC],
                [CA_FORTUNE_500],
                [CA_ADDR],
                [CA_ADDR_LINE2],
                [CA_DOM_ST_NM],
                [CA_DOM_RGN_CD],
                [CA_LGL_NM],
                [CA_DOM_CTRY_CD],
                [CA_DOM_ST_CD],
                [CA_DOM_RGN_NM],
                [HNDL_BRNCH],
                [HNDL_BRNCH_NAME],
                [HNDL_BRNCH_CD],
                [ULU],
                [ULU_NAME],
                [ULU_CD],
                [ULU_FIRST_NM],
                [ULU_LAST_NM],
                [ECH],
                [ECH_NAME],
                [ECH_FIRST_NM],
                [ECH_LAST_NM],
                [ECH_CD],
                [CLM],
                [CLM_NAME],
                [CLM_CD],
                [DT_LAST_UPDT],
                [NEXT_RVW_DT],
                [ADVSD_DT],
                [LOSS_BRKR_REF2],
                [DT_LAST_MVMT],
                [LOSS_BRKR_REF1],
                [CLAIM_CLOSED_DATE],
                [EVNT_DT],
                [ATTCH_DT],
                [CLM_MSTR_REF],
                [DT_LOSS_FROM],
                [DT_LOSS_TO],
                [DT_LAST_SEEN],
                [ADVISE_TYPE_QUALIFIER],
                [CLM_SECT],
                [CLM_SECT_NAME],
                [CLM_SECT_CD],
                [MJR_PART_TYPE_CD],
                [UA_LN_TYPE],
                [PART_GRP_NBR],
                [MJR_PART_TYPE],
                [MSTR_PLCY_PARENT],
                [BE_START_DATE],
                [BE_END_DATE],
                [SEVERITY_CODE],
                [SEVERE_REPORTABLE],
                [INSURANCE_TYPE_DESC],
                [INSURANCE_TYPE_CODE],
                [CLAIM_CAUSE_GROUP_CODE],
                [CLAIM_CAUSE_GROUP_DESC],
                [LITIGATION_TYPE_DESC],
                [NATURE_OF_INJURY_DESC],
                [NATURE_OF_INJURY_GROUP],
                [NATURE_OF_ALLEGATION],
                [NATURE_OF_ALLEGATION_GROU],
                [FILE_TYPE],
                [INCIDENT_DESC],
                [CLAIM_SOURCE],
                [ACCIDENT_DATE],
                [DATE_REPORTED_TO_DARWIN],
                [CLAIM_MADE_DATE],
                [IVOS_PRODUCT],
                [FINPRODGRP],
                [CLAIM_ALTERNATE_CAUSE_CODE],
                [CLAIM_ALTERNATE_CAUSE_DESC],
                [CLAIM_ALT_CAUSE_GROUP_CODE],
                [CLAIM_ALT_CAUSE_GROUP_DESC],
                [EXAMINER1],
                [CLAIMANTLOSSDESCRIPTION],
                [INCIDENT_LOCATION_DESC],
                [LITIGATED],
                [REPRESENTED],
                [MASTER_CLAIM_NUMBER],
                [MASTERCLAIM],
                [INSURED_STATE]
            FROM [EDW_PREPROD].[dbo].[MAP_CLM_LLYDS];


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
                = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                  + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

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

    END;
