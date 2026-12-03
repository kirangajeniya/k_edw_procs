-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Clm_Claims_Master


CREATE PROCEDURE SSIS.usp_DRW_Clm_Claims_Master
AS /**********************************************************************************************************************************
  **            Name:  SRC_DRW_DB.SSIS.usp_DRW_Clm_Claims_Master
  **            Desc:  add description here


                     07/24/2009    rmotiani
                     11/14/2011    TQ                   added war hazard fields
                     11/27/2012    TP                   add code to correctly load MSTR_PLCY_PARENT field for claims in ivos for a policy not setup in dragon yet
                     1/2/13        rmm                  template
                     1/30/13              rmm                  performance tune
                     2/13/13              tap                  remove stat creation
                     3/1/13        tap                  fix issue in table src_drw_db.dbo.MAP_POLICY_CLAIM, subid's 1000000 and higher the first digit was being missed, so 1000172 was 000172
                     7/16/13              mas                  add list of columns for MAP_CLM_EDW inserts
                     9/10/13              tap                  add darwin items AOP_DESC,DATE_IN_INBOX,COVERAGE_CONFIRMATION_DESC,CONTRACT_AGENCY,CONTRACT_NUMBER,DUTY_TO_DEFEND_DESC & PTSD_FLAG
                     3/10/14              tap                  add darwin items CLAIMSMADE_OCCURRENCE,MEDICAL_CLASHES_FLAG_DESC,MEDICAL_CLASHES_DESC
                     6/11/14              tap                  add darwin items Add LOCATION_UNIT,SPECIALTY,INITIAL_DEMAND
                     12/5/14              tap                  when accident state is -9999 or MISC load loss_area with claim country
  **    06/03/2015  Robert Mc Gonigle  Moved code that effects EDW_PREPROD.dbo.MAP_CLM_EDW
  **                                   from edw_preprod.dbo.usp_lloyds_post_build
  **                                   to this proc for easier maintenance.
  **                                   AccuRev 1454, INC0210119, CCB #5163.       

  **    06/23/2015  Robert Mc Gonigle  Had to put code that effects EDW_PREPROD.dbo.MAP_CLM_EDW
  **                                   back into edw_preprod.dbo.usp_lloyds_post_build
  **                                   as the updates were ineffectual when placed in this proc,
  **                                   perhaps being overwritten later in the etl.
  **                                   AccuRev 1502, INC0214564, CCB #5229.
  **   06-23-2015    Edwin Ignaci  Added new column [CLAIMANT_REOPENED_DATE] to MAP_CLM_DRW & MAP_CLM_EDW table
  **	11-02-2015	 Edwin Ignaci  Replace EXAMINER as EXAMINER1 select script with EXAMINER1
  **	11-03-2015	 Edwin Ignaci  DRG_COVERAGE Column added
  **	03-22-2016	 Tom Quinn	   Update CLAIMANT_REOPENED_DATE for Genius policies
  **	06-24-2016	 Tom Quinn	   Added filter to MAP_CLM_EDW query pulling data from Genius AND clm_mstr_ref <> '-9999' and MAP_CLM.CLM_SECT <> '$NOOID'
  **    07/01/2016   Edwin Ignaci	Examiner2, Examiner3 columns added to CLM_DRW & CLM_EDW tables
  **    12/08/2016   Edwin Ignaci	DATE_CLAIM_ASSERTED column added to MAP_CLM_DRW & MAP_CLM_EDW tables
  **    04/04/2017   Tom Pickrell	add incident address to MAP_CLM_DRW & MAP_CLM_EDW tables
  **    17JUL2017	 Carlos G		add accident_loss_type to MAP_CLM_DRW & MAP_CLM_EDW tables
  **    18Aug2017	 Carlos G		Added 5 new columns to MAP_CLM_DRW & MAP_CLM_EDW tables
  **    15Aug2018	 Tom Pickrell	Added 6 new columns to MAP_CLM_DRW & MAP_CLM_EDW tables
  **	19Sep2018	 Paul Cusack	Added First, Middle & Last Names, Cannot link EDW_PREPROD.dbo.MAP_CLM
  **								except by Claimant code ([CLMT_CODE]) and not the Claim code.
  **    08Oct2018	Paul Cusack		Added Claimant Gender as per EDW-1446
  **    02/05/2021  Robert Mc Gonigle  This proc now only deletes non-EDW2 data from MCE.
  **                                   Changed as part of the Genius EDW2 integration.
  **                                   EDW2-349.
**************************************************************************************************************************************/

    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
       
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

          DELETE EDW_PREPROD.dbo.MAP_CLM_EDW WHERE CLAIM_SOURCE NOT IN ( 'GENIUS', 'iVOS','PREMIUM','FIRSTGEN','WEBSURE','STEADFAST', 'VAULT','EBAO')

 /*************BEGIN DISABLE FOR EDW 2*************/		             
     --   TRUNCATE TABLE EDW_PREPROD.dbo.ATT_CLM_SECT_DRW;

     --   INSERT  INTO EDW_PREPROD.dbo.ATT_CLM_SECT_DRW
     --           SELECT  'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID)) BE_ID ,
     --                   '01/01/2008' AS START_DATE ,
     --                   '12/31/9999' AS END_DATE ,
     --                   'Darwin Claim Section' AS BE_NAME ,
     --                   'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID)) AS CLM_SECT_CD ,
     --                   '-9999' AS PART_GRP_NBR ,
     --                   '-9999' AS MJR_PART_TYPE_CD ,
     --                   'Uncoded' AS MJR_PART_TYPE
     --           FROM    SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER; 

     --  -- Prebuild the policy information lookup table for claims
     --   TRUNCATE TABLE SRC_DRW_DB.dbo.MAP_POLICY_CLAIM;

     --   INSERT  INTO SRC_DRW_DB.dbo.MAP_POLICY_CLAIM
     --           ( SUBID ,
     --             UW ,
     --             UW_NAME ,
     --             UW_FIRST_NM ,
     --             UW_LAST_NM ,
     --             UW_CD ,
     --             BRKR ,
     --             ASSRD
     --           )
     --           SELECT DISTINCT
     --                   CAST(CASE WHEN BE_ID LIKE '%CLM%' THEN BE_ID
     --                             ELSE RIGHT(PLCY_CD, LEN(PLCY_CD) - 1)
     --                        END AS VARCHAR(30)) AS SUBID ,
     --                   UW ,
     --                   UW_NAME ,
     --                   UW_FIRST_NM ,
     --                   UW_LAST_NM ,
     --                   UW_CD ,
     --                   BRKR ,
     --                   ASSRD
     --           FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT_DRW MP; 

     --   UPDATE  SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
     --   SET     SUBID_EDW = 'D' + SUBID_EDW
     --   WHERE   SUBID_EDW LIKE 'CLM%';


     --   ALTER INDEX ALL ON EDW_PREPROD.dbo.MAP_CLM_DRW DISABLE;

     --   TRUNCATE TABLE EDW_PREPROD.dbo.MAP_CLM_DRW;

     --   INSERT INTO EDW_PREPROD.dbo.MAP_CLM_DRW

     --      ([BE_ID]
     --      ,[START_DATE]
     --      ,[END_DATE]
     --      ,[AUTH_BY]
     --      ,[AUTH_BY_NAME]
     --      ,[AUTHORIZED_BY_CODE]
     --      ,[CLM_TYP]
     --      ,[CLM_TYP_NAME]
     --      ,[CLM_TYPE_CD]
     --      ,[CLM_STAT]
     --      ,[CLM_STAT_NAME]
     --      ,[CLM_STATUS_CD]
     --      ,[DT_LOSS_QUAL]
     --      ,[DT_LOSS_QUAL_NAME]
     --      ,[DT_LOSS_QUAL_CD]
     --      ,[LOSS_CAUSE]
     --      ,[LOSS_CAUSE_NAME]
     --      ,[LOSS_CAUSE_CD]
     --      ,[ORIGIN_BRCH]
     --      ,[ORIGIN_BRCH_NAME]
     --      ,[ORIGIN_BRCH_CD]
     --      ,[SBRGTN]
     --      ,[SBRGTN_NAME]
     --      ,[SBRGTN_CD]
     --      ,[DNL_RSN]
     --      ,[DNL_RSN_NAME]
     --      ,[DNL_RSN_CD]
     --      ,[ACTN]
     --      ,[ACTN_NAME]
     --      ,[ACTN_CD]
     --      ,[INTGRTD_OCC]
     --      ,[INTGRTD_OCC_NAME]
     --      ,[INTGRTD_OCC_CD]
     --      ,[FRST_MVMT_LST_MVD]
     --      ,[FRST_MVMT_LST_MVD_NAME]
     --      ,[FRST_MVMT_LST_MVD_CD]
     --      ,[LOSS_AREA]
     --      ,[LOSS_AREA_NAME]
     --      ,[LOSS_AREA_CD]
     --      ,[NRTV_GRP]
     --      ,[NRTV_GRP_NAME]
     --      ,[NRTV_GRP_CD]
     --      ,[DOC_PATH]
     --      ,[LOSS_ANAL2]
     --      ,[LOSS_ANAL2_NAME]
     --      ,[LOSS_ANAL2_CD]
     --      ,[LOSS_ANAL3]
     --      ,[LOSS_ANAL3_NAME]
     --      ,[LOSS_ANAL3_CD]
     --      ,[LOSS_ANAL4]
     --      ,[LOSS_ANAL4_NAME]
     --      ,[LOSS_ANAL4_CD]
     --      ,[LVL1_CAT]
     --      ,[LVL1_CAT_NAME]
     --      ,[LVL1_CAT_CD]
     --      ,[LVL1_CAT_QUAL]
     --      ,[LVL2_CAT]
     --      ,[LVL2_CAT_NAME]
     --      ,[LVL2_CAT_CD]
     --      ,[LVL2_CAT_QUAL]
     --      ,[LVL3_CAT]
     --      ,[LVL3_CAT_NAME]
     --      ,[LVL3_CAT_CD]
     --      ,[LVL3_CAT_QUAL]
     --      ,[CLM_HNDLR]
     --      ,[CLM_HNDLR_NAME]
     --      ,[CLM_HNDLR_CD]
     --      ,[SCND_MVMT_LST_MVD]
     --      ,[SCND_MVMT_LST_MVD_NAME]
     --      ,[SCND_MVMT_LST_MVD_CD]
     --      ,[THRD_MVMT_LST_MVD]
     --      ,[THRD_MVMT_LST_MVD_NAME]
     --      ,[THRD_MVMT_LST_MVD_CD]
     --      ,[CLAIMANT]
     --      ,[CLAIMANT_NAME]
     --      ,[CLAIMANT_FIRST_NAME]		--	AS per EDW-1863
     --      ,[CLAIMANT_MIDDLE_NAME]		--	AS per EDW-1863
     --      ,[CLAIMANT_LAST_NAME]		--	AS per EDW-1863
     --      ,[CLAIMANT_GENDER]			--	AS per EDW-1446
     --      ,[CLMT_CODE]
     --      ,[CLMT_LGL_NAME]
     --      ,[CLMT_ADDR_LINE5]
     --      ,[CLMT_D_AND_B]
     --      ,[CLMT_DOM_RGN_CD]
     --      ,[CLMT_ADDR_LINE3]
     --      ,[CLMT_ADDR_LINE2]
     --      ,[CLMT_MKT_CAP]
     --      ,[CLMT_DOM_CTRY_CD]
     --      ,[CLMT_SIC_CD]
     --      ,[CLMT_DOM_ST_CD]
     --      ,[CLMT_ADDR_LINE1]
     --      ,[CLMT_DOM_ST_NM]
     --      ,[CLMT_PHONE_NBR]
     --      ,[CLMT_ANN_REV]
     --      ,[CLMT_FORTUNE_500]
     --      ,[CLMT_ADDR_NM]
     --      ,[CLMT_POST_CD]
     --      ,[CLMT_ADDR]
     --      ,[CLMT_DOM_CTRY_NM]
     --      ,[CLMT_NAIC]
     --      ,[CLMT_FAX_NBR]
     --      ,[CLMT_DOM_REG_NM]
     --      ,[CLMT_ADDR_LINE4]
     --      ,[LB]
     --      ,[LB_NAME]
     --      ,[LB_CD]
     --      ,[LB_DOM_RGN_NM]
     --      ,[LB_DOM_RGN_CD]
     --      ,[LB_PHONE_NBR]
     --      ,[LB_DOM_CTRY_CD]
     --      ,[LB_SIC_CD]
     --      ,[LB_FORTUNE_500]
     --      ,[LB_NAIC]
     --      ,[LB_ANN_REV]
     --      ,[LB_DOM_ST_CD]
     --      ,[LB_POSTAL_CD]
     --      ,[LB_LGL_NM]
     --      ,[LB_ADDR_NM]
     --      ,[LB_ADDR_LINE2]
     --      ,[LB_ADDR_LINE1]
     --      ,[LB_MKT_CAP]
     --      ,[LB_ADDR_LINE4]
     --      ,[LB_FAX_NBR]
     --      ,[LB_ADDR]
     --      ,[LB_DOM_CTRY_NM]
     --      ,[LB_DOM_ST_NM]
     --      ,[LB_ADDR_LINE3]
     --      ,[LB_ADDR_LINE5]
     --      ,[LB_D_AND_B]
     --      ,[CA]
     --      ,[CA_NAME]
     --      ,[CA_CD]
     --      ,[CA_ADDR_LINE5]
     --      ,[CA_POSTAL_CD]
     --      ,[CA_ADDR_LINE3]
     --      ,[CA_ADDR_LINE1]
     --      ,[CA_ADDR_NM]
     --      ,[CA_ADDR_LINE4]
     --      ,[CA_DOM_CTRY_NM]
     --      ,[CA_D_AND_B]
     --      ,[CA_SIC_CD]
     --      ,[CA_FAX_NBR]
     --      ,[CA_PHONE_NBR]
     --      ,[CA_ANN_REV]
     --      ,[CA_MKT_CAP]
     --      ,[CA_NAIC]
     --      ,[CA_FORTUNE_500]
     --      ,[CA_ADDR]
     --      ,[CA_ADDR_LINE2]
     --      ,[CA_DOM_ST_NM]
     --      ,[CA_DOM_RGN_CD]
     --      ,[CA_LGL_NM]
     --      ,[CA_DOM_CTRY_CD]
     --      ,[CA_DOM_ST_CD]
     --      ,[CA_DOM_RGN_NM]
     --      ,[HNDL_BRNCH]
     --      ,[HNDL_BRNCH_NAME]
     --      ,[HNDL_BRNCH_CD]
     --      ,[ULU]
     --      ,[ULU_NAME]
     --      ,[ULU_CD]
     --      ,[ULU_FIRST_NM]
     --      ,[ULU_LAST_NM]
     --      ,[ECH]
     --      ,[ECH_NAME]
     --      ,[ECH_FIRST_NM]
     --      ,[ECH_LAST_NM]
     --      ,[ECH_CD]
     --      ,[CLM]
     --      ,[CLM_NAME]
     --      ,[CLM_CD]
     --      ,[DT_LAST_UPDT]
     --      ,[NEXT_RVW_DT]
     --      ,[ADVSD_DT]
     --      ,[LOSS_BRKR_REF2]
     --      ,[DT_LAST_MVMT]
     --      ,[LOSS_BRKR_REF1]
     --      ,[CLAIM_CLOSED_DATE]
     --      ,[EVNT_DT]
     --      ,[ATTCH_DT]
     --      ,[CLM_MSTR_REF]
     --      ,[DT_LOSS_FROM]
     --      ,[DT_LOSS_TO]
     --      ,[DT_LAST_SEEN]
     --      ,[ADVISE_TYPE_QUALIFIER]
     --      ,[CLM_SECT]
     --      ,[CLM_SECT_NAME]
     --      ,[CLM_SECT_CD]
     --      ,[MJR_PART_TYPE_CD]
     --      ,[UA_LN_TYPE]
     --      ,[PART_GRP_NBR]
     --      ,[MJR_PART_TYPE]
     --      ,[MSTR_PLCY_PARENT]
     --      ,[BE_START_DATE]
     --      ,[BE_END_DATE]
     --      ,[SEVERITY_CODE]
     --      ,[SEVERE_REPORTABLE]
     --      ,[INSURANCE_TYPE_DESC]
     --      ,[INSURANCE_TYPE_CODE]
     --      ,[CLAIM_CAUSE_GROUP_CODE]
     --      ,[CLAIM_CAUSE_GROUP_DESC]
     --      ,[LITIGATION_TYPE_DESC]
     --      ,[NATURE_OF_INJURY_DESC]
     --      ,[NATURE_OF_INJURY_GROUP]
     --      ,[NATURE_OF_ALLEGATION]
     --      ,[NATURE_OF_ALLEGATION_GROU]
     --      ,[FILE_TYPE]
     --      ,[INCIDENT_DESC]
     --      ,[CLAIM_SOURCE]
     --      ,[ACCIDENT_DATE]
     --      ,[DATE_REPORTED_TO_DARWIN]
     --      ,[CLAIM_MADE_DATE]
     --      ,[IVOS_PRODUCT]
     --      ,[FINPRODGRP]
     --      ,[CLAIM_ALTERNATE_CAUSE_CODE]
     --      ,[CLAIM_ALTERNATE_CAUSE_DESC]
     --      ,[CLAIM_ALT_CAUSE_GROUP_CODE]
     --      ,[CLAIM_ALT_CAUSE_GROUP_DESC]
     --      ,[EXAMINER1]
     --      ,[CLAIMANTLOSSDESCRIPTION]
     --      ,[INCIDENT_LOCATION_DESC]
     --      ,[LITIGATED]
     --      ,[REPRESENTED]
     --      ,[MASTER_CLAIM_NUMBER]
     --      ,[MASTERCLAIM]
     --      ,[INSURED_STATE]
     --      ,[PER_CLAIM_DEDUCTIBLE]
     --      ,[PER_CLAIM_LIMIT]
     --      ,[AFFILIATE_CLAIM_NUMBER]
     --      ,[ADDUSERID]
     --      ,[ADDUSERNAME]
     --      ,[CLAIMSTPAID]
     --      ,[CLAIMSTPADESC]
     --      ,[ADDTL_CLAIMANT_STATUS_CODE]
     --      ,[ADDTL_CLAIMANT_STATUS_DESC]
     --      ,[CLAIMANT_AFFILIATE_NUMBER]
     --      ,[CLAIMANT_MINOR_COVERAGE]
     --      ,[WAR_HAZARD_STATUS_CODE]
     --      ,[WAR_HAZARD_STATUS_DESC]
     --      ,[WAR_HAZARD_DATE_SUBMITTED]
     --      ,[WAR_HAZARD_DATE_APPROVED]
     --      ,[CLAIMANT_CLASSIFICATION]
     --      ,[AOP_DESC]
     --      ,[DATE_IN_INBOX]
     --      ,[COVERAGE_CONFIRMATION_DESC]
     --      ,[CONTRACT_AGENCY]
     --      ,[CONTRACT_NUMBER]
     --      ,[DUTY_TO_DEFEND_DESC]
     --      ,[CLAIMSMADE_OCCURRENCE]
     --      ,[MEDICAL_CLASHES_FLAG_DESC]
     --      ,[MEDICAL_CLASHES_DESC]
     --      ,[LOCATION_UNIT]
     --      ,[SPECIALTY]
     --      ,[INITIAL_DEMAND]
     --      ,[CLAIMANT_REOPENED_DATE]
     --      ,[DRG_COVERAGE]
     --      ,[EXAMINER2]
     --      ,[EXAMINER3]
     --      ,[DATE_CLAIM_ASSERTED]
     --      ,[INCIDENT_ADDRESS1]
     --      ,[INCIDENT_ADDRESS2]
     --      ,[INCIDENT_CITY]
     --      ,[INCIDENT_STATE]
     --      ,[INCIDENT_ZIP_CODE]
     --      ,[INCIDENT_COUNTY]
		   --,[ACCIDENT_LOSS_TYPE]
		   --,[RPGCERTIFICATEMEMBER]
		   --,[RPGCERTIFICATENUMBER]
		   --,[ACCIDENT_ZIP]
		   --,[LOSS_INDICATOR]
		   --,[ACCIDENT_LOSS_TYPE_CODE]
		   --,[ACCIDENT_LOSS_TYPE_GROUP_CODE]
		   --,[ACCIDENT_LOSS_TYPE_GROUP_DESC]
		   --,[NSMEXAMINERPHONENUMBER]
		   --,[NSMEXAMINEREMAILADDRESS]
		   --,[SSN]
		   --,[BIRTH_DATE]

		   --)

     --   SELECT  'D' + LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS BE_ID ,
     --                   '01/01/2008' AS START_DATE ,
     --                   '12/31/9999' AS END_DATE ,
     --                   'DR_00000' AS AUTH_BY ,
     --                   CAST(LTRIM(RTRIM(EXAMINER)) AS VARCHAR(255)) AS AUTH_BY_NAME ,
     --                   CAST(UPPER('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER)),' ', '')) AS VARCHAR(255)) AS AUTHORIZED_BY_CODE ,
     --                   '7113058' AS CLM_TYP ,
     --                   'Claim' AS CLM_TYP_NAME ,
     --                   '1' AS CLM_TYPE_CD ,
     --                   CASE WHEN CLAIMANT_STATUS_DESC = 'Open' THEN '7113022'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Re-Open'
     --                        THEN '7113026'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Closed'
     --                        THEN '7113030'
     --                   END AS CLM_STAT ,
     --                   CASE WHEN CLAIMANT_STATUS_DESC = 'Open' THEN 'Active'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Re-Open'
     --                        THEN 'Reopened - Active'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Closed'
     --                        THEN 'Finalised'
     --                   END AS CLM_STAT_NAME ,
     --                   CASE WHEN CLAIMANT_STATUS_DESC = 'Open' THEN '1'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Re-Open' THEN '2'
     --                        WHEN CLAIMANT_STATUS_DESC = 'Closed' THEN '4'
     --                   END AS CLM_STATUS_CD ,
     --                   '7152439' AS DT_LOSS_QUAL ,
     --                   'Uncoded' AS DT_LOSS_QUAL_NAME ,
     --                   '-9999' AS DT_LOSS_QUAL_CD ,
     --                   LOSSCAUSE.BE_ID AS LOSS_CAUSE ,
     --                   LOSSCAUSE.BE_NAME AS LOSS_CAUSE_NAME ,
     --                   LOSSCAUSE.LOSS_CAUSE_CD AS LOSS_CAUSE_CD ,
     --                   ORGBRCH.BE_ID AS ORIGIN_BRCH ,
     --                   ORGBRCH.BE_NAME AS ORIGIN_BRCH_NAME ,
     --                   ORGBRCH.ORIGIN_BRCH_CD AS ORIGIN_BRCH_CD ,
     --                   '7203014' AS SBRGTN ,
     --                   'Uncoded' AS SBRGTN_NAME ,
     --                   '-9999' AS SBRGTN_CD ,
     --                   '7152469' AS DNL_RSN ,
     --                   'Uncoded' AS DNL_RSN_NAME ,
     --                   '-9999' AS DNL_RSN_CD ,
     --                   '7085914' ACTN ,
     --                   'Uncoded' ACTN_NAME ,
     --                   '-9999' ACTN_CD ,
     --                   '7155654' AS INTGRTD_OCC ,
     --                   'Uncoded' AS INTGRTD_OCC_NAME ,
     --                   '-9999' AS INTGRTD_OCC_CD ,
     --                   '7153124' AS FRST_MVMT_LST_MVD ,
     --                   'Uncoded' AS FRST_MVMT_LST_MVD_NAME ,
     --                   '-9999' AS FRST_MVMT_LST_MVD_CD ,
     --                   LA.BE_ID AS LOSS_AREA ,
     --                   LA.BE_NAME AS LOSS_AREA_NAME ,
     --                   LA.LOSS_AREA_CD AS LOSS_AREA_CD ,
     --                   '7160714' AS NRTV_GRP ,
     --                   'Uncoded' AS NRTV_GRP_NAME ,
     --                   '-9999' AS NRTV_GRP_CD ,
     --                   'Uncoded' AS DOC_PATH ,
     --                   '7159114' AS LOSS_ANAL2 ,
     --                   'Uncoded' AS LOSS_ANAL2_NAME ,
     --                   '-9999' AS LOSS_ANAL2_CD ,
     --                   '7159144' AS LOSS_ANAL3 ,
     --                   'Uncoded' AS LOSS_ANAL3_NAME ,
     --                   '-9999' AS LOSS_ANAL3_CD ,
     --                   '7159164' AS LOSS_ANAL4 ,
     --                   'Uncoded' AS LOSS_ANAL4_NAME ,
     --                   '-9999' AS LOSS_ANAL4_CD ,
     --                   LVL1.BE_ID AS LVL1_CAT ,
     --                   LVL1.BE_NAME AS LVL1_CAT_NAME ,
     --                   LVL1.LVL1_CAT_CD AS LVL1_CAT_CD ,
     --                   LVL1.LVL1_CAT_QUAL AS LVL1_CAT_QUAL ,
     --                   LVL2.BE_ID AS LVL2_CAT ,
     --                   LVL2.BE_NAME AS LVL2_CAT_NAME ,
     --                   LVL2.LVL2_CAT_CD AS LVL2_CAT_CD ,
     --                   LVL2.LVL2_CAT_QUAL AS LVL2_CAT_QUAL ,
     --                   LVL3.BE_ID AS LVL3_CAT ,
     --                   LVL3.BE_NAME AS LVL3_CAT_NAME ,
     --                   LVL3.LVL3_CAT_CD AS LVL3_CAT_CD ,
     --                   LVL3.LVL3_CAT_QUAL AS LVL3_CAT_QUAL ,
     --                   'DR_00000' AS CLM_HNDLR ,
     --                   CAST(LTRIM(RTRIM(EXAMINER)) AS VARCHAR(255)) AS CLM_HNDLR_NAME ,
     --                   CAST(UPPER('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER)),' ', '')) AS VARCHAR(255)) AS CLM_HNDLR_CD ,
     --                   '7202794' AS SCND_MVMT_LST_MVD ,
     --                   'Uncoded' AS SCND_MVMT_LST_MVD_NAME ,
     --                   '-9999' AS SCND_MVMT_LST_MVD_CD ,
     --                   '7203044' AS THRD_MVMT_LST_MVD ,
     --                   'Uncoded' AS THRD_MVMT_LST_MVD_NAME ,
     --                   '-9999' AS THRD_MVMT_LST_MVD_CD ,
     --                   CLMNT.BE_ID AS CLAIMANT ,
     --                   CLMNT.BE_NAME AS CLAIMANT_NAME ,
     --                   MAS.[FIRST_NAME]  AS CLAIMANT_FIRST_NAME ,		--	AS per EDW-1863
     --                   MAS.[MIDDLE_NAME] AS CLAIMANT_MIDDLE_NAME ,		--	AS per EDW-1863
     --                   MAS.[LAST_NAME] AS CLAIMANT_LAST_NAME ,			--	AS per EDW-1863
     --                   MAS.[SEX] AS CLAIMANT_GENDER ,					--	AS per EDW-1446
     --                   CLMNT.CLMT_CODE AS CLMT_CODE ,
     --                   CLMNT.CLMT_LGL_NAME AS CLMT_LGL_NAME ,
     --                   CLMNT.CLMT_ADDR_LINE5 AS CLMT_ADDR_LINE5 ,
     --                   CLMNT.CLMT_D_AND_B AS CLMT_D_AND_B ,
     --                   CLMNT.CLMT_DOM_RGN_CD AS CLMT_DOM_RGN_CD ,
     --                   CLMNT.CLMT_ADDR_LINE3 AS CLMT_ADDR_LINE3 ,
     --                   CLMNT.CLMT_ADDR_LINE2 AS CLMT_ADDR_LINE2 ,
     --                   CLMNT.CLMT_MKT_CAP AS CLMT_MKT_CAP ,
     --                   CLMNT.CLMT_DOM_CTRY_CD AS CLMT_DOM_CTRY_CD ,
     --                   CLMNT.CLMT_SIC_CD AS CLMT_SIC_CD ,
     --                   CLMNT.CLMT_DOM_ST_CD AS CLMT_DOM_ST_CD ,
     --                   CLMNT.CLMT_ADDR_LINE1 AS CLMT_ADDR_LINE1 ,
     --                   CLMNT.CLMT_DOM_ST_NM AS CLMT_DOM_ST_NM ,
     --                   CLMNT.CLMT_PHONE_NBR AS CLMT_PHONE_NBR ,
     --                   CLMNT.CLMT_ANN_REV AS CLMT_ANN_REV ,
     --                   CLMNT.CLMT_FORTUNE_500 AS CLMT_FORTUNE_500 ,
     --                   CLMNT.CLMT_ADDR_NM AS CLMT_ADDR_NM ,
     --                   CLMNT.CLMT_POST_CD AS CLMT_POST_CD ,
     --                   CLMNT.CLMT_ADDR AS CLMT_ADDR ,
     --                   CLMNT.CLMT_DOM_CTRY_NM AS CLMT_DOM_CTRY_NM ,
     --                   CLMNT.CLMT_NAIC AS CLMT_NAIC ,
     --                   CLMNT.CLMT_FAX_NBR AS CLMT_FAX_NBR ,
     --                   CLMNT.CLMT_DOM_REG_NM AS CLMT_DOM_REG_NM ,
     --                   CLMNT.CLMT_ADDR_LINE4 AS CLMT_ADDR_LINE4 ,
     --                   BRKR.BE_ID AS LB ,
     --                   BRKR.BE_NAME AS LB_NAME ,
     --                   BRKR_CD AS LB_CD ,
     --                   BRKR.BRKR_REG AS LB_DOM_RGN_NM ,
     --                   '' AS LB_DOM_RGN_CD , -- Not in reporting layer and doesn't exist in Broker table
     --                   BRKR.BRKR_PHONE_NBR AS LB_PHONE_NBR ,
     --                   '' AS LB_DOM_CTRY_CD ,
     --                   'Uncoded' AS LB_SIC_CD ,
     --                   BRKR.BRKR_FORTUNE_500 AS LB_FORTUNE_500 ,
     --                   BRKR.BRKR_NAIC AS LB_NAIC ,
     --                   BRKR.BRKR_ANN_REV AS LB_ANN_REV ,
     --                   '' AS LB_DOM_ST_CD ,
     --                   BRKR.BRKR_POSTAL_CD AS LB_POSTAL_CD ,
     --                   BRKR.BRKR_LEGAL_NM AS LB_LGL_NM ,
     --                   BRKR.BRKR_ADDR_NM AS LB_ADDR_NM ,
     --                   BRKR.BRKR_ADDR_LN_2 AS LB_ADDR_LINE2 ,
     --                   BRKR.BRKR_ADDR_LN_1 AS LB_ADDR_LINE1 ,
     --                   BRKR.BRKR_MKT_CAP AS LB_MKT_CAP ,
     --                   BRKR.BRKR_ADDR_LN_4 AS LB_ADDR_LINE4 ,
     --                   BRKR.BRKR_FAX_NBR AS LB_FAX_NBR ,
     --                   BRKR.BRKR_ADDR AS LB_ADDR ,
     --                   BRKR.BRKR_CTRY AS LB_DOM_CTRY_NM ,
     --                   BRKR.BRKR_ST AS LB_DOM_ST_NM ,
     --                   BRKR.BRKR_ADDR_LN_3 AS LB_ADDR_LINE3 ,
     --                   BRKR.BRKR_ADDR_LN_5 AS LB_ADDR_LINE5 ,
     --                   BRKR.BRKR_D_AND_B AS LB_D_AND_B ,
     --                   ASSRD.old_BE_ID AS CA ,
     --                   ASSRD.BE_NAME AS CA_NAME ,
     --                   ASSRD.ASSRD_CD AS CA_CD ,
     --                   ASSRD.ASSRD_ADDR_5 AS CA_ADDR_LINE5 ,
     --                   ASSRD.ASSRD_POSTAL_CD AS CA_POSTAL_CD ,
     --                   ASSRD.ASSRD_ADDR_3 AS CA_ADDR_LINE3 ,
     --                   ASSRD.ASSRD_ADDR_1 AS CA_ADDR_LINE1 ,
     --                   ASSRD.ASSRD_ADDR_NM AS CA_ADDR_NM ,
     --                   ASSRD.ASSRD_ADDR_4 AS CA_ADDR_LINE4 ,
     --                   ASSRD.ASSRD_CTRY AS CA_DOM_CTRY_NM ,
     --                   ASSRD.ASSRD_D_AND_B AS CA_D_AND_B ,
     --                   'Uncoded' AS CA_SIC_CD ,
     --                   ASSRD.ASSRD_FAX_NBR AS CA_FAX_NBR ,
     --                   ASSRD.ASSRD_PHONE_NBR AS CA_PHONE_NBR ,
     --                   ASSRD.ASSRD_ANN_REV AS CA_ANN_REV ,
     --                   ASSRD.ASSRD_MKT_CAP AS CA_MKT_CAP ,
     --                   ASSRD.ASSRD_NAIC AS CA_NAIC ,
     --                   ASSRD.ASSRD_FORTUNE_500 AS CA_FORTUNE_500 ,
     --                   ASSRD.ASSRD_ADDR AS CA_ADDR ,
     --                   ASSRD.ASSRD_ADDR_2 AS CA_ADDR_LINE2 ,
     --                   ASSRD.ASSRD_ST AS CA_DOM_ST_NM ,
     --                   '' AS CA_DOM_RGN_CD ,
     --                   ASSRD.ASSRD_LEGAL_NM AS CA_LGL_NM ,
     --                   '' AS CA_DOM_CTRY_CD ,
     --                   '' AS CA_DOM_ST_CD ,
     --                   ASSRD.ASSRD_REG AS CA_DOM_RGN_NM ,
     --                   HBRCH.BE_ID AS HNDL_BRNCH ,
     --                   HBRCH.BE_NAME AS HNDL_BRNCH_NAME ,
     --                   HBRCH.HNDL_BRNCH_CD AS HNDL_BRNCH_CD ,
     --                   'DR_00000' AS ULU ,
     --                   LTRIM(RTRIM(EXAMINER)) AS ULU_NAME ,
     --                   UPPER('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER)), ' ', '')) AS ULU_CD ,
     --                   LEFT(LTRIM(RTRIM(EXAMINER)),CHARINDEX(' ', LTRIM(RTRIM(EXAMINER))) - 1) AS ULU_FIRST_NM ,
     --                   RIGHT(LTRIM(RTRIM(EXAMINER)),LEN(LTRIM(RTRIM(EXAMINER))) - CHARINDEX(' ',LTRIM(RTRIM(EXAMINER)))) AS ULU_LAST_NM ,
     --                   UW AS ECH ,
     --                   UW_NAME AS ECH_NAME ,
     --                   UW_FIRST_NM AS ECH_FIRST_NM ,
     --                   UW_LAST_NM AS ECH_LAST_NM ,
     --                   UW_CD AS ECH_CD ,
     --                   'D' + LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS CLM ,
     --                   LEFT(LTRIM(RTRIM(ISNULL(INCIDENT_NAME, CLM.[CLAIMANT_NAME]))),100) AS CLM_NAME ,
     --                   LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS CLM_CD ,
     --                   DATE_LAST_UPDATED AS DT_LAST_UPDT ,
     --                   NEXTREVIEWDATE AS NEXT_RVW_DT ,
     --                   INSURER_REPORTED_DATE AS ADVSD_DT ,
     --                   'Uncoded' AS LOSS_BRKR_REF2 ,
     --                   CLAIM_MADE_DATE AS DT_LAST_MVMT ,
     --                   'Uncoded' AS LOSS_BRKR_REF1 ,
     --                   CAST(CLOSED_DATE AS DATETIME) AS CLAIM_CLOSED_DATE ,
     --                   INCIDENT_DATE AS EVNT_DT ,
     --                   CAST(CLM.[ADD_DATE] AS DATETIME) AS ATTCH_DT ,
     --                   LTRIM(RTRIM(CLAIMNO)) AS CLM_MSTR_REF ,
     --                   ACCIDENTDATE AS DT_LOSS_FROM ,
     --                   ACCIDENTDATE AS DT_LOSS_TO ,
     --                   CAST('01/01/1900' AS DATETIME) AS DT_LAST_SEEN ,
     --                   'Uncoded' AS ADVISE_TYPE_QUALIFIER ,
     --                   'D' + LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS CLM_SECT ,
     --                   'Darwin Claim Section' AS CLM_SECT_NAME ,
     --                   'D' + LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS CLM_SECT_CD ,
     --                   '-9999' AS MJR_PART_TYPE_CD ,
     --                   'Uncoded' AS UA_LN_TYPE ,
     --                   'Uncoded' AS PART_GRP_NBR ,
     --                   'Uncoded' AS MJR_PART_TYPE ,
     --                   CASE WHEN SUBID_EDW LIKE 'DCLM%' THEN SUBID_EDW ELSE 'D' + SUBID_EDW END AS MSTR_PLCY_PARENT ,
     --                   '01/01/2008' AS BE_START_DATE ,
     --                   '12/31/9999' AS BE_END_DATE ,
     --                   SEVERITY AS SEVERITY_CODE ,
     --                   SEVEREREPORTABLE AS SEVERE_REPORTABLE ,
     --                   INSURANCE_TYPE_DESC ,
     --                   INSURANCE_TYPE_CODE ,
     --                   CLAIM_CAUSE_GROUP_CODE ,
     --                   CLAIM_CAUSE_GROUP_DESC ,
     --                   LITIGATION_TYPE_DESC ,
     --                   NATURE_OF_INJURY_DESC ,
     --                   NATURE_OF_INJURY_GROUP ,
     --                   NATURE_OF_ALLEGATION ,
     --                   NATURE_OF_ALLEGATION_GROUP AS NATURE_OF_ALLEGATION_GROU ,
     --                   FILETYPE AS FILE_TYPE ,
     --                   INCIDENT_DESC ,
     --                   'iVOS' AS CLAIM_SOURCE ,
     --                   ACCIDENTDATE AS ACCIDENT_DATE ,
     --                   DATE_REPORTED_TO_DARWIN ,
     --                   CLAIM_MADE_DATE ,
     --                   IVOS_PRODUCT ,
     --                   FINPRODGRP ,
     --                   CLAIM_ALTERNATE_CAUSE_CODE ,
     --                   CLAIM_ALTERNATE_CAUSE_DESC ,
     --                   CLAIM_ALT_CAUSE_GROUP_CODE ,
     --                   CLAIM_ALT_CAUSE_GROUP_DESC ,
     --                   EXAMINER1 ,
     --                   CLAIMANTLOSSDESCRIPTION ,
     --                   INCIDENT_LOCATION_DESC ,
     --                   LITIGATED ,
     --                   REPRESENTED ,
     --                   MASTER_CLAIM_NUMBER ,
     --                   MASTERCLAIM ,
     --                   LEFT(INSURED_STATE, 10) AS INSURED_STATE ,
     --                   PER_CLAIM_DEDUCTIBLE ,
     --                   PER_CLAIM_LIMIT ,
     --                   AFFILIATE_CLAIM_NUMBER ,
     --                   ADDUSERID ,
     --                   ADDUSERNAME ,
     --                   CLAIMSTPAID ,
     --                   CLAIMSTPADESC ,
     --                   ADDTL_CLAIMANT_STATUS_CODE ,
     --                   ADDTL_CLAIMANT_STATUS_DESC ,
     --                   CLAIMANT_AFFILIATE_NUMBER ,
     --                   CLAIMANT_MINOR_COVERAGE ,
     --                   WAR_HAZARD_STATUS_CODE ,
     --                   WAR_HAZARD_STATUS_DESC ,
     --                   WAR_HAZARD_DATE_SUBMITTED ,
     --                   WAR_HAZARD_DATE_APPROVED ,
     --                   CLAIMANT_CLASSIFICATION ,
     --                   AOP_DESC ,
     --                   DATE_IN_INBOX ,
     --                   COVERAGE_CONFIRMATION_DESC ,
     --                   CONTRACT_AGENCY ,
     --                   CONTRACT_NUMBER ,
     --                   DUTY_TO_DEFEND_DESC ,
     --                   CLAIMSMADE_OCCURRENCE ,
     --                   MEDICAL_CLASHES_FLAG_DESC ,
     --                   MEDICAL_CLASHES_DESC ,
     --                   LOCATION_UNIT ,
     --                   SPECIALTY ,
     --                   INITIAL_DEMAND ,
     --                   CLAIMANT_REOPENED_DATE ,
     --                   DRG_COVERAGE ,
					--	EXAMINER2 ,
					--	EXAMINER3 ,
					--	DATE_CLAIM_ASSERTED ,
     --                   CLM.INCIDENT_ADDRESS1 ,
     --                   CLM.INCIDENT_ADDRESS2 ,
					--	CLM.INCIDENT_CITY ,
					--	CLM.CLAIMSTATE ,
					--	CLM.INCIDENT_ZIP_CODE ,
					--	CLM.INCIDENT_COUNTY ,
					--	CLM.ACCIDENT_LOSS_TYPE,
					--	CLM.RPGCERTIFICATEMEMBER,
					--	CLM.RPGCERTIFICATENUMBER,
					--	CLM.ACCIDENT_ZIP,
					--	CLM.LOSS_INDICATOR,
					--	CLM.ACCIDENT_LOSS_TYPE_CODE,
					--	CLM.ACCIDENT_LOSS_TYPE_GROUP_CODE,
					--	CLM.ACCIDENT_LOSS_TYPE_GROUP_DESC,
					--	CLM.NSMEXAMINERPHONENUMBER,
					--	CLM.NSMEXAMINEREMAILADDRESS,
					--	CLM.SSN,
					--	CLM.BIRTH_DATE

     --           FROM    SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER AS CLM
     --                   INNER JOIN SRC_DRW_DB.dbo.MAP_POLICY_CLAIM AS MP ON CLM.SUBID_EDW = MP.SUBID COLLATE DATABASE_DEFAULT
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_LOSS_CAUSE AS LOSSCAUSE ON CLM.CLAIM_CAUSE_CODE_EDW = LOSSCAUSE.LOSS_CAUSE_CD COLLATE DATABASE_DEFAULT
     --                                                         AND LOSSCAUSE.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_HNDL_BRNCH AS HBRCH ON CLM.HANDLINGBRANCH = HBRCH.HNDL_BRNCH_CD COLLATE DATABASE_DEFAULT
     --                                                         AND HBRCH.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_CLAIMANT AS CLMNT ON CLM.CLAIMANT_ID_EDW = CLMNT.CLMT_CODE COLLATE DATABASE_DEFAULT
     --                                                         AND CLMNT.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_BRKR AS BRKR ON MP.BRKR = BRKR.BE_ID COLLATE DATABASE_DEFAULT
     --                                                         AND BRKR.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.cognos.ATT_ASSRD AS ASSRD ON MP.ASSRD = ASSRD.old_BE_ID COLLATE DATABASE_DEFAULT
     --                                                         AND ASSRD.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_LOSS_AREA AS LA ON CASE
     --                                                         WHEN CLM.ACCIDENT_STATE IN (
     --                                                         '-9999', 'MISC' )
     --                                                         AND CLM.CLAIMCOUNTRY NOT IN (
     --                                                         '-9999', 'USA' )
     --                                                         THEN CLM.CLAIMCOUNTRY
     --                                                         ELSE CLM.ACCIDENT_STATE
     --                                                         END = LA.LOSS_AREA_CD COLLATE DATABASE_DEFAULT
     --                                                         AND LA.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_ORIGIN_BRCH AS ORGBRCH ON CLM.HANDLINGBRANCH = ORGBRCH.ORIGIN_BRCH_CD COLLATE DATABASE_DEFAULT
     --                                                         AND ORGBRCH.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_LVL3_CAT AS LVL3 ON CLM.CATASTROPHE_CODE_EDW = LVL3.LVL3_CAT_CD COLLATE DATABASE_DEFAULT
     --                                                         AND LVL3.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_LVL2_CAT AS LVL2 ON CLM.CATASTROPHE_CODE_EDW_L2 = LVL2.LVL2_CAT_CD COLLATE DATABASE_DEFAULT
     --                                                         AND LVL2.END_DATE = '12/31/9999'
     --                   INNER JOIN EDW_PREPROD.dbo.ATT_LVL1_CAT AS LVL1 ON LTRIM(RTRIM(CLM.CATASTROPHE_CODE_EDW_L1)) = LVL1.LVL1_CAT_CD COLLATE DATABASE_DEFAULT
     --                                                         AND LVL1.END_DATE = '12/31/9999'
					--	INNER JOIN [SRC_DRW_DB].[dbo].[V_EDW_CLAIMANT_MASTER] MAS
					--		ON CLM.[CLAIM_ID] = MAS.[CLAIM_ID]
					--		AND CLM.[CLAIMANT_ID] = MAS.[CLAIMANT_ID];

     --   UPDATE  EDW_PREPROD.dbo.MAP_CLM_DRW
     --   SET     AUTHORIZED_BY_CODE = 'DRW_MAKERLIND'
     --   WHERE   AUTHORIZED_BY_CODE LIKE '%AKERLIND';

     --   UPDATE  EDW_PREPROD.dbo.MAP_CLM_DRW
     --   SET     PTSD_FLAG = CLMNT.PTSD_FLAG
     --   FROM    EDW_PREPROD.dbo.MAP_CLM_DRW CLM
     --           INNER JOIN SRC_DRW_DB.dbo.V_EDW_CLAIMANT_MASTER CLMNT ON SUBSTRING(CLM.CLMT_CODE,
     --                                                         5, 11) = CLMNT.CLAIMANT_ID COLLATE DATABASE_DEFAULT;

     --   ALTER INDEX ALL ON EDW_PREPROD.dbo.MAP_CLM_DRW
     --   REBUILD WITH (FILLFACTOR = 80, SORT_IN_TEMPDB = ON, MAXDOP = 8);
/*************END DISABLE FOR EDW 2*************/		

		
    /*
        INSERT  INTO EDW_PREPROD.dbo.MAP_CLM_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [AUTH_BY] ,
                  [AUTH_BY_NAME] ,
                  [AUTHORIZED_BY_CODE] ,
                  [CLM_TYP] ,
                  [CLM_TYP_NAME] ,
                  [CLM_TYPE_CD] ,
                  [CLM_STAT] ,
                  [CLM_STAT_NAME] ,
                  [CLM_STATUS_CD] ,
                  [DT_LOSS_QUAL] ,
                  [DT_LOSS_QUAL_NAME] ,
                  [DT_LOSS_QUAL_CD] ,
                  [LOSS_CAUSE] ,
                  [LOSS_CAUSE_NAME] ,
                  [LOSS_CAUSE_CD] ,
                  [ORIGIN_BRCH] ,
                  [ORIGIN_BRCH_NAME] ,
                  [ORIGIN_BRCH_CD] ,
                  [SBRGTN] ,
                  [SBRGTN_NAME] ,
                  [SBRGTN_CD] ,
                  [DNL_RSN] ,
                  [DNL_RSN_NAME] ,
                  [DNL_RSN_CD] ,
                  [ACTN] ,
                  [ACTN_NAME] ,
                  [ACTN_CD] ,
                  [INTGRTD_OCC] ,
                  [INTGRTD_OCC_NAME] ,
                  [INTGRTD_OCC_CD] ,
                  [FRST_MVMT_LST_MVD] ,
                  [FRST_MVMT_LST_MVD_NAME] ,
                  [FRST_MVMT_LST_MVD_CD] ,
                  [LOSS_AREA] ,
                  [LOSS_AREA_NAME] ,
                  [LOSS_AREA_CD] ,
                  [NRTV_GRP] ,
                  [NRTV_GRP_NAME] ,
                  [NRTV_GRP_CD] ,
                  [DOC_PATH] ,
                  [LOSS_ANAL2] ,
                  [LOSS_ANAL2_NAME] ,
                  [LOSS_ANAL2_CD] ,
                  [LOSS_ANAL3] ,
                  [LOSS_ANAL3_NAME] ,
                  [LOSS_ANAL3_CD] ,
                  [LOSS_ANAL4] ,
                  [LOSS_ANAL4_NAME] ,
                  [LOSS_ANAL4_CD] ,
                  [LVL1_CAT] ,
                  [LVL1_CAT_NAME] ,
                  [LVL1_CAT_CD] ,
                  [LVL1_CAT_QUAL] ,
                  [LVL2_CAT] ,
                  [LVL2_CAT_NAME] ,
                  [LVL2_CAT_CD] ,
                  [LVL2_CAT_QUAL] ,
                  [LVL3_CAT] ,
                  [LVL3_CAT_NAME] ,
                  [LVL3_CAT_CD] ,
                  [LVL3_CAT_QUAL] ,
                  [CLM_HNDLR] ,
                  [CLM_HNDLR_NAME] ,
                  [CLM_HNDLR_CD] ,
                  [SCND_MVMT_LST_MVD] ,
                  [SCND_MVMT_LST_MVD_NAME] ,
                  [SCND_MVMT_LST_MVD_CD] ,
                  [THRD_MVMT_LST_MVD] ,
                  [THRD_MVMT_LST_MVD_NAME] ,
                  [THRD_MVMT_LST_MVD_CD] ,
                  [CLAIMANT] ,
                  [CLAIMANT_NAME] ,
				  [CLAIMANT_FIRST_NAME] ,		--	AS per EDW-1863
				  [CLAIMANT_MIDDLE_NAME] ,		--	AS per EDW-1863
				  [CLAIMANT_LAST_NAME] ,		--	AS per EDW-1863
				  [CLAIMANT_GENDER] ,			--	AS per EDW-1446
                  [CLMT_CODE] ,
                  [CLMT_LGL_NAME] ,
                  [CLMT_ADDR_LINE5] ,
                  [CLMT_D_AND_B] ,
                  [CLMT_DOM_RGN_CD] ,
                  [CLMT_ADDR_LINE3] ,
                  [CLMT_ADDR_LINE2] ,
                  [CLMT_MKT_CAP] ,
                  [CLMT_DOM_CTRY_CD] ,
                  [CLMT_SIC_CD] ,
                  [CLMT_DOM_ST_CD] ,
                  [CLMT_ADDR_LINE1] ,
                  [CLMT_DOM_ST_NM] ,
                  [CLMT_PHONE_NBR] ,
                  [CLMT_ANN_REV] ,
                  [CLMT_FORTUNE_500] ,
                  [CLMT_ADDR_NM] ,
                  [CLMT_POST_CD] ,
                  [CLMT_ADDR] ,
                  [CLMT_DOM_CTRY_NM] ,
                  [CLMT_NAIC] ,
                  [CLMT_FAX_NBR] ,
                  [CLMT_DOM_REG_NM] ,
                  [CLMT_ADDR_LINE4] ,
                  [LB] ,
                  [LB_NAME] ,
                  [LB_CD] ,
                  [LB_DOM_RGN_NM] ,
                  [LB_DOM_RGN_CD] ,
                  [LB_PHONE_NBR] ,
                  [LB_DOM_CTRY_CD] ,
                  [LB_SIC_CD] ,
                  [LB_FORTUNE_500] ,
                  [LB_NAIC] ,
                  [LB_ANN_REV] ,
                  [LB_DOM_ST_CD] ,
                  [LB_POSTAL_CD] ,
                  [LB_LGL_NM] ,
                  [LB_ADDR_NM] ,
                  [LB_ADDR_LINE2] ,
                  [LB_ADDR_LINE1] ,
                  [LB_MKT_CAP] ,
                  [LB_ADDR_LINE4] ,
                  [LB_FAX_NBR] ,
                  [LB_ADDR] ,
                  [LB_DOM_CTRY_NM] ,
                  [LB_DOM_ST_NM] ,
                  [LB_ADDR_LINE3] ,
                  [LB_ADDR_LINE5] ,
                  [LB_D_AND_B] ,
                  [CA] ,
                  [CA_NAME] ,
                  [CA_CD] ,
                  [CA_ADDR_LINE5] ,
                  [CA_POSTAL_CD] ,
                  [CA_ADDR_LINE3] ,
                  [CA_ADDR_LINE1] ,
                  [CA_ADDR_NM] ,
                  [CA_ADDR_LINE4] ,
                  [CA_DOM_CTRY_NM] ,
                  [CA_D_AND_B] ,
                  [CA_SIC_CD] ,
                  [CA_FAX_NBR] ,
                  [CA_PHONE_NBR] ,
                  [CA_ANN_REV] ,
                  [CA_MKT_CAP] ,
                  [CA_NAIC] ,
                  [CA_FORTUNE_500] ,
                  [CA_ADDR] ,
                  [CA_ADDR_LINE2] ,
                  [CA_DOM_ST_NM] ,
                  [CA_DOM_RGN_CD] ,
                  [CA_LGL_NM] ,
                  [CA_DOM_CTRY_CD] ,
                  [CA_DOM_ST_CD] ,
                  [CA_DOM_RGN_NM] ,
                  [HNDL_BRNCH] ,
                  [HNDL_BRNCH_NAME] ,
                  [HNDL_BRNCH_CD] ,
                  [ULU] ,
                  [ULU_NAME] ,
                  [ULU_CD] ,
                  [ULU_FIRST_NM] ,
                  [ULU_LAST_NM] ,
                  [ECH] ,
                  [ECH_NAME] ,
                  [ECH_CD] ,
                  [ECH_FIRST_NM] ,
                  [ECH_LAST_NM] ,
                  [CLM] ,
                  [CLM_NAME] ,
                  [CLM_CD] ,
                  [DT_LAST_UPDT] ,
                  [NEXT_RVW_DT] ,
                  [ADVSD_DT] ,
                  [LOSS_BRKR_REF2] ,
                  [DT_LAST_MVMT] ,
                  [LOSS_BRKR_REF1] ,
                  [CLAIM_CLOSED_DATE] ,
                  [EVNT_DT] ,
                  [ATTCH_DT] ,
                  [CLM_MSTR_REF] ,
                  [DT_LOSS_FROM] ,
                  [DT_LOSS_TO] ,
                  [DT_LAST_SEEN] ,
                  [ADVISE_TYPE_QUALIFIER] ,
                  [CLM_SECT] ,
                  [CLM_SECT_NAME] ,
                  [CLM_SECT_CD] ,
                  [MJR_PART_TYPE_CD] ,
                  [UA_LN_TYPE] ,
                  [PART_GRP_NBR] ,
                  [MJR_PART_TYPE] ,
                  [MSTR_PLCY_PARENT] ,
                  [BE_START_DATE] ,
                  [BE_END_DATE] ,
                  [SEVERITY_CODE] ,
                  [SEVERE_REPORTABLE] ,
                  [INSURANCE_TYPE_DESC] ,
                  [INSURANCE_TYPE_CODE] ,
                  [CLAIM_CAUSE_GROUP_CODE] ,
                  [CLAIM_CAUSE_GROUP_DESC] ,
                  [LITIGATION_TYPE_DESC] ,
                  [NATURE_OF_INJURY_DESC] ,
                  [NATURE_OF_INJURY_GROUP] ,
                  [NATURE_OF_ALLEGATION] ,
                  [NATURE_OF_ALLEGATION_GROU] ,
                  [FILE_TYPE] ,
                  [INCIDENT_DESC] ,
                  [CLAIM_SOURCE] ,
                  [ACCIDENT_DATE] ,
                  [DATE_REPORTED_TO_DARWIN] ,
                  [CLAIM_MADE_DATE] ,
                  [LITIGATED] ,
                  [REPRESENTED] ,
                  [MASTER_CLAIM_NUMBER] ,
                  [MASTERCLAIM] ,
                  [INSURED_STATE]					
                )
                SELECT  CLM.BE_ID ,
						CLM.START_DATE ,
						CLM.END_DATE ,
						CLM.AUTH_BY ,
						CLM.AUTH_BY_NAME ,
						CLM.AUTHORIZED_BY_CODE ,
						CLM.CLM_TYP ,
						CLM.CLM_TYP_NAME ,
						CLM.CLM_TYPE_CD ,
						CLM.CLM_STAT ,
						CLM.CLM_STAT_NAME ,
						CLM.CLM_STATUS_CD ,
						CLM.DT_LOSS_QUAL ,
						CLM.DT_LOSS_QUAL_NAME ,
						CLM.DT_LOSS_QUAL_CD ,
						CLM.LOSS_CAUSE ,
						CLM.LOSS_CAUSE_NAME ,
						CLM.LOSS_CAUSE_CD ,
						CLM.ORIGIN_BRCH ,
						CLM.ORIGIN_BRCH_NAME ,
						CLM.ORIGIN_BRCH_CD ,
						CLM.SBRGTN ,
						CLM.SBRGTN_NAME ,
						CLM.SBRGTN_CD ,
						CLM.DNL_RSN ,
						CLM.DNL_RSN_NAME ,
						CLM.DNL_RSN_CD ,
						CLM.ACTN ,
						CLM.ACTN_NAME ,
						CLM.ACTN_CD ,
						CLM.INTGRTD_OCC ,
						CLM.INTGRTD_OCC_NAME ,
						CLM.INTGRTD_OCC_CD ,
						CLM.FRST_MVMT_LST_MVD ,
						CLM.FRST_MVMT_LST_MVD_NAME ,
						CLM.FRST_MVMT_LST_MVD_CD ,
						CLM.LOSS_AREA ,
						CLM.LOSS_AREA_NAME ,
						CLM.LOSS_AREA_CD ,
						CLM.NRTV_GRP ,
						CLM.NRTV_GRP_NAME ,
						CLM.NRTV_GRP_CD ,
						CLM.DOC_PATH ,
						CLM.LOSS_ANAL2 ,
						CLM.LOSS_ANAL2_NAME ,
						CLM.LOSS_ANAL2_CD ,
						CLM.LOSS_ANAL3 ,
						CLM.LOSS_ANAL3_NAME ,
						CLM.LOSS_ANAL3_CD ,
						CLM.LOSS_ANAL4 ,
						CLM.LOSS_ANAL4_NAME ,
						CLM.LOSS_ANAL4_CD ,
						CLM.LVL1_CAT ,
						CLM.LVL1_CAT_NAME ,
						CLM.LVL1_CAT_CD ,
						CLM.LVL1_CAT_QUAL ,
						CLM.LVL2_CAT ,
						CLM.LVL2_CAT_NAME ,
						CLM.LVL2_CAT_CD ,
						CLM.LVL2_CAT_QUAL ,
						CLM.LVL3_CAT ,
						CLM.LVL3_CAT_NAME ,
						CLM.LVL3_CAT_CD ,
						CLM.LVL3_CAT_QUAL ,
						CLM.CLM_HNDLR ,
						CLM.CLM_HNDLR_NAME ,
						CLM.CLM_HNDLR_CD ,
						CLM.SCND_MVMT_LST_MVD ,
						CLM.SCND_MVMT_LST_MVD_NAME ,
						CLM.SCND_MVMT_LST_MVD_CD ,
						CLM.THRD_MVMT_LST_MVD ,
						CLM.THRD_MVMT_LST_MVD_NAME ,
						CLM.THRD_MVMT_LST_MVD_CD ,
						CLM.CLAIMANT ,
						CLM.CLAIMANT_NAME ,
						MAS.[FIRST_NAME] AS [CLAIMANT_FIRST_NAME] ,			--	AS per EDW-1863
						MAS.[MIDDLE_NAME] AS [CLAIMANT_MIDDLE_NAME] ,		--	AS per EDW-1863
						MAS.[LAST_NAME] AS [CLAIMANT_LAST_NAME] ,			--	AS per EDW-1863
						MAS.[SEX] AS [CLAIMANT_GENDER] ,					--	AS per EDW-1446
						CLM.CLMT_CODE ,
						CLM.CLMT_LGL_NAME ,
						CLM.CLMT_ADDR_LINE5 ,
						CLM.CLMT_D_AND_B ,
						CLM.CLMT_DOM_RGN_CD ,
						CLM.CLMT_ADDR_LINE3 ,
						CLM.CLMT_ADDR_LINE2 ,
						CLM.CLMT_MKT_CAP ,
						CLM.CLMT_DOM_CTRY_CD ,
						CLM.CLMT_SIC_CD ,
						CLM.CLMT_DOM_ST_CD ,
						CLM.CLMT_ADDR_LINE1 ,
						CLM.CLMT_DOM_ST_NM ,
						CLM.CLMT_PHONE_NBR ,
						CLM.CLMT_ANN_REV ,
						CLM.CLMT_FORTUNE_500 ,
						CLM.CLMT_ADDR_NM ,
						CLM.CLMT_POST_CD ,
						CLM.CLMT_ADDR ,
						CLM.CLMT_DOM_CTRY_NM ,
						CLM.CLMT_NAIC ,
						CLM.CLMT_FAX_NBR ,
						CLM.CLMT_DOM_REG_NM ,
						CLM.CLMT_ADDR_LINE4 ,
						CLM.LB ,
						CLM.LB_NAME ,
						CLM.LB_CD ,
						CLM.LB_DOM_RGN_NM ,
						CLM.LB_DOM_RGN_CD ,
						CLM.LB_PHONE_NBR ,
						CLM.LB_DOM_CTRY_CD ,
						CLM.LB_SIC_CD ,
						CLM.LB_FORTUNE_500 ,
						CLM.LB_NAIC ,
						CLM.LB_ANN_REV ,
						CLM.LB_DOM_ST_CD ,
						CLM.LB_POSTAL_CD ,
						CLM.LB_LGL_NM ,
						CLM.LB_ADDR_NM ,
						CLM.LB_ADDR_LINE2 ,
						CLM.LB_ADDR_LINE1 ,
						CLM.LB_MKT_CAP ,
						CLM.LB_ADDR_LINE4 ,
						CLM.LB_FAX_NBR ,
						CLM.LB_ADDR ,
						CLM.LB_DOM_CTRY_NM ,
						CLM.LB_DOM_ST_NM ,
						CLM.LB_ADDR_LINE3 ,
						CLM.LB_ADDR_LINE5 ,
						CLM.LB_D_AND_B ,
						CLM.CA ,
						CLM.CA_NAME ,
						CLM.CA_CD ,
						CLM.CA_ADDR_LINE5 ,
						CLM.CA_POSTAL_CD ,
						CLM.CA_ADDR_LINE3 ,
						CLM.CA_ADDR_LINE1 ,
						CLM.CA_ADDR_NM ,
						CLM.CA_ADDR_LINE4 ,
						CLM.CA_DOM_CTRY_NM ,
						CLM.CA_D_AND_B ,
						CLM.CA_SIC_CD ,
						CLM.CA_FAX_NBR ,
						CLM.CA_PHONE_NBR ,
						CLM.CA_ANN_REV ,
						CLM.CA_MKT_CAP ,
						CLM.CA_NAIC ,
						CLM.CA_FORTUNE_500 ,
						CLM.CA_ADDR ,
						CLM.CA_ADDR_LINE2 ,
						CLM.CA_DOM_ST_NM ,
						CLM.CA_DOM_RGN_CD ,
						CLM.CA_LGL_NM ,
						CLM.CA_DOM_CTRY_CD ,
						CLM.CA_DOM_ST_CD ,
						CLM.CA_DOM_RGN_NM ,
						CLM.HNDL_BRNCH ,
						CLM.HNDL_BRNCH_NAME ,
						CLM.HNDL_BRNCH_CD ,
						CLM.ULU ,
						CLM.ULU_NAME ,
						CLM.ULU_CD ,
						CLM.ULU_FIRST_NM ,
						CLM.ULU_LAST_NM ,
						CLM.ECH ,
						CLM.ECH_NAME ,
						CLM.ECH_CD ,
						CLM.ECH_FIRST_NM ,
						CLM.ECH_LAST_NM ,
						CAST(CLM.CLM AS VARCHAR(25)) AS CLM ,
						CLM.CLM_NAME ,
						CLM.CLM_CD ,
						CLM.DT_LAST_UPDT ,
						CLM.NEXT_RVW_DT ,
						CLM.ADVSD_DT ,
						CLM.LOSS_BRKR_REF2 ,
						CLM.DT_LAST_MVMT ,
						CLM.LOSS_BRKR_REF1 ,
						CLM.CLAIM_CLOSED_DATE ,
						CLM.EVNT_DT ,
						CLM.ATTCH_DT ,
						CLM.CLM_MSTR_REF ,
						CLM.DT_LOSS_FROM ,
						CLM.DT_LOSS_TO ,
						CLM.DT_LAST_SEEN ,
						CLM.ADVISE_TYPE_QUALIFIER ,
						CAST(CLM.CLM_SECT AS VARCHAR(25)) AS CLM_SECT ,
						CLM.CLM_SECT_NAME ,
						CLM.CLM_SECT_CD ,
						CLM.MJR_PART_TYPE_CD ,
						CLM.UA_LN_TYPE ,
						CLM.PART_GRP_NBR ,
						CLM.MJR_PART_TYPE ,
						CAST(CLM.MSTR_PLCY_PARENT AS VARCHAR(25)) AS MSTR_PLCY_PARENT ,
						CLM.BE_START_DATE ,
						CLM.BE_END_DATE ,
						'Uncoded' AS SEVERITY_CODE ,
						'Uncoded' AS SEVERE_REPORTABLE ,
						'Uncoded' AS INSURANCE_TYPE_DESC ,
						'Uncoded' AS INSURANCE_TYPE_CODE ,
						'Uncoded' AS CLAIM_CAUSE_GROUP_CODE ,
						'Uncoded' AS CLAIM_CAUSE_GROUP_DESC ,
						'Uncoded' AS LITIGATION_TYPE_DESC ,
						'Uncoded' AS NATURE_OF_INJURY_DESC ,
						'Uncoded' AS NATURE_OF_INJURY_GROUP ,
						'Uncoded' AS NATURE_OF_ALLEGATION ,
						'Uncoded' AS NATURE_OF_ALLEGATION_GROU ,
						'Uncoded' AS FILE_TYPE ,
						'Uncoded' AS INCIDENT_DESC ,
						'GENIUS' AS CLAIM_SOURCE ,
						CAST(CLM.DT_LOSS_FROM AS DATETIME) AS ACCIDENT_DATE ,
						CAST('01/01/1900' AS DATETIME) AS DATE_REPORTED_TO_DARWIN ,
						CAST('01/01/1900' AS DATETIME) AS CLAIM_MADE_DATE ,
						'Uncoded' AS LITIGATED ,
						'Uncoded' AS REPRESENTED ,
						'Uncoded' AS MASTER_CLAIM_NUMBER ,
						'Uncoded' AS MASTERCLAIM ,
						'-9999' AS INSURED_STATE
					FROM EDW_PREPROD.dbo.MAP_CLM CLM
					LEFT JOIN [SRC_DRW_DB].[dbo].[V_EDW_CLAIMANT_MASTER] MAS
						ON MAS.[CLAIMANT_ID] COLLATE DATABASE_DEFAULT = SUBSTRING(CLM.CLMT_CODE, 5, 11)
					WHERE END_DATE = '12/31/9999'
					AND CLM.clm_mstr_ref <> '-9999'
					AND CLM.CLM_SECT <> '$NOOID';


		-- update claimant reopen date from ZKS1
        WITH    maxclose
                  AS ( SELECT   CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI ClaimMasterRef ,
                                MAX(EDW_Staging.dbo.udfOconv(S1DJD1)) MaxEventDate
                       FROM     SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa
                                INNER JOIN SRC_GENIUS_DB.dbo.ZKS1DF00_ClaimFinaliseReopenLog zks1 ON zkfa.FAFANO = zks1.S1FANO
                       WHERE    1 = 1
                                AND S1S1FR = '0'
                       GROUP BY CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI
                     )
            UPDATE  mce
            SET     mce.CLAIMANT_REOPENED_DATE = EDW_Staging.dbo.udfOconv(S1DJD1)
            FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa
                    INNER JOIN SRC_GENIUS_DB.dbo.ZKS1DF00_ClaimFinaliseReopenLog zks1 ON zkfa.FAFANO = zks1.S1FANO
                    INNER JOIN maxclose ON maxclose.ClaimMasterRef = CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI
                                           AND EDW_Staging.dbo.udfOconv(S1DJD1) = maxclose.MaxEventDate
                    INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce ON mce.CLM_MSTR_REF = CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI
            WHERE   1 = 1
                    AND S1S1FR = '0';
*/

/*************BEGIN DISABLE FOR EDW 2*************/		
      --  INSERT  INTO EDW_PREPROD.dbo.MAP_CLM_EDW
      --          ( [BE_ID] ,
      --            [START_DATE] ,
      --            [END_DATE] ,
      --            [AUTH_BY] ,
      --            [AUTH_BY_NAME] ,
      --            [AUTHORIZED_BY_CODE] ,
      --            [CLM_TYP] ,
      --            [CLM_TYP_NAME] ,
      --            [CLM_TYPE_CD] ,
      --            [CLM_STAT] ,
      --            [CLM_STAT_NAME] ,
      --            [CLM_STATUS_CD] ,
      --            [DT_LOSS_QUAL] ,
      --            [DT_LOSS_QUAL_NAME] ,
      --            [DT_LOSS_QUAL_CD] ,
      --            [LOSS_CAUSE] ,
      --            [LOSS_CAUSE_NAME] ,
      --            [LOSS_CAUSE_CD] ,
      --            [ORIGIN_BRCH] ,
      --            [ORIGIN_BRCH_NAME] ,
      --            [ORIGIN_BRCH_CD] ,
      --            [SBRGTN] ,
      --            [SBRGTN_NAME] ,
      --            [SBRGTN_CD] ,
      --            [DNL_RSN] ,
      --            [DNL_RSN_NAME] ,
      --            [DNL_RSN_CD] ,
      --            [ACTN] ,
      --            [ACTN_NAME] ,
      --            [ACTN_CD] ,
      --            [INTGRTD_OCC] ,
      --            [INTGRTD_OCC_NAME] ,
      --            [INTGRTD_OCC_CD] ,
      --            [FRST_MVMT_LST_MVD] ,
      --            [FRST_MVMT_LST_MVD_NAME] ,
      --            [FRST_MVMT_LST_MVD_CD] ,
      --            [LOSS_AREA] ,
      --            [LOSS_AREA_NAME] ,
      --            [LOSS_AREA_CD] ,
      --            [NRTV_GRP] ,
      --            [NRTV_GRP_NAME] ,
      --            [NRTV_GRP_CD] ,
      --            [DOC_PATH] ,
      --            [LOSS_ANAL2] ,
      --            [LOSS_ANAL2_NAME] ,
      --            [LOSS_ANAL2_CD] ,
      --            [LOSS_ANAL3] ,
      --            [LOSS_ANAL3_NAME] ,
      --            [LOSS_ANAL3_CD] ,
      --            [LOSS_ANAL4] ,
      --            [LOSS_ANAL4_NAME] ,
      --            [LOSS_ANAL4_CD] ,
      --            [LVL1_CAT] ,
      --            [LVL1_CAT_NAME] ,
      --            [LVL1_CAT_CD] ,
      --            [LVL1_CAT_QUAL] ,
      --            [LVL2_CAT] ,
      --            [LVL2_CAT_NAME] ,
      --            [LVL2_CAT_CD] ,
      --            [LVL2_CAT_QUAL] ,
      --            [LVL3_CAT] ,
      --            [LVL3_CAT_NAME] ,
      --            [LVL3_CAT_CD] ,
      --            [LVL3_CAT_QUAL] ,
      --            [CLM_HNDLR] ,
      --            [CLM_HNDLR_NAME] ,
      --            [CLM_HNDLR_CD] ,
      --            [SCND_MVMT_LST_MVD] ,
      --            [SCND_MVMT_LST_MVD_NAME] ,
      --            [SCND_MVMT_LST_MVD_CD] ,
      --            [THRD_MVMT_LST_MVD] ,
      --            [THRD_MVMT_LST_MVD_NAME] ,
      --            [THRD_MVMT_LST_MVD_CD] ,
      --            [CLAIMANT] ,
      --            [CLAIMANT_NAME] ,
				  --[CLAIMANT_FIRST_NAME] ,		--	AS per EDW-1863
				  --[CLAIMANT_MIDDLE_NAME] ,		--	AS per EDW-1863
				  --[CLAIMANT_LAST_NAME] ,		--	AS per EDW-1863
				  --[CLAIMANT_GENDER] ,			--	AS per EDW-1446
      --            [CLMT_CODE] ,
      --            [CLMT_LGL_NAME] ,
      --            [CLMT_ADDR_LINE5] ,
      --            [CLMT_D_AND_B] ,
      --            [CLMT_DOM_RGN_CD] ,
      --            [CLMT_ADDR_LINE3] ,
      --            [CLMT_ADDR_LINE2] ,
      --            [CLMT_MKT_CAP] ,
      --            [CLMT_DOM_CTRY_CD] ,
      --            [CLMT_SIC_CD] ,
      --            [CLMT_DOM_ST_CD] ,
      --            [CLMT_ADDR_LINE1] ,
      --            [CLMT_DOM_ST_NM] ,
      --            [CLMT_PHONE_NBR] ,
      --            [CLMT_ANN_REV] ,
      --            [CLMT_FORTUNE_500] ,
      --            [CLMT_ADDR_NM] ,
      --            [CLMT_POST_CD] ,
      --            [CLMT_ADDR] ,
      --            [CLMT_DOM_CTRY_NM] ,
      --            [CLMT_NAIC] ,
      --            [CLMT_FAX_NBR] ,
      --            [CLMT_DOM_REG_NM] ,
      --            [CLMT_ADDR_LINE4] ,
      --            [LB] ,
      --            [LB_NAME] ,
      --            [LB_CD] ,
      --            [LB_DOM_RGN_NM] ,
      --            [LB_DOM_RGN_CD] ,
      --            [LB_PHONE_NBR] ,
      --            [LB_DOM_CTRY_CD] ,
      --            [LB_SIC_CD] ,
      --            [LB_FORTUNE_500] ,
      --            [LB_NAIC] ,
      --            [LB_ANN_REV] ,
      --            [LB_DOM_ST_CD] ,
      --            [LB_POSTAL_CD] ,
      --            [LB_LGL_NM] ,
      --            [LB_ADDR_NM] ,
      --            [LB_ADDR_LINE2] ,
      --            [LB_ADDR_LINE1] ,
      --            [LB_MKT_CAP] ,
      --            [LB_ADDR_LINE4] ,
      --            [LB_FAX_NBR] ,
      --            [LB_ADDR] ,
      --            [LB_DOM_CTRY_NM] ,
      --            [LB_DOM_ST_NM] ,
      --            [LB_ADDR_LINE3] ,
      --            [LB_ADDR_LINE5] ,
      --            [LB_D_AND_B] ,
      --            [CA] ,
      --            [CA_NAME] ,
      --            [CA_CD] ,
      --            [CA_ADDR_LINE5] ,
      --            [CA_POSTAL_CD] ,
      --            [CA_ADDR_LINE3] ,
      --            [CA_ADDR_LINE1] ,
      --            [CA_ADDR_NM] ,
      --            [CA_ADDR_LINE4] ,
      --            [CA_DOM_CTRY_NM] ,
      --            [CA_D_AND_B] ,
      --            [CA_SIC_CD] ,
      --            [CA_FAX_NBR] ,
      --            [CA_PHONE_NBR] ,
      --            [CA_ANN_REV] ,
      --            [CA_MKT_CAP] ,
      --            [CA_NAIC] ,
      --            [CA_FORTUNE_500] ,
      --            [CA_ADDR] ,
      --            [CA_ADDR_LINE2] ,
      --            [CA_DOM_ST_NM] ,
      --            [CA_DOM_RGN_CD] ,
      --            [CA_LGL_NM] ,
      --            [CA_DOM_CTRY_CD] ,
      --            [CA_DOM_ST_CD] ,
      --            [CA_DOM_RGN_NM] ,
      --            [HNDL_BRNCH] ,
      --            [HNDL_BRNCH_NAME] ,
      --            [HNDL_BRNCH_CD] ,
      --            [ULU] ,
      --            [ULU_NAME] ,
      --            [ULU_CD] ,
      --            [ULU_FIRST_NM] ,
      --            [ULU_LAST_NM] ,
      --            [ECH] ,
      --            [ECH_NAME] ,
      --            [ECH_CD] ,
      --            [ECH_FIRST_NM] ,
      --            [ECH_LAST_NM] ,
      --            [CLM] ,
      --            [CLM_NAME] ,
      --            [CLM_CD] ,
      --            [DT_LAST_UPDT] ,
      --            [NEXT_RVW_DT] ,
      --            [ADVSD_DT] ,
      --            [LOSS_BRKR_REF2] ,
      --            [DT_LAST_MVMT] ,
      --            [LOSS_BRKR_REF1] ,
      --            [CLAIM_CLOSED_DATE] ,
      --            [EVNT_DT] ,
      --            [ATTCH_DT] ,
      --            [CLM_MSTR_REF] ,
      --            [DT_LOSS_FROM] ,
      --            [DT_LOSS_TO] ,
      --            [DT_LAST_SEEN] ,
      --            [ADVISE_TYPE_QUALIFIER] ,
      --            [CLM_SECT] ,
      --            [CLM_SECT_NAME] ,
      --            [CLM_SECT_CD] ,
      --            [MJR_PART_TYPE_CD] ,
      --            [UA_LN_TYPE] ,
      --            [PART_GRP_NBR] ,
      --            [MJR_PART_TYPE] ,
      --            [MSTR_PLCY_PARENT] ,
      --            [BE_START_DATE] ,
      --            [BE_END_DATE] ,
      --            [SEVERITY_CODE] ,
      --            [SEVERE_REPORTABLE] ,
      --            [INSURANCE_TYPE_DESC] ,
      --            [INSURANCE_TYPE_CODE] ,
      --            [CLAIM_CAUSE_GROUP_CODE] ,
      --            [CLAIM_CAUSE_GROUP_DESC] ,
      --            [LITIGATION_TYPE_DESC] ,
      --            [NATURE_OF_INJURY_DESC] ,
      --            [NATURE_OF_INJURY_GROUP] ,
      --            [NATURE_OF_ALLEGATION] ,
      --            [NATURE_OF_ALLEGATION_GROU] ,
      --            [FILE_TYPE] ,
      --            [INCIDENT_DESC] ,
      --            [CLAIM_SOURCE] ,
      --            [ACCIDENT_DATE] ,
      --            [DATE_REPORTED_TO_DARWIN] ,
      --            [CLAIM_MADE_DATE] ,
      --            [IVOS_PRODUCT] ,
      --            [FINPRODGRP] ,
      --            [CLAIM_ALTERNATE_CAUSE_CODE] ,
      --            [CLAIM_ALTERNATE_CAUSE_DESC] ,
      --            [CLAIM_ALT_CAUSE_GROUP_CODE] ,
      --            [CLAIM_ALT_CAUSE_GROUP_DESC] ,
      --            [EXAMINER1] ,
      --            [CLAIMANTLOSSDESCRIPTION] ,
      --            [INCIDENT_LOCATION_DESC] ,
      --            [LITIGATED] ,
      --            [REPRESENTED] ,
      --            [MASTER_CLAIM_NUMBER] ,
      --            [MASTERCLAIM] ,
      --            [INSURED_STATE] ,
      --            [PER_CLAIM_DEDUCTIBLE] ,
      --            [PER_CLAIM_LIMIT] ,
      --            [AFFILIATE_CLAIM_NUMBER] ,
      --            [ADDUSERID] ,
      --            [ADDUSERNAME] ,
      --            [CLAIMSTPAID] ,
      --            [CLAIMSTPADESC] ,
      --            [ADDTL_CLAIMANT_STATUS_CODE] ,
      --            [ADDTL_CLAIMANT_STATUS_DESC] ,
      --            [CLAIMANT_AFFILIATE_NUMBER] ,
      --            [CLAIMANT_MINOR_COVERAGE] ,
      --            [WAR_HAZARD_STATUS_CODE] ,
      --            [WAR_HAZARD_STATUS_DESC] ,
      --            [WAR_HAZARD_DATE_SUBMITTED] ,
      --            [WAR_HAZARD_DATE_APPROVED] ,
      --            [CLAIMANT_CLASSIFICATION] ,
      --            [AOP_DESC] ,
      --            [DATE_IN_INBOX] ,
      --            [COVERAGE_CONFIRMATION_DESC] ,
      --            [CONTRACT_AGENCY] ,
      --            [CONTRACT_NUMBER] ,
      --            [DUTY_TO_DEFEND_DESC] ,
      --            [PTSD_FLAG] ,
      --            CLAIMSMADE_OCCURRENCE ,
      --            MEDICAL_CLASHES_FLAG_DESC ,
      --            MEDICAL_CLASHES_DESC ,
      --            LOCATION_UNIT ,
      --            SPECIALTY ,
      --            INITIAL_DEMAND ,
      --            CLAIMANT_REOPENED_DATE ,
      --            DRG_COVERAGE ,
				  --EXAMINER2 ,
				  --EXAMINER3 ,
				  --DATE_CLAIM_ASSERTED ,
				  --INCIDENT_ADDRESS1 ,
				  --INCIDENT_ADDRESS2 ,
				  --INCIDENT_CITY ,
				  --INCIDENT_STATE ,
				  --INCIDENT_ZIP_CODE ,
				  --INCIDENT_COUNTY ,
				  --ACCIDENT_LOSS_TYPE,
				  --RPGCERTIFICATEMEMBER,
				  --RPGCERTIFICATENUMBER,
				  --ACCIDENT_ZIP,
				  --LOSS_INDICATOR,
				  --ACCIDENT_LOSS_TYPE_CODE,
				  --ACCIDENT_LOSS_TYPE_GROUP_CODE,
				  --ACCIDENT_LOSS_TYPE_GROUP_DESC,
				  --NSMEXAMINERPHONENUMBER,
				  --NSMEXAMINEREMAILADDRESS,
				  --SSN,
				  --BIRTH_DATE

      --          )

      --          SELECT  [BE_ID] ,
      --                  [START_DATE] ,
      --                  [END_DATE] ,
      --                  [AUTH_BY] ,
      --                  [AUTH_BY_NAME] ,
      --                  [AUTHORIZED_BY_CODE] ,
      --                  [CLM_TYP] ,
      --                  [CLM_TYP_NAME] ,
      --                  [CLM_TYPE_CD] ,
      --                  [CLM_STAT] ,
      --                  [CLM_STAT_NAME] ,
      --                  [CLM_STATUS_CD] ,
      --                  [DT_LOSS_QUAL] ,
      --                  [DT_LOSS_QUAL_NAME] ,
      --                  [DT_LOSS_QUAL_CD] ,
      --                  [LOSS_CAUSE] ,
      --                  [LOSS_CAUSE_NAME] ,
      --                  [LOSS_CAUSE_CD] ,
      --                  [ORIGIN_BRCH] ,
      --                  [ORIGIN_BRCH_NAME] ,
      --                  [ORIGIN_BRCH_CD] ,
      --                  [SBRGTN] ,
      --                  [SBRGTN_NAME] ,
      --                  [SBRGTN_CD] ,
      --                  [DNL_RSN] ,
      --                  [DNL_RSN_NAME] ,
      --                  [DNL_RSN_CD] ,
      --                  [ACTN] ,
      --                  [ACTN_NAME] ,
      --                  [ACTN_CD] ,
      --                  [INTGRTD_OCC] ,
      --                  [INTGRTD_OCC_NAME] ,
      --                  [INTGRTD_OCC_CD] ,
      --                  [FRST_MVMT_LST_MVD] ,
      --                  [FRST_MVMT_LST_MVD_NAME] ,
      --                  [FRST_MVMT_LST_MVD_CD] ,
      --                  [LOSS_AREA] ,
      --                  [LOSS_AREA_NAME] ,
      --                  [LOSS_AREA_CD] ,
      --                  [NRTV_GRP] ,
      --                  [NRTV_GRP_NAME] ,
      --                  [NRTV_GRP_CD] ,
      --                  [DOC_PATH] ,
      --                  [LOSS_ANAL2] ,
      --                  [LOSS_ANAL2_NAME] ,
      --                  [LOSS_ANAL2_CD] ,
      --                  [LOSS_ANAL3] ,
      --                  [LOSS_ANAL3_NAME] ,
      --                  [LOSS_ANAL3_CD] ,
      --                  [LOSS_ANAL4] ,
      --                  [LOSS_ANAL4_NAME] ,
      --                  [LOSS_ANAL4_CD] ,
      --                  [LVL1_CAT] ,
      --                  [LVL1_CAT_NAME] ,
      --                  [LVL1_CAT_CD] ,
      --                  [LVL1_CAT_QUAL] ,
      --                  [LVL2_CAT] ,
      --                  [LVL2_CAT_NAME] ,
      --                  [LVL2_CAT_CD] ,
      --                  [LVL2_CAT_QUAL] ,
      --                  [LVL3_CAT] ,
      --                  [LVL3_CAT_NAME] ,
      --                  [LVL3_CAT_CD] ,
      --                  [LVL3_CAT_QUAL] ,
      --                  [CLM_HNDLR] ,
      --                  [CLM_HNDLR_NAME] ,
      --                  [CLM_HNDLR_CD] ,
      --                  [SCND_MVMT_LST_MVD] ,
      --                  [SCND_MVMT_LST_MVD_NAME] ,
      --                  [SCND_MVMT_LST_MVD_CD] ,
      --                  [THRD_MVMT_LST_MVD] ,
      --                  [THRD_MVMT_LST_MVD_NAME] ,
      --                  [THRD_MVMT_LST_MVD_CD] ,
      --                  [CLAIMANT] ,
      --                  [CLAIMANT_NAME] ,
						--[CLAIMANT_FIRST_NAME] ,			--	AS per EDW-1863
						--[CLAIMANT_MIDDLE_NAME] ,		--	AS per EDW-1863
						--[CLAIMANT_LAST_NAME] ,			--	AS per EDW-1863
						--[CLAIMANT_GENDER] ,				--	AS per EDW-1446
      --                  [CLMT_CODE] ,
      --                  [CLMT_LGL_NAME] ,
      --                  [CLMT_ADDR_LINE5] ,
      --                  [CLMT_D_AND_B] ,
      --                  [CLMT_DOM_RGN_CD] ,
      --                  [CLMT_ADDR_LINE3] ,
      --                  [CLMT_ADDR_LINE2] ,
      --                  [CLMT_MKT_CAP] ,
      --                  [CLMT_DOM_CTRY_CD] ,
      --                  [CLMT_SIC_CD] ,
      --                  [CLMT_DOM_ST_CD] ,
      --                  [CLMT_ADDR_LINE1] ,
      --                  [CLMT_DOM_ST_NM] ,
      --                  [CLMT_PHONE_NBR] ,
      --                  [CLMT_ANN_REV] ,
      --                  [CLMT_FORTUNE_500] ,
      --                  [CLMT_ADDR_NM] ,
      --                  [CLMT_POST_CD] ,
      --                  [CLMT_ADDR] ,
      --                  [CLMT_DOM_CTRY_NM] ,
      --                  [CLMT_NAIC] ,
      --                  [CLMT_FAX_NBR] ,
      --                  [CLMT_DOM_REG_NM] ,
      --                  [CLMT_ADDR_LINE4] ,
      --                  [LB] ,
      --                  [LB_NAME] ,
      --                  [LB_CD] ,
      --                  [LB_DOM_RGN_NM] ,
      --                  [LB_DOM_RGN_CD] ,
      --                  [LB_PHONE_NBR] ,
      --                  [LB_DOM_CTRY_CD] ,
      --                  [LB_SIC_CD] ,
      --                  [LB_FORTUNE_500] ,
      --                  [LB_NAIC] ,
      --                  [LB_ANN_REV] ,
      --                  [LB_DOM_ST_CD] ,
      --                  [LB_POSTAL_CD] ,
      --                  [LB_LGL_NM] ,
      --                  [LB_ADDR_NM] ,
      --                  [LB_ADDR_LINE2] ,
      --                  [LB_ADDR_LINE1] ,
      --                  [LB_MKT_CAP] ,
      --                  [LB_ADDR_LINE4] ,
      --                  [LB_FAX_NBR] ,
      --                  [LB_ADDR] ,
      --                  [LB_DOM_CTRY_NM] ,
      --                  [LB_DOM_ST_NM] ,
      --                  [LB_ADDR_LINE3] ,
      --                  [LB_ADDR_LINE5] ,
      --                  [LB_D_AND_B] ,
      --                  [CA] ,
      --                  [CA_NAME] ,
      --                  [CA_CD] ,
      --                  [CA_ADDR_LINE5] ,
      --                  [CA_POSTAL_CD] ,
      --                  [CA_ADDR_LINE3] ,
      --                  [CA_ADDR_LINE1] ,
      --                  [CA_ADDR_NM] ,
      --                  [CA_ADDR_LINE4] ,
      --                  [CA_DOM_CTRY_NM] ,
      --                  [CA_D_AND_B] ,
      --                  [CA_SIC_CD] ,
      --                  [CA_FAX_NBR] ,
      --                  [CA_PHONE_NBR] ,
      --                  [CA_ANN_REV] ,
      --                  [CA_MKT_CAP] ,
      --                  [CA_NAIC] ,
      --                  [CA_FORTUNE_500] ,
      --                  [CA_ADDR] ,
      --                  [CA_ADDR_LINE2] ,
      --                  [CA_DOM_ST_NM] ,
      --                  [CA_DOM_RGN_CD] ,
      --                  [CA_LGL_NM] ,
      --                  [CA_DOM_CTRY_CD] ,
      --                  [CA_DOM_ST_CD] ,
      --                  [CA_DOM_RGN_NM] ,
      --                  [HNDL_BRNCH] ,
      --                  [HNDL_BRNCH_NAME] ,
      --                  [HNDL_BRNCH_CD] ,
      --                  [ULU] ,
      --                  [ULU_NAME] ,
      --                  [ULU_CD] ,
      --                  [ULU_FIRST_NM] ,
      --                  [ULU_LAST_NM] ,
      --                  [ECH] ,
      --                  [ECH_NAME] ,
      --                  [ECH_CD] ,
      --                  [ECH_FIRST_NM] ,
      --                  [ECH_LAST_NM] ,
      --                  [CLM] ,
      --                  [CLM_NAME] ,
      --                  [CLM_CD] ,
      --                  [DT_LAST_UPDT] ,
      --                  [NEXT_RVW_DT] ,
      --                  [ADVSD_DT] ,
      --                  [LOSS_BRKR_REF2] ,
      --                  [DT_LAST_MVMT] ,
      --                  [LOSS_BRKR_REF1] ,
      --                  [CLAIM_CLOSED_DATE] ,
      --                  [EVNT_DT] ,
      --                  [ATTCH_DT] ,
      --                  [CLM_MSTR_REF] ,
      --                  [DT_LOSS_FROM] ,
      --                  [DT_LOSS_TO] ,
      --                  [DT_LAST_SEEN] ,
      --                  [ADVISE_TYPE_QUALIFIER] ,
      --                  [CLM_SECT] ,
      --                  [CLM_SECT_NAME] ,
      --                  [CLM_SECT_CD] ,
      --                  [MJR_PART_TYPE_CD] ,
      --                  [UA_LN_TYPE] ,
      --                  [PART_GRP_NBR] ,
      --                  [MJR_PART_TYPE] ,
      --                  [MSTR_PLCY_PARENT] ,
      --                  [BE_START_DATE] ,
      --                  [BE_END_DATE] ,
      --                  [SEVERITY_CODE] ,
      --                  [SEVERE_REPORTABLE] ,
      --                  [INSURANCE_TYPE_DESC] ,
      --                  [INSURANCE_TYPE_CODE] ,
      --                  [CLAIM_CAUSE_GROUP_CODE] ,
      --                  [CLAIM_CAUSE_GROUP_DESC] ,
      --                  [LITIGATION_TYPE_DESC] ,
      --                  [NATURE_OF_INJURY_DESC] ,
      --                  [NATURE_OF_INJURY_GROUP] ,
      --                  [NATURE_OF_ALLEGATION] ,
      --                  [NATURE_OF_ALLEGATION_GROU] ,
      --                  [FILE_TYPE] ,
      --                  [INCIDENT_DESC] ,
      --                  [CLAIM_SOURCE] ,
      --                  [ACCIDENT_DATE] ,
      --                  [DATE_REPORTED_TO_DARWIN] ,
      --                  [CLAIM_MADE_DATE] ,
      --                  [IVOS_PRODUCT] ,
      --                  [FINPRODGRP] ,
      --                  [CLAIM_ALTERNATE_CAUSE_CODE] ,
      --                  [CLAIM_ALTERNATE_CAUSE_DESC] ,
      --                  [CLAIM_ALT_CAUSE_GROUP_CODE] ,
      --                  [CLAIM_ALT_CAUSE_GROUP_DESC] ,
      --                  [EXAMINER1] ,
      --                  [CLAIMANTLOSSDESCRIPTION] ,
      --                  [INCIDENT_LOCATION_DESC] ,
      --                  [LITIGATED] ,
      --                  [REPRESENTED] ,
      --                  [MASTER_CLAIM_NUMBER] ,
      --                  [MASTERCLAIM] ,
      --                  [INSURED_STATE] ,
      --                  [PER_CLAIM_DEDUCTIBLE] ,
      --                  [PER_CLAIM_LIMIT] ,
      --                  [AFFILIATE_CLAIM_NUMBER] ,
      --                  [ADDUSERID] ,
      --                  [ADDUSERNAME] ,
      --                  [CLAIMSTPAID] ,
      --                  [CLAIMSTPADESC] ,
      --                  [ADDTL_CLAIMANT_STATUS_CODE] ,
      --                  [ADDTL_CLAIMANT_STATUS_DESC] ,
      --                  [CLAIMANT_AFFILIATE_NUMBER] ,
      --                  [CLAIMANT_MINOR_COVERAGE] ,
      --                  [WAR_HAZARD_STATUS_CODE] ,
      --                  [WAR_HAZARD_STATUS_DESC] ,
      --                  [WAR_HAZARD_DATE_SUBMITTED] ,
      --                  [WAR_HAZARD_DATE_APPROVED] ,
      --                  [CLAIMANT_CLASSIFICATION] ,
      --                  [AOP_DESC] ,
      --                  [DATE_IN_INBOX] ,
      --                  [COVERAGE_CONFIRMATION_DESC] ,
      --                  [CONTRACT_AGENCY] ,
      --                  [CONTRACT_NUMBER] ,
      --                  [DUTY_TO_DEFEND_DESC] ,
      --                  [PTSD_FLAG] ,
      --                  CLAIMSMADE_OCCURRENCE ,
      --                  MEDICAL_CLASHES_FLAG_DESC ,
      --                  MEDICAL_CLASHES_DESC ,
      --                  LOCATION_UNIT ,
      --                  SPECIALTY ,
      --                  INITIAL_DEMAND ,
      --                  CLAIMANT_REOPENED_DATE ,
      --                  [DRG_COVERAGE],
						--EXAMINER2,
						--EXAMINER3,
						--DATE_CLAIM_ASSERTED,
						--INCIDENT_ADDRESS1,
						--INCIDENT_ADDRESS2,
						--INCIDENT_CITY,
						--INCIDENT_STATE,
						--INCIDENT_ZIP_CODE,
						--INCIDENT_COUNTY,
						--ACCIDENT_LOSS_TYPE,
						--RPGCERTIFICATEMEMBER,
						--RPGCERTIFICATENUMBER,
						--ACCIDENT_ZIP,
						--LOSS_INDICATOR,
						--ACCIDENT_LOSS_TYPE_CODE,
						--ACCIDENT_LOSS_TYPE_GROUP_CODE,
						--ACCIDENT_LOSS_TYPE_GROUP_DESC,
						--NSMEXAMINERPHONENUMBER,
						--NSMEXAMINEREMAILADDRESS,
						--SSN,
						--BIRTH_DATE

      --          FROM    EDW_PREPROD.dbo.MAP_CLM_DRW;
/*************END DISABLE FOR EDW 2*************/		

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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

