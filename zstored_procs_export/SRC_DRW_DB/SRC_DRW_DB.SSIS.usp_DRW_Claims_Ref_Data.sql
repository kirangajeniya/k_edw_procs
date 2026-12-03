-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Claims_Ref_Data


CREATE PROCEDURE [SSIS].[usp_DRW_Claims_Ref_Data]
AS
--------------------------------------------------------------------------------
-- Name:    SSIS.usp_DRW_Claims_Ref_Data
-- Desc:    add description here
--------------------------------------------------------------------------------
-- 07/24/2009  rmotiani    Created
-- 20-oct-2011 TQ          Added logic to remove spaces in the policy number in the policy eff date table V_EDW_CLAIM_MASTER_EFFDATE
-- 11/14/2011  TQ          added war hazard fields
-- 11/14/2011  RMM         added index & removed SQL NOTIFY
-- 6/3/12      gray        ASLOB updates
-- 6/7/12      RMM         index on [V_EDW_CLAIM_GROSS_PAYMENTS] to remove table scan on several queries
-- 8/16/12     TP          Change to use openquery, add DATE_LAST_UPDATED,AOP_DESC,DATE_IN_INBOX,COVERAGE_CONFIRMATION_DESC to V_EDW_CLAIM_MASTER
--                         comment out code for V_EDW_CLAIM_CEDED_RESERVES & V_EDW_CLAIM_CEDED_PAYMENTS tables, as those tables have been frozen as of 3/31/2012
-- 9/13/12     TP          if claims handling branch is null make FARMGTN
-- 10/25/12    TP          change to load v_edw_claim_master into staging table, then load tables from the staging table for performance
-- 11/27/12    TP          Update proc for subid >= 1000000
-- 1/2/13      RMM         template
-- 1/30/13     TAP         performance tune
-- 2/13/13     TAP         remove stat creation
-- 4/12/13     TAP         Add PAYEE_INT_REGION & CLAIMANT_INT_REGION
-- 9/9/13      TAP         Add CONTRACT_AGENCY,CONTRACT_NUMBER,DUTY_TO_DEFEND_DESC to claim master. Add PTSD_FLAG to claimant master.
--                         Add tables LOOKUP_DRAGON_CLAIM_CONTACT,LOOKUP_DRAGON_CLAIM_DIARY,LOOKUP_DRAGON_CLAIM_LITIGATION_TYPES,LOOKUP_DRAGON_CLAIM_VEHICLE_MASTER in EDW_PREPROD
-- 3/10/14     TAP         Add CLAIMSMADE_OCCURRENCE,MEDICAL_CLASHES_FLAG_DESC,MEDICAL_CLASHES_DESC to claim master.
-- 6/11/14     TAP         Add LOCATION_UNIT,SPECIALTY,INITIAL_DEMAND to claim master.
-- 6/19/14     TAP         Add PAYMENTDELIVERYTYPE to V_EDW_CLAIM_GROSS_PAYMENTS
-- 12/5/14     TAP         Add missing claimcountry to EDW_Staging.dbo.STG_CLM_CBE_LossArea table
-- 02/01/15    GE          Include filter to only load recent claimaints
-- 02/17/15    TAP         Convert carrier AWSLIC to DSI
-- 04/29/15    Edwin       Add EDIT_DATE filter to payee section (EDIT_DATE >=  DATEADD(DAY,-7,GETDATE()) ) 
-- 02/17/15    TAP         Convert carrier AWSIC to DNA
-- 08/26/2015  Edwin       AWAC_CLAIMANT_LOG Lookup Insert Script added 
-- 02/22/2016  Edwin       LOOKUP_DRAGON_CLAIM_SUBROGATION truncate and Load script added
-- 06/29/2016  Edwin       2 new columns added to SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
-- 06/29/2016  Edwin       18 New columns added to EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_VEHICLE_MASTER
-- 07/08/2016  Edwin       LOOKUP_EDW_CLAIM_LOG  & LOOKUP_EDW_CLAIMANT_LOG - Truncate & Insert Scripts added
-- 01/12/2017  TAP         add contact_comment to LOOKUP_DRAGON_CLAIM_CONTACT table
-- 04/4/2017   TAP         add incident_address to V_EDW_CLAIM_MASTER, PAYMENT_COMMENT to V_EDW_CLAIM_GROSS_PAYMENTS
-- 19JUL2017   Carlos G    add accident_loss_type to V_EDW_CLAIM_MASTER
-- 09Aug2017   Carlos G    add 3 new columns to V_EDW_CLAIM_GROSS_PAYMENTS
-- 17Aug2017   Carlos G    add 5 new columns to V_EDW_CLAIM_MASTER
-- 03Oct2017   Carlos G    New Reserve Category - Medical 
-- 03/14/2018  TAP         add VEHICLE_DAMAGE_DESC col to LOOKUP_DRAGON_CLAIM_VEHICLE_MASTER
-- 08/14/2018  TAP         add several fields to LOOKUP_DRAGON_CLAIM_LITIGATION table
-- 08/15/2018  TAP         add LOOKUP_DRAGON_CLAIM_ATTORNEY table, add 6 columns to V_EDW_CLAIM_MASTER
-- 09Oct2018   Paul Cusack Add columns VENDOR_TYPE, PANEL to table V_EDW_CLAIM_PAYEE from EDW_CLAIM_PAYEE as per EDW-2000
-- 02/11/2020  TAP         Update to remove data inserted by EDW2
-- 20/07/2021  Colin Daley SD-146377: add LOOKUP_DRAGON_CLAIM_MASTER_SUPPLEMENTAL table, new columns to V_EDW_CLAIM_MASTER
-- 11/08/2021  CDA         SD-170543: add to V_EDW_CLAIM_MASTER,LOOKUP_DRAGON_CLAIM_MASTER_SUPPLEMENTAL and LOOKUP_DRAGON_CLAIM_LITIGATION
-- 2021-11-31  SAS         SD-155591: Create lookup table for missing fields (LOOKUP_DRAGON_CLAIM_VENDOR)
-- 04/18/2022  MAS         SD-185297: Added columns to the LOOKUP_DRAGON_CLAIM_VENDOR
-- 08/15/2022  TAP         Update aslob for dragon AWW policy 0312-5667, dragon does not have marine cargo as policy type
-- 11/21/2024  TAP         Update aslob for dragon AWW policy 0312-5667 subids 3679277 & 3953120, dragon does not have marine cargo as policy type. Update aslob 90 to 91 for all transactions.
-- 23/05/2025  CD		   DENG-86 add MVI_V_CHEQUE_PAYMENTS & MVI_WIRE_TRANSFER_BANK lookup tables
-- 10/26/2025  TAP         Update aslob for dragon AWW policy 0312-5667 subid 4218209
--------------------------------------------------------------------------------
SET NOCOUNT ON
SET ANSI_WARNINGS ON

DECLARE @vs_process_name            VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id            BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime   DATETIME,
        @vn_rows_processed          BIGINT,
        @vdt_data_datetime          DATETIME,
        @vs_user_message            VARCHAR(8000),
        @vn_error                   INT,
        @vn_error_severity          INT,
        @vn_error_state             INT,
        @vs_object_name             VARCHAR(50)

SET @vn_error = 0
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
SET @vn_rows_processed = 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY

    BEGIN TRANSACTION

    ----------------------------------------------------------------------------
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIMANT_MASTER;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_RESERVES;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_PAYMENTS;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_CREATED;
    TRUNCATE TABLE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER_EFFDATE;
    ----------------------------------------------------------------------------
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_ATTORNEY;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_LITIGATION;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_LITIGATION_TYPES;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_CONTACT;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_DIARY;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_VEHICLE_MASTER;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_AWAC_CLAIMANT_LOG;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_SUBROGATION;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_EDW_CLAIM_LOG;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_EDW_CLAIMANT_LOG;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_MASTER_SUPPLEMENTAL;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_VENDOR;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_WIRE_TRANSFER_BANK;
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_CHEQUE_PAYMENTS;
    ----------------------------------------------------------------------------

    INSERT INTO SRC_DRW_DB.dbo.V_EDW_CLAIMANT_MASTER (ADD_DATE,
                                                      CLAIMANT_NAME,
                                                      CLAIMANT_NUMBER,
                                                      CLAIM_ID,
                                                      CLAIMANT_ID,
                                                      ENTITY_NAME,
                                                      LAST_NAME,
                                                      FIRST_NAME,
                                                      MIDDLE_NAME,
                                                      INITIALS,
                                                      ADDRESS1,
                                                      ADDRESS2,
                                                      CITY,
                                                      STATE_CODE,
                                                      ZIP_CODE,
                                                      COUNTRY_CODE,
                                                      HOME_PHONE,
                                                      WORK_PHONE,
                                                      CLAIMANT_FAX,
                                                      PAGER_NUMBER,
                                                      SEX,
                                                      MARITALSTATUS,
                                                      BIRTH_DATE,
                                                      DEATH_DATE,
                                                      INSUREDCONTACT,
                                                      CLAIMANTLOSSDESC,
                                                      CLAIMANT_INT_REGION,
                                                      PTSD_FLAG,
                                                      EDIT_DATE)
    SELECT ADD_DATE,
           CLAIMANT_NAME,
           CLAIMANT_NUMBER,
           CLAIM_ID,
           CLAIMANT_ID,
           ENTITY_NAME,
           LAST_NAME,
           FIRST_NAME,
           MIDDLE_NAME,
           INITIALS,
           ADDRESS1,
           ADDRESS2,
           CITY,
           STATE_CODE,
           ZIP_CODE,
           COUNTRY_CODE,
           HOME_PHONE,
           WORK_PHONE,
           CLAIMANT_FAX,
           PAGER_NUMBER,
           SEX,
           MARITALSTATUS,
           BIRTH_DATE,
           DEATH_DATE,
           INSUREDCONTACT,
           CLAIMANTLOSSDESC,
           CLAIMANT_INT_REGION,
           PTSD_FLAG,
           EDIT_DATE
      FROM AW_SRC.darwin.V_EDW_CLAIMANT_MASTER



    INSERT INTO src_drw_db.dbo.V_EDW_CLAIM_PAYEE (PAYEE_ID,
                                                  VENDOR_ID,
                                                  NAME1,
                                                  NAME2,
                                                  NAME3,
                                                  ADDRESS1,
                                                  ADDRESS2,
                                                  CITY,
                                                  STATE_CODE,
                                                  ZIP_CODE,
                                                  COUNTRY_CODE,
                                                  TAX_ID,
                                                  ADD_DATE,
                                                  EDIT_DATE,
                                                  PAYEE_INT_REGION,
                                                  VENDOR_TYPE, --    As per EDW-2000
                                                  PANEL) --    As per EDW-2000

    SELECT PAYEE_ID,
           VENDOR_ID,
           NAME1,
           NAME2,
           NAME3,
           ADDRESS1,
           ADDRESS2,
           CITY,
           STATE_CODE,
           ZIP_CODE,
           COUNTRY_CODE,
           TAX_ID,
           ADD_DATE,
           EDIT_DATE,
           PAYEE_INT_REGION,
           VENDOR_TYPE, --    As per EDW-2000
           PANEL --    As per EDW-2000
      FROM AW_SRC.darwin.EDW_CLAIM_PAYEE


    INSERT INTO SRC_DRW_DB.dbo.V_EDW_CLAIM_CREATED (claimno,
                                                    add_date,
                                                    adduserid,
                                                    addusername)
    SELECT claimno,
           add_date,
           adduserid,
           addusername
      FROM AW_SRC.darwin.V_EDW_CLAIM_MASTER


    INSERT INTO SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER (CLAIMNO,
                                                   INCIDENT_NAME,
                                                   POLICY_NUMBER,
                                                   SUBID,
                                                   SUBID_EDW,
                                                   ADD_DATE,
                                                   HANDLINGBRANCHCODE,
                                                   HANDLINGBRANCH,
                                                   ACCIDENTDATE,
                                                   POLICYEFFYEAR,
                                                   CLAIMANT_NAME,
                                                   INCIDENT_DESC,
                                                   INSURANCE_TYPE_CODE,
                                                   INSURANCE_TYPE_DESC,
                                                   CLAIM_CAUSE_CODE_EDW,
                                                   CLAIM_CAUSE_CODE,
                                                   CLAIM_CAUSE_DESC,
                                                   CLAIM_CAUSE_GROUP_CODE,
                                                   CLAIM_CAUSE_GROUP_DESC,
                                                   CLAIM_MADE_DATE,
                                                   DATE_REPORTED_TO_DARWIN,
                                                   INCIDENT_DATE,
                                                   SEVEREREPORTABLE,
                                                   CLAIMSTATE,
                                                   CLAIMANT_STATUS_DESC,
                                                   CLOSED_DATE,
                                                   CLAIMANT_REOPENED_DATE,
                                                   LITIGATION_TYPE_DESC,
                                                   NATURE_OF_INJURY_DESC,
                                                   NATURE_OF_INJURY_GROUP,
                                                   NATURE_OF_ALLEGATION,
                                                   NATURE_OF_ALLEGATION_GROUP,
                                                   SEVERITY,
                                                   INSURED_NAME1,
                                                   INSURED_DBA,
                                                   INSURED_STATE,
                                                   INSURED_ZIP_CODE,
                                                   ACCIDENT_STATE,
                                                   DRAGON_PRODUCT,
                                                   IVOS_PRODUCT,
                                                   FINPRODGRP,
                                                   EXAMINER_CODE,
                                                   EXAMINER,
                                                   TEAM_DESC,
                                                   POLICY_EFFECTIVE_DATE,
                                                   POLICY_EXPIRATION_DATE,
                                                   PRIMARY_OR_EXCESS,
                                                   PER_CLAIM_DEDUCTIBLE,
                                                   ATTACHMENT,
                                                   PER_CLAIM_LIMIT,
                                                   CARRIER,
                                                   CARRIER_EDW,
                                                   INSURER_REPORTED_DATE,
                                                   MASTERCLAIM,
                                                   MASTER_CLAIM_NUMBER,
                                                   CATASTROPHE_DESC,
                                                   CATASTROPHE_CODE_EDW,
                                                   CATASTROPHE_DESC_L1,
                                                   CATASTROPHE_CODE_EDW_L1,
                                                   CATASTROPHE_DESC_L2,
                                                   CATASTROPHE_CODE_EDW_L2,
                                                   FILETYPE,
                                                   CLAIM_ID,
                                                   CLAIMANT_ID,
                                                   CLAIMANT_ID_EDW,
                                                   DATE_CLAIM_ASSERTED,
                                                   CLAIM_ALTERNATE_CAUSE_CODE,
                                                   CLAIM_ALTERNATE_CAUSE_DESC,
                                                   CLAIM_ALT_CAUSE_GROUP_CODE,
                                                   CLAIM_ALT_CAUSE_GROUP_DESC,
                                                   EXAMINER1,
                                                   EXAMINER1_CODE,
                                                   CLAIMANTLOSSDESCRIPTION,
                                                   CARRIER_ABBREV,
                                                   INCIDENT_LOCATION_DESC,
                                                   LITIGATED,
                                                   REPRESENTED,
                                                   NEXTREVIEWDATE,
                                                   DRG_COVERAGE,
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
                                                   RESERVEMAPPINGKEY,
                                                   RESERVEGROUP,
                                                   DATE_LAST_UPDATED,
                                                   AOP_DESC,
                                                   DATE_IN_INBOX,
                                                   COVERAGE_CONFIRMATION_DESC,
                                                   CLAIMCOUNTRY,
                                                   CLAIMINTREGION,
                                                   INSURED_COUNTRY_CODE,
                                                   INSURED_INT_REGION,
                                                   CONTRACT_AGENCY,
                                                   CONTRACT_NUMBER,
                                                   DUTY_TO_DEFEND_DESC,
                                                   CLAIMSMADE_OCCURRENCE,
                                                   MEDICAL_CLASHES_FLAG_DESC,
                                                   MEDICAL_CLASHES_DESC,
                                                   LOCATION_UNIT,
                                                   SPECIALTY,
                                                   INITIAL_DEMAND,
                                                   EXAMINER2,
                                                   EXAMINER3,
                                                   INCIDENT_ADDRESS1,
                                                   INCIDENT_ADDRESS2,
                                                   INCIDENT_CITY,
                                                   INCIDENT_ZIP_CODE,
                                                   INCIDENT_COUNTY,
                                                   ACCIDENT_LOSS_TYPE,
                                                   RPGCERTIFICATEMEMBER,
                                                   RPGCERTIFICATENUMBER,
                                                   ACCIDENT_ZIP,
                                                   LOSS_INDICATOR,
                                                   ACCIDENT_LOSS_TYPE_CODE,
                                                   ACCIDENT_LOSS_TYPE_GROUP_CODE,
                                                   ACCIDENT_LOSS_TYPE_GROUP_DESC,
                                                   NSMEXAMINERPHONENUMBER,
                                                   NSMEXAMINEREMAILADDRESS,
                                                   SSN,
                                                   BIRTH_DATE,
                                                   PROJECT_SIZE,
                                                   PROJECT_TYPE,
                                                   PARTY_CAUSING_LOSS,
                                                   GOVERN_CLASS,
                                                   CAUSE_OF_LOSS,
                                                   SECONDARY_CLAIM_TYPE,
                                                   PROJECT_TYPE_DESC,
                                                   PARTY_CAUSING_LOSS_DESC,
                                                   GOVERN_CLASS_DESC,
                                                   CAUSE_OF_LOSS_DESC,
                                                   SECONDARY_CLAIM_TYPE_DESC,
                                                   CLAIM_TYPE,
                                                   CLAIM_TYPE_DESC,
                                                   CONST_ACT_TOL,
                                                   CONST_ACT_TOL_DESC,
                                                   ABOVE_6_STORIES,
                                                   ABOVE_6_STORIES_DESC,
                                                   RISK_TRANSFER_STATUS,
                                                   RISK_TRANSFER_STATUS_DESC)
    SELECT CLAIMNO,
           INCIDENT_NAME,
           POLICY_NUMBER,
           SUBID,
           CAST(CASE
                     WHEN LEN(subid) < 6 THEN REPLICATE('0', 6 - LEN(subid)) + subid
                     ELSE subid END AS VARCHAR(30)) AS SUBID_EDW,
           CONVERT(VARCHAR(10), ADD_DATE, 101) AS ADD_DATE,
           ISNULL(HANDLINGBRANCHCODE, '1') AS HANDLINGBRANCHCODE,
           ISNULL(UPPER(LTRIM(RTRIM(CAST(HANDLINGBRANCH AS VARCHAR(50))))), 'FARMGTN') AS HANDLINGBRANCH,
           ACCIDENTDATE,
           POLICYEFFYEAR,
           CLAIMANT_NAME,
           INCIDENT_DESC,
           INSURANCE_TYPE_CODE,
           INSURANCE_TYPE_DESC,
           ISNULL('DRW' + LTRIM(RTRIM(claim_cause_code)), '-9999') AS CLAIM_CAUSE_CODE_EDW,
           LTRIM(RTRIM(CLAIM_CAUSE_CODE)) AS CLAIM_CAUSE_CODE,
           CLAIM_CAUSE_DESC,
           CLAIM_CAUSE_GROUP_CODE,
           CLAIM_CAUSE_GROUP_DESC,
           CLAIM_MADE_DATE,
           DATE_REPORTED_TO_DARWIN,
           INCIDENT_DATE,
           SEVEREREPORTABLE,
           CLAIMSTATE,
           CLAIMANT_STATUS_DESC,
           CONVERT(VARCHAR(10), CLOSED_DATE, 101) AS CLOSED_DATE,
           CLAIMANT_REOPENED_DATE,
           LITIGATION_TYPE_DESC,
           NATURE_OF_INJURY_DESC,
           NATURE_OF_INJURY_GROUP,
           NATURE_OF_ALLEGATION,
           NATURE_OF_ALLEGATION_GROUP,
           SEVERITY,
           INSURED_NAME1,
           INSURED_DBA,
           INSURED_STATE,
           INSURED_ZIP_CODE,
           ACCIDENT_STATE,
           DRAGON_PRODUCT,
           IVOS_PRODUCT,
           FINPRODGRP,
           CAST('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER)), ' ', '') AS VARCHAR(200)) AS EXAMINER_CODE,
           LTRIM(RTRIM(EXAMINER)) AS EXAMINER,
           TEAM_DESC,
           cast('01/01/1900' AS DATETIME) AS POLICY_EFFECTIVE_DATE,
           POLICY_EXPIRATION_DATE,
           PRIMARY_OR_EXCESS,
           PER_CLAIM_DEDUCTIBLE,
           ATTACHMENT,
           PER_CLAIM_LIMIT,
           CARRIER,
           CARRIER_ABBREV AS CARRIER_EDW,
           INSURER_REPORTED_DATE,
           MASTERCLAIM,
           MASTER_CLAIM_NUMBER,
           CATASTROPHE_DESC,
           ISNULL('DRW' + LTRIM(RTRIM(catastrophe_desc)), '-9999') AS CATASTROPHE_CODE_EDW,
           'Uncoded' AS CATASTROPHE_DESC_L1,
           '-9999' AS CATASTROPHE_CODE_EDW_L1,
           'Uncoded' AS CATASTROPHE_DESC_L2,
           '-9999' AS CATASTROPHE_CODE_EDW_L2,
           FILETYPE,
           CLAIM_ID,
           CLAIMANT_ID,
           'DRCL' + CAST(CLAIMANT_ID AS VARCHAR(10)) AS CLAIMANT_ID_EDW,
           DATE_CLAIM_ASSERTED,
           CLAIM_ALTERNATE_CAUSE_CODE,
           CLAIM_ALTERNATE_CAUSE_DESC,
           CLAIM_ALT_CAUSE_GROUP_CODE,
           CLAIM_ALT_CAUSE_GROUP_DESC,
           EXAMINER1,
           CAST('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER1)), ' ', '') AS VARCHAR(200)) AS EXAMINER1_CODE,
           CLAIMANTLOSSDESCRIPTION,
           CARRIER_ABBREV,
           INCIDENT_LOCATION_DESC,
           LITIGATED,
           REPRESENTED,
           NEXTREVIEWDATE,
           COVERAGE AS DRG_COVERAGE,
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
           RESERVEMAPPINGKEY,
           RESERVEGROUP,
           DATE_LAST_UPDATED,
           AOP_DESC,
           DATE_IN_INBOX,
           COVERAGE_CONFIRMATION_DESC,
           CLAIMCOUNTRY,
           CLAIMINTREGION,
           INSURED_COUNTRY_CODE,
           INSURED_INT_REGION,
           CONTRACT_AGENCY,
           CONTRACT_NUMBER,
           DUTY_TO_DEFEND_DESC,
           CLAIMSMADE_OCCURRENCE,
           MEDICAL_CLASHES_FLAG_DESC,
           MEDICAL_CLASHES_DESC,
           LOCATION_UNIT,
           SPECIALTY,
           INITIAL_DEMAND,
           EXAMINER2,
           EXAMINER3,
           INCIDENT_ADDRESS1,
           INCIDENT_ADDRESS2,
           INCIDENT_CITY,
           INCIDENT_ZIP_CODE,
           INCIDENT_COUNTY,
           ACCIDENT_LOSS_TYPE,
           RPGCERTIFICATEMEMBER,
           RPGCERTIFICATENUMBER,
           ACCIDENT_ZIP,
           LOSS_INDICATOR,
           ACCIDENT_LOSS_TYPE_CODE,
           ACCIDENT_LOSS_TYPE_GROUP_CODE,
           ACCIDENT_LOSS_TYPE_GROUP_DESC,
           NSMEXAMINERPHONENUMBER,
           NSMEXAMINEREMAILADDRESS,
           SSN,
           BIRTH_DATE,
           PROJECT_SIZE,
           PROJECT_TYPE,
           PARTY_CAUSING_LOSS,
           GOVERN_CLASS,
           CAUSE_OF_LOSS,
           SECONDARY_CLAIM_TYPE,
           PROJECT_TYPE_DESC,
           PARTY_CAUSING_LOSS_DESC,
           GOVERN_CLASS_DESC,
           CAUSE_OF_LOSS_DESC,
           SECONDARY_CLAIM_TYPE_DESC,
           CLAIM_TYPE,
           CLAIM_TYPE_DESC,
           CONST_ACT_TOL,
           CONST_ACT_TOL_DESC,
           ABOVE_6_STORIES,
           ABOVE_6_STORIES_DESC,
           RISK_TRANSFER_STATUS,
           RISK_TRANSFER_STATUS_DESC
      FROM AW_SRC.darwin.V_EDW_CLAIM_MASTER

    -- LVL1
    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CATASTROPHE_DESC_L1 = ISNULL(
                                     CASE
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '1-' THEN
                                          (   SELECT BE_NAME
                                                FROM EDW_PREPROD.cognos.ATT_LVL1_CAT
                                               WHERE END_DATE    = '12/31/9999'
                                                 AND LVL1_CAT_CD = REPLACE(CATASTROPHE_DESC, '1-', '')COLLATE database_default)
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '2-' THEN
                                          (   SELECT BE_NAME
                                                FROM EDW_PREPROD.cognos.ATT_LVL2_CAT
                                               WHERE END_DATE    = '12/31/9999'
                                                 AND LVL2_CAT_CD = REPLACE(CATASTROPHE_DESC, '2-', '')COLLATE database_default)
                                          ELSE REPLACE(CATASTROPHE_DESC, '3-', '')COLLATE database_default END,
                                     'Uncoded'),
           CATASTROPHE_CODE_EDW_L1 = CASE
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '1-' THEN
                                              REPLACE(CATASTROPHE_DESC, '1-', '')COLLATE database_default END,
           CATASTROPHE_CODE_EDW = '-9999',
           CATASTROPHE_DESC = 'Uncoded'
      FROM src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM
     WHERE LEFT(CATASTROPHE_DESC, 2) = '1-';

    -- lvl 2
    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CATASTROPHE_DESC_L2 = ISNULL(
                                     CASE
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '1-' THEN
                                          (   SELECT BE_NAME
                                                FROM EDW_PREPROD.cognos.ATT_LVL1_CAT
                                               WHERE END_DATE    = '12/31/9999'
                                                 AND LVL1_CAT_CD = REPLACE(CATASTROPHE_DESC, '1-', '')COLLATE database_default)
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '2-' THEN
                                          (   SELECT BE_NAME
                                                FROM EDW_PREPROD.cognos.ATT_LVL2_CAT
                                               WHERE END_DATE    = '12/31/9999'
                                                 AND LVL2_CAT_CD = REPLACE(CATASTROPHE_DESC, '2-', '')COLLATE database_default)
                                          ELSE REPLACE(CATASTROPHE_DESC, '3-', '')COLLATE database_default END,
                                     'Uncoded'),
           CATASTROPHE_CODE_EDW_L2 = CASE
                                          WHEN LEFT(CATASTROPHE_DESC, 2) = '2-' THEN
                                              REPLACE(CATASTROPHE_DESC, '2-', '')COLLATE database_default END,
           CATASTROPHE_CODE_EDW = '-9999',
           CATASTROPHE_DESC = 'Uncoded'
      FROM src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM
     WHERE LEFT(CATASTROPHE_DESC, 2) = '2-';

    -- lvl3
    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CATASTROPHE_DESC = CASE
                                   WHEN LEFT(CATASTROPHE_DESC, 2) = '3-' THEN
                                       REPLACE(CATASTROPHE_DESC, '3-', '')COLLATE database_default END,
           CATASTROPHE_CODE_EDW = CASE
                                       WHEN LEFT(CATASTROPHE_DESC, 2) = '3-' THEN
                                           'DRW'
                                           + LTRIM(RTRIM(REPLACE(CATASTROPHE_DESC, '3-', '')))COLLATE database_default END
      FROM src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM
     WHERE LEFT(CATASTROPHE_DESC, 2) = '3-';

    -- update uncodeds
    UPDATE src_drw_db.dbo.V_EDW_CLAIM_MASTER
       SET CATASTROPHE_DESC = 'Uncoded'
     WHERE CATASTROPHE_DESC IS NULL
       AND CATASTROPHE_CODE_EDW = '-9999';

    -- update policy nbr to remove spaces
    UPDATE src_drw_db.dbo.V_EDW_CLAIM_MASTER
       SET POLICY_NUMBER = REPLACE(POLICY_NUMBER, ' ', '')
     WHERE POLICY_NUMBER LIKE '% %'

    -- create separate table for policy effective date
    INSERT INTO SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER_EFFDATE (CLAIMNO,
                                                           POLICY_NUMBER,
                                                           SUBID,
                                                           POLICY_EFFECTIVE_DATE,
                                                           IsValidDate,
                                                           POLICY_EFFECTIVE_DATE_NEW)
    SELECT CLAIMNO,
           POLICY_NUMBER,
           SUBID,
           CONVERT(VARCHAR(10), POLICY_EFFECTIVE_DATE, 101) AS POLICY_EFFECTIVE_DATE,
           ISDATE(CONVERT(VARCHAR(10), POLICY_EFFECTIVE_DATE, 101)) AS IsValidDate,
           CASE
                WHEN ISDATE(CONVERT(VARCHAR(10), POLICY_EFFECTIVE_DATE, 101)) = 0 THEN cast('01/01/1900' AS DATETIME)
                ELSE cast(POLICY_EFFECTIVE_DATE AS DATETIME)END AS POLICY_EFFECTIVE_DATE_NEW
      FROM AW_SRC.darwin.V_EDW_CLAIM_MASTER


    -- update policy nbr to remove spaces in V_EDW_CLAIM_MASTER_EFFDATE
    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER_EFFDATE
       SET POLICY_NUMBER = REPLACE(POLICY_NUMBER, ' ', '')
     WHERE POLICY_NUMBER LIKE '% %'


    -- update master
    UPDATE      SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET      POLICY_EFFECTIVE_DATE = eff.POLICY_EFFECTIVE_DATE_NEW
      FROM      SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER clm
     INNER JOIN SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER_EFFDATE eff
        ON clm.CLAIMNO       = eff.claimno
       AND clm.POLICY_NUMBER = eff.policy_number
       AND clm.SUBID         = eff.subid


    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CARRIER_EDW = 'NUIC'
     WHERE CARRIER_ABBREV = 'AWNAC'

    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CARRIER_EDW = 'DSI'
     WHERE CARRIER_ABBREV = 'AWSLIC'

    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET CARRIER_EDW = 'DNA'
     WHERE CARRIER_ABBREV = 'AWSIC'


    -- LOAD CLAIM TRANSACTIONS
    INSERT INTO src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS (CLAIMNO,
                                                           POLICY_NUMBER,
                                                           SUBID,
                                                           ADD_DATE,
                                                           ADD_DATE_EDW,
                                                           PROCESSED_DATE,
                                                           PROCESSED_DATE_EDW,
                                                           DUE_DATE,
                                                           DUE_DATE_EDW,
                                                           APPROVALID,
                                                           APPROVALID_EDW,
                                                           APPROVALNAME,
                                                           AMOUNTPAID,
                                                           AMOUNTRECOVERED,
                                                           PAYMENTMETHOD,
                                                           TRANSACTIONTYPE,
                                                           RESERVECATEGORY,
                                                           RESERVECATEGORY_EDW,
                                                           PAYEE,
                                                           CHECK_COMMENT,
                                                           FINPRODGRP,
                                                           ASLOB,
                                                           BRANCHDESC,
                                                           PAYMENT_ID,
                                                           PAYEE_ID,
                                                           PAYEE_ID_EDW,
                                                           CLAIM_ID,
                                                           CLAIMANT_ID,
                                                           CLAIMANT_ID_EDW,
                                                           CARRIER,
                                                           CARRIER_EDW,
                                                           RESERVEGROUP,
                                                           COVERAGE,
                                                           INVOICE_NUMBER,
                                                           MEDICAL_1099,
                                                           ATTORNEY_1099,
                                                           CLAIMANT_OTHER_INCOME_1099,
                                                           DATAENTRYID,
                                                           DATAENTRYNAME,
                                                           ORIGINALCURRENCY,
                                                           EXCHANGERATE,
                                                           CURRENCY_CODE,
                                                           CONVERSIONDATE,
                                                           RESERVEMAPPINGKEY,
                                                           PAYMENTDELIVERYTYPE,
                                                           PAYMENT_COMMENT,
                                                           ROUTING_NUMBER,
                                                           ACCOUNT_NUMBER,
                                                           STANDARD_ENTRY_CLASS_CODE)
    SELECT CLAIMNO,
           POLICY_NUMBER,
           SUBID,
           ADD_DATE,
           CONVERT(VARCHAR(4), YEAR(ADD_DATE)) + 'M' + CASE
                                                            WHEN MONTH(ADD_DATE) < 10 THEN '0'
                                                            ELSE '' END + CONVERT(VARCHAR(2), MONTH(ADD_DATE)) + 'D'
           + CASE
                  WHEN DAY(ADD_DATE) < 10 THEN '0'
                  ELSE '' END + CONVERT(VARCHAR(2), DAY(ADD_DATE)) AS ADD_DATE_EDW,
           PROCESSED_DATE,
           CONVERT(VARCHAR(4), YEAR(PROCESSED_DATE)) + 'M' + CASE
                                                                  WHEN MONTH(PROCESSED_DATE) < 10 THEN '0'
                                                                  ELSE '' END
           + CONVERT(VARCHAR(2), MONTH(PROCESSED_DATE)) + 'D' + CASE
                                                                     WHEN DAY(PROCESSED_DATE) < 10 THEN '0'
                                                                     ELSE '' END
           + CONVERT(VARCHAR(2), DAY(PROCESSED_DATE)) AS PROCESSED_DATE_EDW,
           DUE_DATE,
           CONVERT(VARCHAR(4), YEAR(DUE_DATE)) + 'M' + CASE
                                                            WHEN MONTH(DUE_DATE) < 10 THEN '0'
                                                            ELSE '' END + CONVERT(VARCHAR(2), MONTH(DUE_DATE)) + 'D'
           + CASE
                  WHEN DAY(DUE_DATE) < 10 THEN '0'
                  ELSE '' END + CONVERT(VARCHAR(2), DAY(DUE_DATE)) AS DUE_DATE_EDW,
           APPROVALID,
           ISNULL('DRW_' + RTRIM(LTRIM(APPROVALID)), '-9999') APPROVALID_EDW,
           APPROVALNAME,
           AMOUNTPAID,
           AMOUNTRECOVERED,
           PAYMENTMETHOD,
           TRANSACTIONTYPE,
           RESERVECATEGORY,
           CASE RESERVECATEGORY
                WHEN 'LAE' THEN '614218'
                WHEN 'Indemnity' THEN '614226'
                WHEN 'Defense' THEN '614222'
                WHEN 'Medical' THEN '614226'
                ELSE '7203415' END AS RESERVECATEGORY_EDW,
           PAYEE,
           CHECK_COMMENT,
           FINPRODGRP,
           ASLOB,
           BRANCHDESC,
           PAYMENT_ID,
           PAYEE_ID,
           'DRPY' + CAST(PAYEE_ID AS VARCHAR(10)) AS PAYEE_ID_EDW,
           CLAIM_ID,
           CLAIMANT_ID,
           'DRCL' + CAST(CLAIMANT_ID AS VARCHAR(10)) AS CLAIMANT_ID_EDW,
           CAST(CARRIER AS VARCHAR(25)) AS CARRIER,
           CAST(CASE
                     WHEN CARRIER = 'DNA' THEN 'DRI_DANA'
                     WHEN CARRIER = 'DSI' THEN 'DRI_DASE'
                     WHEN CARRIER = 'CSIC' THEN 'DRI_CASP'
                     WHEN CARRIER = 'PRIC' THEN 'DRI_PLRI'
                     ELSE '-999' END AS VARCHAR(25)) AS CARRIER_EDW,
           CAST(RESERVEGROUP AS VARCHAR(50)) AS RESERVEGROUP,
           CAST(COVERAGE AS VARCHAR(50)) AS COVERAGE,
           cast(INVOICE_NUMBER AS VARCHAR(35)) AS INVOICE_NUMBER,
           cast(MEDICAL_1099 AS VARCHAR(2)) AS MEDICAL_1099,
           cast(ATTORNEY_1099 AS VARCHAR(2)) AS ATTORNEY_1099,
           cast(CLAIMANT_OTHER_INCOME_1099 AS VARCHAR(2)) AS CLAIMANT_OTHER_INCOME_1099,
           DATAENTRYID,
           DATAENTRYNAME,
           ORIGINALCURRENCY,
           EXCHANGERATE,
           CURRENCY_CODE,
           CONVERSIONDATE,
           RESERVEMAPPINGKEY,
           PAYMENTDELIVERYTYPE,
           PAYMENT_COMMENT,
           ROUTING_NUMBER,
           ACCOUNT_NUMBER,
           STANDARD_ENTRY_CLASS_CODE
      FROM AW_SRC.darwin.V_EDW_CLAIM_GROSS_PAYMENTS

    UPDATE src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS
    SET SUBID = REPLICATE('0', 6 - LEN(SUBID)) + SUBID
    WHERE LEN(SUBID) < 6

    -- UPDATE TO FIX LEADING ZEROES ON ASLOB FIELD
    UPDATE src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS
    SET ASLOB = CAST(CAST(ASLOB AS INTEGER) AS VARCHAR(5))
    WHERE LEFT(ASLOB, 1) = '0'

    -- update aslob for AWW dragon policy 0312-5667 to marine cargo, dragon does not have marine cargo policy type
    update [SRC_DRW_DB].[dbo].[V_EDW_CLAIM_GROSS_PAYMENTS]
    set ASLOB = '80'
    where subid in (2948491,3120230,3413544,3679277,3953120,4218209) and ASLOB = '90' 

    update [SRC_DRW_DB].[dbo].[V_EDW_CLAIM_GROSS_PAYMENTS]
    set ASLOB = '91'
    where ASLOB = '90' 

    INSERT INTO src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES (CLAIMNO,
                                                           POLICY_NUMBER,
                                                           SUBID,
                                                           ADD_DATE,
                                                           ADD_DATE_EDW,
                                                           PROCESSED_DATE,
                                                           PROCESSED_DATE_EDW,
                                                           APPROVALID,
                                                           APPROVALID_EDW,
                                                           APPROVALNAME,
                                                           AMOUNT,
                                                           RESERVECATEGORY,
                                                           RESERVECATEGORY_EDW,
                                                           REASON,
                                                           FINPRODGRP,
                                                           ASLOB,
                                                           BRANCHDESC,
                                                           RESERVE_ID,
                                                           CLAIM_ID,
                                                           CLAIMANT_ID,
                                                           CLAIMANT_ID_EDW,
                                                           RESERVEGROUP,
                                                           COVERAGE,
                                                           CARRIER,
                                                           DATAENTRYID,
                                                           DATAENTRYNAME,
                                                           ORIGINALCURRENCY,
                                                           EXCHANGERATE,
                                                           CURRENCY_CODE,
                                                           CONVERSIONDATE,
                                                           RESERVEMAPPINGKEY)
    SELECT CLAIMNO,
           POLICY_NUMBER,
           SUBID,
           ADD_DATE,
           CONVERT(VARCHAR(4), YEAR(ADD_DATE)) + 'M' + CASE
                                                            WHEN MONTH(ADD_DATE) < 10 THEN '0'
                                                            ELSE '' END + CONVERT(VARCHAR(2), MONTH(ADD_DATE)) + 'D'
           + CASE
                  WHEN DAY(ADD_DATE) < 10 THEN '0'
                  ELSE '' END + CONVERT(VARCHAR(2), DAY(ADD_DATE)) AS ADD_DATE_EDW,
           PROCESSED_DATE,
           CONVERT(VARCHAR(4), YEAR(PROCESSED_DATE)) + 'M' + CASE
                                                                  WHEN MONTH(PROCESSED_DATE) < 10 THEN '0'
                                                                  ELSE '' END
           + CONVERT(VARCHAR(2), MONTH(PROCESSED_DATE)) + 'D' + CASE
                                                                     WHEN DAY(PROCESSED_DATE) < 10 THEN '0'
                                                                     ELSE '' END
           + CONVERT(VARCHAR(2), DAY(PROCESSED_DATE)) AS PROCESSED_DATE_EDW,
           APPROVALID,
           ISNULL('DRW_' + RTRIM(LTRIM(APPROVALID)), '-9999') APPROVALID_EDW,
           APPROVALNAME,
           AMOUNT,
           RESERVECATEGORY,
           CASE RESERVECATEGORY
                WHEN 'LAE' THEN '614218'
                WHEN 'Indemnity' THEN '614226'
                WHEN 'Defense' THEN '614222'
                WHEN 'Medical' THEN '614226'
                ELSE '7203415' END AS RESERVECATEGORY_EDW,
           REASON,
           FINPRODGRP,
           ASLOB,
           BRANCHDESC,
           RESERVE_ID,
           CLAIM_ID,
           CLAIMANT_ID,
           'DRCL' + CAST(CLAIMANT_ID AS VARCHAR(10)) AS CLAIMANT_ID_EDW,
           CAST(RESERVEGROUP AS VARCHAR(50)) AS RESERVEGROUP,
           CAST(COVERAGE AS VARCHAR(50)) AS COVERAGE,
           CARRIER,
           DATAENTRYID,
           DATAENTRYNAME,
           ORIGINALCURRENCY,
           EXCHANGERATE,
           CURRENCY_CODE,
           CONVERSIONDATE,
           RESERVEMAPPINGKEY
      FROM AW_SRC.darwin.V_EDW_CLAIM_GROSS_RESERVES

    UPDATE src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES
    SET SUBID = REPLICATE('0', 6 - LEN(SUBID)) + SUBID
    WHERE LEN(SUBID) < 6

    -- UPDATE TO FIX LEADING ZEROES ON ASLOB FIELD
    UPDATE src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES
    SET ASLOB = CAST(CAST(ASLOB AS INTEGER) AS VARCHAR(5))
    WHERE LEFT(ASLOB, 1) = '0'

    -- update aslob for AWW dragon policy 0312-5667 to marine cargo, dragon does not have marine cargo policy type
    update [SRC_DRW_DB].[dbo].[V_EDW_CLAIM_GROSS_RESERVES]
    set ASLOB = '80'
    where subid in (2948491,3120230,3413544,3679277,3953120,4218209) and ASLOB = '90' 

    update [SRC_DRW_DB].[dbo].[V_EDW_CLAIM_GROSS_RESERVES]
    set ASLOB = '91'
    where ASLOB = '90' 

    -- HANDLING BRANCH
    UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
       SET HANDLINGBRANCH = CASE HANDLINGBRANCH
                                 WHEN 'Farmington' THEN 'FARMGTN'
                                 WHEN 'Boston' THEN 'BOSTON'
                                 ELSE UPPER(HANDLINGBRANCH)END


    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_ATTORNEY ([ATTORNEY_FIRM_NAME1],
                                                              [ATTORNEY_FIRM_NAME2],
                                                              [LITIGATION_ID],
                                                              [CLAIM_ID],
                                                              [CLAIMNO],
                                                              [VENDOR_ID],
                                                              [LAST_NAME],
                                                              [FIRST_NAME],
                                                              [MIDDLE_NAME],
                                                              [LITIGATION_VENDOR_NAME],
                                                              [LITIGATION_VENDOR_TYPE_DESC],
                                                              [ADDRESS1],
                                                              [ADDRESS2],
                                                              [CITY],
                                                              [STATE_CODE],
                                                              [ZIP_CODE],
                                                              [COUNTRY_CODE],
                                                              [EMAIL],
                                                              [HOME_PHONE],
                                                              [WORK_PHONE],
                                                              [FAX_PHONE],
                                                              [CELLULAR_PHONE],
                                                              [PAGER],
                                                              [LITIGATION_VENDOR_COMMENT],
                                                              [RATING_DESC],
                                                              [ADD_DATE],
                                                              [ADD_USER],
                                                              [EDIT_DATE],
                                                              [EDIT_USER],
                                                              [CLAIMANT_NUMBER])
    SELECT [ATTORNEY_FIRM_NAME1],
           [ATTORNEY_FIRM_NAME2],
           [LITIGATION_ID],
           [CLAIM_ID],
           [CLAIMNO],
           [VENDOR_ID],
           [LAST_NAME],
           [FIRST_NAME],
           [MIDDLE_NAME],
           [LITIGATION_VENDOR_NAME],
           [LITIGATION_VENDOR_TYPE_DESC],
           [ADDRESS1],
           [ADDRESS2],
           [CITY],
           [STATE_CODE],
           [ZIP_CODE],
           [COUNTRY_CODE],
           [EMAIL],
           [HOME_PHONE],
           [WORK_PHONE],
           [FAX_PHONE],
           [CELLULAR_PHONE],
           [PAGER],
           [LITIGATION_VENDOR_COMMENT],
           [RATING_DESC],
           [ADD_DATE],
           [ADD_USER],
           [EDIT_DATE],
           [EDIT_USER],
           [CLAIMANT_NUMBER]
      FROM [AW_SRC].[darwin].[V_EDW_CLAIM_ATTORNEY]

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_LITIGATION (ClaimNo,
                                                                litigation_id,
                                                                venue_state_code,
                                                                settlement_date,
                                                                settlement_amount,
                                                                jurisdiction,
                                                                jurisdiction_desc,
                                                                status,
                                                                litigation_type_desc,
                                                                docket_number,
                                                                asplaintiff_name,
                                                                case_name,
                                                                venue_city,
                                                                venue_county,
                                                                filed_date,
                                                                served_date,
                                                                assigned_to_defense_date,
                                                                representation_notice_date,
                                                                magistrate,
                                                                judge_name,
                                                                add_date,
                                                                adduserid,
                                                                edit_date,
                                                                edituserid,
                                                                award_date,
                                                                litigation_result_desc,
                                                                court_disposition_date,
                                                                litigation_cause_desc,
                                                                [CLAIM_ID],
                                                                [EXAMINER_CODE],
                                                                [CARRIER],
                                                                [INSURED],
                                                                [LITIGATION_TYPE],
                                                                [LITIGATION_CAUSE],
                                                                [LITIGATION_STATUS],
                                                                [RESULT],
                                                                [DOCKET_NO],
                                                                [APPEALING_PARTY_CODE],
                                                                [ISSUE_DESC],
                                                                [STATUS_DATE],
                                                                [LITIGATION_MATTER_NUMBER],
                                                                [LEGAL_BILL_REVIEW_ID],
                                                                [NOTICE_OF_REP],
                                                                [LETTER_90DAY_DATE],
                                                                [PRO_SE_INDICATOR],
                                                                [LITIGATION_OVERSIGHT_CODE],
                                                                [JURISDICTION_DESC_MANUAL],
                                                                [LITIGATION_BUDGET],
                                                                [COURT_CODE],
                                                                [COURT_LOCATION],
                                                                [COURT_ROOM],
                                                                [JUDGE_CODE],
                                                                [LITIGATION_STATE],
                                                                [DEMAND],
                                                                [DEMAND_DATE],
                                                                [STATUTORY_DEMAND],
                                                                [STATUTORY_DEMAND_DATE],
                                                                [APPEALED],
                                                                [APPEAL_DATE],
                                                                [TRIAL_RESULT],
                                                                [APPEAL_RESULT],
                                                                [RECORD_APPEAL_REC_DATE],
                                                                [MRMC_RESULT_CODE],
                                                                [ARBITRATION_AMOUNT],
                                                                [MSJ_DATE],
                                                                [MSJ_RESULT_DATE],
                                                                [MSJ_RESULT_CODE],
                                                                [MSJ_RESULT_DESC],
                                                                [DEMURRER_DATE],
                                                                [DEMURRER_RESULT_DATE],
                                                                [DEMURRER_RESULT_CODE],
                                                                [PENALTY_AMOUNT],
                                                                [FINE_AMOUNT],
                                                                [SETTLED_BY_CODE],
                                                                [SETTLEMENT_TERMS],
                                                                [INITIATED_BY_OUTSIDE_COUNSEL],
                                                                [LEGAL_SECRETARY],
                                                                [PARALEGAL],
                                                                [SETTLEMENT_TYPE_CODE],
                                                                [SETTLEMENT_TYPE_EXPLANATION],
                                                                [PRIMARY_STATUS],
                                                                [SETTLEMENT_STATUS_CODE],
                                                                [SETTLEMENT_STATUS_EXPLANATION],
                                                                [SETTLEMENT_STATUS_DATE],
                                                                [AWARD_CALC_TYPE_CODE],
                                                                [STIPULATION_SENT_DATE],
                                                                [STIPULATION_ISSUE_DATE],
                                                                [REQUESTED_BY],
                                                                [REQUEST_RECEIVED_FROM_CODE],
                                                                [MAILED_DATE],
                                                                [FINAL_DATE],
                                                                [DISPUTED],
                                                                [AUTHORITY_APPROVED_AMOUNT1],
                                                                [AUTHORITY_APPROVED_AMOUNT2],
                                                                [AUTHORITY_APPROVED_AMOUNT3],
                                                                [AUTHORITY_APPROVED_AMOUNT4],
                                                                [AUTHORITY_APPROVED_AMOUNT5],
                                                                PLAINTIFF_TYPE,
                                                                PLAINTIFF_TYPE_DESC)
    SELECT claimno,
           litigation_id,
           venue_state_code,
           settlement_date,
           settlement_amount,
           jurisdiction,
           jurisdiction_desc,
           status,
           litigation_type_desc,
           docket_number,
           plaintiff_name,
           case_name,
           venue_city,
           venue_county,
           filed_date,
           served_date,
           assigned_to_defense_date,
           representation_notice_date,
           magistrate,
           judge_name,
           add_date,
           adduserid,
           edit_date,
           edituserid,
           award_date,
           litigation_result_desc,
           court_disposition_date,
           litigation_cause_desc,
           [CLAIM_ID],
           [EXAMINER_CODE],
           [CARRIER],
           [INSURED],
           [LITIGATION_TYPE],
           [LITIGATION_CAUSE],
           [LITIGATION_STATUS],
           [RESULT],
           [DOCKET_NO],
           [APPEALING_PARTY_CODE],
           [ISSUE_DESC],
           [STATUS_DATE],
           [LITIGATION_MATTER_NUMBER],
           [LEGAL_BILL_REVIEW_ID],
           [NOTICE_OF_REP],
           [LETTER_90DAY_DATE],
           [PRO_SE_INDICATOR],
           [LITIGATION_OVERSIGHT_CODE],
           [JURISDICTION_DESC_MANUAL],
           [LITIGATION_BUDGET],
           [COURT_CODE],
           [COURT_LOCATION],
           [COURT_ROOM],
           [JUDGE_CODE],
           [LITIGATION_STATE],
           [DEMAND],
           [DEMAND_DATE],
           [STATUTORY_DEMAND],
           [STATUTORY_DEMAND_DATE],
           [APPEALED],
           [APPEAL_DATE],
           [TRIAL_RESULT],
           [APPEAL_RESULT],
           [RECORD_APPEAL_REC_DATE],
           [MRMC_RESULT_CODE],
           [ARBITRATION_AMOUNT],
           [MSJ_DATE],
           [MSJ_RESULT_DATE],
           [MSJ_RESULT_CODE],
           [MSJ_RESULT_DESC],
           [DEMURRER_DATE],
           [DEMURRER_RESULT_DATE],
           [DEMURRER_RESULT_CODE],
           [PENALTY_AMOUNT],
           [FINE_AMOUNT],
           [SETTLED_BY_CODE],
           [SETTLEMENT_TERMS],
           [INITIATED_BY_OUTSIDE_COUNSEL],
           [LEGAL_SECRETARY],
           [PARALEGAL],
           [SETTLEMENT_TYPE_CODE],
           [SETTLEMENT_TYPE_EXPLANATION],
           [PRIMARY_STATUS],
           [SETTLEMENT_STATUS_CODE],
           [SETTLEMENT_STATUS_EXPLANATION],
           [SETTLEMENT_STATUS_DATE],
           [AWARD_CALC_TYPE_CODE],
           [STIPULATION_SENT_DATE],
           [STIPULATION_ISSUE_DATE],
           [REQUESTED_BY],
           [REQUEST_RECEIVED_FROM_CODE],
           [MAILED_DATE],
           [FINAL_DATE],
           [DISPUTED],
           [AUTHORITY_APPROVED_AMOUNT1],
           [AUTHORITY_APPROVED_AMOUNT2],
           [AUTHORITY_APPROVED_AMOUNT3],
           [AUTHORITY_APPROVED_AMOUNT4],
           [AUTHORITY_APPROVED_AMOUNT5],
           PLAINTIFF_TYPE,
           PLAINTIFF_TYPE_DESC
      FROM aw_src.darwin.V_EDW_CLAIM_LITIGATION

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_LITIGATION_TYPES (CLAIMNO,
                                                                      LITIGATION_TYPE_DESC1,
                                                                      LITIGATION_TYPE_DESC2,
                                                                      LITIGATION_TYPE_DESC3,
                                                                      LITIGATION_TYPE_DESC4,
                                                                      LITIGATION_TYPE_DESC5,
                                                                      LITIGATION_TYPE_DESC6,
                                                                      LITIGATION_TYPE_DESC7,
                                                                      LITIGATION_TYPE_DESC8,
                                                                      LITIGATION_TYPE_DESC9,
                                                                      LITIGATION_TYPE_DESC10)
    SELECT CLAIMNO,
           LITIGATION_TYPE_DESC1,
           LITIGATION_TYPE_DESC2,
           LITIGATION_TYPE_DESC3,
           LITIGATION_TYPE_DESC4,
           LITIGATION_TYPE_DESC5,
           LITIGATION_TYPE_DESC6,
           LITIGATION_TYPE_DESC7,
           LITIGATION_TYPE_DESC8,
           LITIGATION_TYPE_DESC9,
           LITIGATION_TYPE_DESC10
      FROM aw_src.darwin.V_EDW_CLAIM_LITIGATION_TYPES

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_CONTACT (CLAIMNO,
                                                             CONTACT_TYPE_CODE,
                                                             CONTACT_TYPE_DESC,
                                                             CONTACT_NAME,
                                                             ADDRESS1,
                                                             ADDRESS2,
                                                             CITY,
                                                             STATE_CODE,
                                                             ZIP_CODE,
                                                             COUNTRY_CODE,
                                                             TAX_ID,
                                                             CONTACT_FIRST_NAME,
                                                             CONTACT_LAST_NAME,
                                                             PHONE,
                                                             FAX,
                                                             PAGER,
                                                             CELLULAR,
                                                             EMAIL,
                                                             CONTACT_INSURER,
                                                             CONTACT_ATTORNEY,
                                                             CONTACT_ATTORNEY_PHONE,
                                                             ADD_DATE,
                                                             ADD_USER_ID,
                                                             ADD_USER_NAME,
                                                             EDIT_DATE,
                                                             EDIT_USER_ID,
                                                             EDIT_USER_NAME,
                                                             INCIDENT_LEVEL,
                                                             FIRM_NAME1,
                                                             FIRM_NAME2,
                                                             FIRM_ADDRESS1,
                                                             FIRM_ADDRESS2,
                                                             FIRM_CITY,
                                                             FIRM_STATE_CODE,
                                                             FIRM_ZIP_CODE,
                                                             FIRM_COUNTRY_CODE,
                                                             FIRM_PHONE,
                                                             FIRM_FAX,
                                                             LICENSE_NUMBER,
                                                             BIRTH_DATE,
                                                             CONTACT_RELATED_NAME,
                                                             CONTACT_RELATED_ID,
                                                             CONTACT_ID,
                                                             CLAIM_ID,
                                                             CLAIMANT_ID,
                                                             CONTACT_COMMENT)
    SELECT CLAIMNO,
           CONTACT_TYPE_CODE,
           CONTACT_TYPE_DESC,
           CONTACT_NAME,
           ADDRESS1,
           ADDRESS2,
           CITY,
           STATE_CODE,
           ZIP_CODE,
           COUNTRY_CODE,
           TAX_ID,
           CONTACT_FIRST_NAME,
           CONTACT_LAST_NAME,
           PHONE,
           FAX,
           PAGER,
           CELLULAR,
           EMAIL,
           CONTACT_INSURER,
           CONTACT_ATTORNEY,
           CONTACT_ATTORNEY_PHONE,
           ADD_DATE,
           ADD_USER_ID,
           ADD_USER_NAME,
           EDIT_DATE,
           EDIT_USER_ID,
           EDIT_USER_NAME,
           INCIDENT_LEVEL,
           FIRM_NAME1,
           FIRM_NAME2,
           FIRM_ADDRESS1,
           FIRM_ADDRESS2,
           FIRM_CITY,
           FIRM_STATE_CODE,
           FIRM_ZIP_CODE,
           FIRM_COUNTRY_CODE,
           FIRM_PHONE,
           FIRM_FAX,
           LICENSE_NUMBER,
           BIRTH_DATE,
           CONTACT_RELATED_NAME,
           CONTACT_RELATED_ID,
           CONTACT_ID,
           CLAIM_ID,
           CLAIMANT_ID,
           CONTACT_COMMENT
      FROM aw_src.darwin.V_EDW_CLAIM_CONTACT

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_DIARY (CLAIMNO,
                                                           DIARY_PRIORITY_DESC,
                                                           RECIPIENTID,
                                                           RECIPIENTNAME,
                                                           DIARY_TYPE_CODE,
                                                           DIARY_TYPE_DESC,
                                                           REVIEW_DATE,
                                                           DIARY_MESSAGE,
                                                           COMPLETED,
                                                           ADD_DATE,
                                                           ADD_USER_ID,
                                                           ADD_USER_NAME,
                                                           EDIT_DATE,
                                                           EDIT_USER_ID,
                                                           EDIT_USER_NAME,
                                                           DIARY_ID,
                                                           CLAIM_ID,
                                                           CLAIMANT_ID)
    SELECT CLAIMNO,
           DIARY_PRIORITY_DESC,
           RECIPIENTID,
           RECIPIENTNAME,
           DIARY_TYPE_CODE,
           DIARY_TYPE_DESC,
           REVIEW_DATE,
           DIARY_MESSAGE,
           COMPLETED,
           ADD_DATE,
           ADD_USER_ID,
           ADD_USER_NAME,
           EDIT_DATE,
           EDIT_USER_ID,
           EDIT_USER_NAME,
           DIARY_ID,
           CLAIM_ID,
           CLAIMANT_ID
      FROM aw_src.darwin.V_EDW_CLAIM_DIARY

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_VEHICLE_MASTER (CLAIMNO,
                                                                    CLAIM_ID,
                                                                    VEHICLE_ID,
                                                                    VEHICLE_YEAR,
                                                                    VEHICLE_MAKE_CODE,
                                                                    VEHICLE_MAKE_DESC,
                                                                    VEHICLE_MODEL_CODE,
                                                                    VEHICLE_MODEL_DESC,
                                                                    VEHICLE_REGISTRATION_NUMBER,
                                                                    VIN,
                                                                    DRIVER_FIRST_NAME,
                                                                    DRIVER_LAST_NAME,
                                                                    DRIVER_NAME,
                                                                    DRIVER_ADDRESS1,
                                                                    DRIVER_ADDRESS2,
                                                                    DRIVER_CITY,
                                                                    DRIVER_STATE_CODE,
                                                                    DRIVER_ZIP_CODE,
                                                                    DRIVER_COUNTRY_CODE,
                                                                    DRIVER_CLAIMANT_ID,
                                                                    VEHICLE_INSURER_POLICY_NUMBER,
                                                                    VEHICLE_INSURER_CLAIM_NUMBER,
                                                                    VEHICLE_INSURER_NAME,
                                                                    VEHICLE_INSURER_ADDRESS1,
                                                                    VEHICLE_INSURER_ADDRESS2,
                                                                    VEHICLE_INSURER_CITY,
                                                                    VEHICLE_INSURER_STATE_CODE,
                                                                    VEHICLE_INSURER_ZIP_CODE,
                                                                    VEHICLE_INSURER_LAST_NAME,
                                                                    VEHICLE_INSURER_FIRST_NAME,
                                                                    VEHICLE_INSURER_PHONE,
                                                                    VEHICLE_INSURER_FAX,
                                                                    VEHICLE_INSURER_EMAIL,
                                                                    VEHICLE_INSURER_POLICY_DESC,
                                                                    FRONT_BELTS_USED,
                                                                    FRONT_BELTS_OPERATIVE,
                                                                    DRIVER_RESTRAINT,
                                                                    DRIVER_RESTRAINT_DEPLOYED,
                                                                    PASSENGER_RESTRAINT,
                                                                    PASSENGER_RESTRAINT_DEPLOYED,
                                                                    REAR_BELTS_USED,
                                                                    REAR_BELTS_OPERATIVE,
                                                                    TIRE_CONDITION_CODE,
                                                                    WINDOW_CONDITION_CODE,
                                                                    BRAKE_CONDITION_CODE,
                                                                    VEHICLE_REGISTERED_OWNER,
                                                                    REGISTERED_OWNER_ADDRESS1,
                                                                    REGISTERED_OWNER_ADDRESS2,
                                                                    REGISTERED_OWNER_CITY,
                                                                    REGISTERED_OWNER_STATE_CODE,
                                                                    REGISTERED_OWNER_ZIP_CODE,
                                                                    REGISTERED_OWNER_COUNTRY_CODE,
                                                                    VEHICLE_CLAIMANT_ID,
                                                                    VEHICLE_TYPE_CODE,
                                                                    DRIVER_TYPE_CODE,
                                                                    DRIVER_DUI,
                                                                    DRIVER_EMAIL,
                                                                    DRIVER_BIRTHDATE,
                                                                    DRIVER_PREFERRED,
                                                                    VEHICLE_OWNERSHIP_CODE,
                                                                    REGISTRATION_STATE_CODE,
                                                                    VEHICLE_SALVAGE_TYPE_CODE,
                                                                    DAMAGE_AMOUNT,
                                                                    COST_OF_REPAIR_AMOUNT,
                                                                    TAKE_SALVAGE,
                                                                    TITLE_RECEIVED_DATE,
                                                                    SALVAGE_FORWARDED_DATE,
                                                                    SALVAGE_SALE_DATE,
                                                                    SALVAGE_PROCEEDS_DATE,
                                                                    SALVAGE_PROCEEDS_AMOUNT,
                                                                    VEHICLE_HOLD,
                                                                    VEHICLE_HOLD_BEGIN_DATE,
                                                                    VEHICLE_HOLD_END_DATE,
                                                                    VEHICLE_HOLD_REASON_CODE,
                                                                    VEHICLE_HOLD_LOCATION,
                                                                    VEHICLE_HOLD_COMMENTS,
                                                                    VEHICLE_INSURER2_POLICY_NUMBER,
                                                                    VEHICLE_INSURER2_CLAIM_NUMBER,
                                                                    VEHICLE_INSURER2_NAME,
                                                                    VEHICLE_INSURER2_ADDRESS1,
                                                                    VEHICLE_INSURER2_ADDRESS2,
                                                                    VEHICLE_INSURER2_CITY,
                                                                    VEHICLE_INSURER2_STATE_CODE,
                                                                    VEHICLE_INSURER2_ZIP_CODE,
                                                                    VEHICLE_INSURER2_LAST_NAME,
                                                                    VEHICLE_INSURER2_FIRST_NAME,
                                                                    VEHICLE_INSURER2_PHONE,
                                                                    VEHICLE_INSURER2_FAX,
                                                                    VEHICLE_INSURER2_EMAIL,
                                                                    VEHICLE_INSURER2_POLICY_DESC,
                                                                    ADD_DATE,
                                                                    ADD_USER_ID,
                                                                    ADD_USER_NAME,
                                                                    EDIT_DATE,
                                                                    EDIT_USER_ID,
                                                                    EDIT_USER_NAME,
                                                                    DRIVER_PHONE_NUMBER,
                                                                    CURRENT_VEHICLE_LOCATION,
                                                                    GARAGED_STATE_CODE,
                                                                    VEHICLE_AMOUNT,
                                                                    PURCHASED_DATE,
                                                                    OWNER_NUMBER,
                                                                    VEHICLE_RELATED_NAME,
                                                                    VEHICLE_RELATED_ID,
                                                                    RELATED_ID,
                                                                    SYSTEM_TYPE_CODE,
                                                                    ASSET_NUMBER,
                                                                    ASSET_ID,
                                                                    -- 18 new columns added 06/29/2016
                                                                    DRIVER_ADDTL_PASS,
                                                                    DRIVER_EMPL_CUST,
                                                                    DRIVER_EMPLOY_TITLE,
                                                                    DRIVER_SEATBELT,
                                                                    DRIVER_VIOLATION,
                                                                    PASSENGER_SEATBELT,
                                                                    PASSENGER_DOB,
                                                                    SLIP_FALL,
                                                                    TRAFFIC_CONTROL,
                                                                    TRAFFIC_CONTROL_OTHER,
                                                                    VEHICLE_ACC_DESC,
                                                                    VEHICLE_DEMO,
                                                                    VEHICLE_FURNISHED,
                                                                    VEHICLE_LEFT_TURN,
                                                                    VEHICLE_LOANER,
                                                                    NEW_USED,
                                                                    VEHICLE_PLATE_NO,
                                                                    VEHICLE_STORAGE_DAYS,
                                                                    VEHICLE_DAMAGE_DESC)
    SELECT CLAIMNO,
           CLAIM_ID,
           VEHICLE_ID,
           VEHICLE_YEAR,
           VEHICLE_MAKE_CODE,
           VEHICLE_MAKE_DESC,
           VEHICLE_MODEL_CODE,
           VEHICLE_MODEL_DESC,
           VEHICLE_REGISTRATION_NUMBER,
           VIN,
           DRIVER_FIRST_NAME,
           DRIVER_LAST_NAME,
           DRIVER_NAME,
           DRIVER_ADDRESS1,
           DRIVER_ADDRESS2,
           DRIVER_CITY,
           DRIVER_STATE_CODE,
           DRIVER_ZIP_CODE,
           DRIVER_COUNTRY_CODE,
           DRIVER_CLAIMANT_ID,
           VEHICLE_INSURER_POLICY_NUMBER,
           VEHICLE_INSURER_CLAIM_NUMBER,
           VEHICLE_INSURER_NAME,
           VEHICLE_INSURER_ADDRESS1,
           VEHICLE_INSURER_ADDRESS2,
           VEHICLE_INSURER_CITY,
           VEHICLE_INSURER_STATE_CODE,
           VEHICLE_INSURER_ZIP_CODE,
           VEHICLE_INSURER_LAST_NAME,
           VEHICLE_INSURER_FIRST_NAME,
           VEHICLE_INSURER_PHONE,
           VEHICLE_INSURER_FAX,
           VEHICLE_INSURER_EMAIL,
           VEHICLE_INSURER_POLICY_DESC,
           FRONT_BELTS_USED,
           FRONT_BELTS_OPERATIVE,
           DRIVER_RESTRAINT,
           DRIVER_RESTRAINT_DEPLOYED,
           PASSENGER_RESTRAINT,
           PASSENGER_RESTRAINT_DEPLOYED,
           REAR_BELTS_USED,
           REAR_BELTS_OPERATIVE,
           TIRE_CONDITION_CODE,
           WINDOW_CONDITION_CODE,
           BRAKE_CONDITION_CODE,
           VEHICLE_REGISTERED_OWNER,
           REGISTERED_OWNER_ADDRESS1,
           REGISTERED_OWNER_ADDRESS2,
           REGISTERED_OWNER_CITY,
           REGISTERED_OWNER_STATE_CODE,
           REGISTERED_OWNER_ZIP_CODE,
           REGISTERED_OWNER_COUNTRY_CODE,
           VEHICLE_CLAIMANT_ID,
           VEHICLE_TYPE_CODE,
           DRIVER_TYPE_CODE,
           DRIVER_DUI,
           DRIVER_EMAIL,
           DRIVER_BIRTHDATE,
           DRIVER_PREFERRED,
           VEHICLE_OWNERSHIP_CODE,
           REGISTRATION_STATE_CODE,
           VEHICLE_SALVAGE_TYPE_CODE,
           DAMAGE_AMOUNT,
           COST_OF_REPAIR_AMOUNT,
           TAKE_SALVAGE,
           TITLE_RECEIVED_DATE,
           SALVAGE_FORWARDED_DATE,
           SALVAGE_SALE_DATE,
           SALVAGE_PROCEEDS_DATE,
           SALVAGE_PROCEEDS_AMOUNT,
           VEHICLE_HOLD,
           VEHICLE_HOLD_BEGIN_DATE,
           VEHICLE_HOLD_END_DATE,
           VEHICLE_HOLD_REASON_CODE,
           VEHICLE_HOLD_LOCATION,
           VEHICLE_HOLD_COMMENTS,
           VEHICLE_INSURER2_POLICY_NUMBER,
           VEHICLE_INSURER2_CLAIM_NUMBER,
           VEHICLE_INSURER2_NAME,
           VEHICLE_INSURER2_ADDRESS1,
           VEHICLE_INSURER2_ADDRESS2,
           VEHICLE_INSURER2_CITY,
           VEHICLE_INSURER2_STATE_CODE,
           VEHICLE_INSURER2_ZIP_CODE,
           VEHICLE_INSURER2_LAST_NAME,
           VEHICLE_INSURER2_FIRST_NAME,
           VEHICLE_INSURER2_PHONE,
           VEHICLE_INSURER2_FAX,
           VEHICLE_INSURER2_EMAIL,
           VEHICLE_INSURER2_POLICY_DESC,
           ADD_DATE,
           ADD_USER_ID,
           ADD_USER_NAME,
           EDIT_DATE,
           EDIT_USER_ID,
           EDIT_USER_NAME,
           DRIVER_PHONE_NUMBER,
           CURRENT_VEHICLE_LOCATION,
           GARAGED_STATE_CODE,
           VEHICLE_AMOUNT,
           PURCHASED_DATE,
           OWNER_NUMBER,
           VEHICLE_RELATED_NAME,
           VEHICLE_RELATED_ID,
           RELATED_ID,
           SYSTEM_TYPE_CODE,
           ASSET_NUMBER,
           ASSET_ID,
           DRIVER_ADDTL_PASS,
           DRIVER_EMPL_CUST,
           DRIVER_EMPLOY_TITLE,
           DRIVER_SEATBELT,
           DRIVER_VIOLATION,
           PASSENGER_SEATBELT,
           PASSENGER_DOB,
           SLIP_FALL,
           TRAFFIC_CONTROL,
           TRAFFIC_CONTROL_OTHER,
           VEHICLE_ACC_DESC,
           VEHICLE_DEMO,
           VEHICLE_FURNISHED,
           VEHICLE_LEFT_TURN,
           VEHICLE_LOANER,
           NEW_USED,
           VEHICLE_PLATE_NO,
           VEHICLE_STORAGE_DAYS,
           VEHICLE_DAMAGE_DESC
      FROM aw_src.darwin.V_EDW_CLAIM_VEHICLE_MASTER;


    -- 08/26/2015 CLAIMANT_LOG SCRIPT ADDED

    INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_AWAC_CLAIMANT_LOG (CLAIMNO,
                                                                 SEVERITY_CODE,
                                                                 SEVERITY_CODE_PRIOR,
                                                                 EDIT_DATE,
                                                                 EDIT_USER_ID,
                                                                 EDIT_USER_NAME,
                                                                 CLAIM_ID,
                                                                 CLAIMANT_ID)
    SELECT CLAIMNO,
           SEVERITY_CODE,
           SEVERITY_CODE_PRIOR,
           EDIT_DATE,
           EDIT_USER_ID,
           EDIT_USER_NAME,
           CLAIM_ID,
           CLAIMANT_ID
      FROM AW_SRC.darwin.V_EDW_AWAC_CLAIMANT_LOG



    -- 02/22/2016 LOOKUP_DRAGON_CLAIM_SUBROGATION table script added            


    INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_CLAIM_SUBROGATION] ([CLAIMNO],
                                                                       [CLAIM_ID],
                                                                       [SUBROGATION_ID],
                                                                       [CLIENT_CODE],
                                                                       [INSURANCE_TYPE],
                                                                       [SUBROGATION_JURISDICTION_CODE],
                                                                       [SUBROGATION_STATUS_CODE],
                                                                       [SUBROGATION_TYPE_CODE],
                                                                       [COUNSEL_ASSIGNED_DATE],
                                                                       [LITIGATION_OVERSIGHT_CODE],
                                                                       [LETTER_90DAY_DATE],
                                                                       [FILED_DATE],
                                                                       [SERVED_DATE],
                                                                       [STATUTE_DATE],
                                                                       [CASE_NAME],
                                                                       [DOCKET_NUMBER],
                                                                       [COURT_CODE],
                                                                       [JUDGE_CODE],
                                                                       [SETTLEMENT_DATE],
                                                                       SUBROGATION_AMOUNT,
                                                                       [SUBROGATION_RESULT_CODE],
                                                                       [SETTLEMENT_TERMS],
                                                                       [ADD_DATE],
                                                                       [ADD_USER],
                                                                       [EDIT_DATE],
                                                                       [EDIT_USER],
                                                                       [SUBRO_SETTLED_BY_CODE],
                                                                       RECOVERY_AMOUNT,
                                                                       DEDUCTIBLE,
                                                                       [CLOSED_DATE],
                                                                       [PARALEGAL],
                                                                       [REFERRAL_DATE],
                                                                       [SUBROGATION_JURISDICTION_DESC],
                                                                       [SUBROGATION_STATUS_DESC],
                                                                       [SUBROGATION_TYPE_DESC],
                                                                       [SUBROGATION_RESULT_DESC],
                                                                       [ADD_USER_NAME],
                                                                       [EDIT_USER_NAME],
                                                                       [COURT],
                                                                       [FIRSTPRIORITYRECOVERY_CODE],
                                                                       [FIRSTPRIORITYRECOVERY],
                                                                       [JURISDICTION],
                                                                       [RECOVERY_TYPE_CODE],
                                                                       [RECOVERYTYPE],
                                                                       [HANDLINGATTORNEY],
                                                                       [SUBROGATION_FIRM_NAME1],
                                                                       [SUBROGATION_FIRM_NAME2])
    SELECT [CLAIMNO],
           [CLAIM_ID],
           [SUBROGATION_ID],
           [CLIENT_CODE],
           [INSURANCE_TYPE],
           [SUBROGATION_JURISDICTION_CODE],
           [SUBROGATION_STATUS_CODE],
           [SUBROGATION_TYPE_CODE],
           [COUNSEL_ASSIGNED_DATE],
           [LITIGATION_OVERSIGHT_CODE],
           [LETTER_90DAY_DATE],
           [FILED_DATE],
           [SERVED_DATE],
           [STATUTE_DATE],
           [CASE_NAME],
           [DOCKET_NUMBER],
           [COURT_CODE],
           [JUDGE_CODE],
           [SETTLEMENT_DATE],
           [SETTLEMENT_AMOUNT] AS SUBROGATION_AMOUNT,
           [SUBROGATION_RESULT_CODE],
           [SETTLEMENT_TERMS],
           [ADD_DATE],
           [ADD_USER],
           [EDIT_DATE],
           [EDIT_USER],
           [SUBRO_SETTLED_BY_CODE],
           [CREDIT_AMOUNT] AS RECOVERY_AMOUNT,
           [LIEN_AMOUNT] AS DEDUCTIBLE,
           [CLOSED_DATE],
           [PARALEGAL],
           [REFERRAL_DATE],
           [SUBROGATION_JURISDICTION_DESC],
           [SUBROGATION_STATUS_DESC],
           [SUBROGATION_TYPE_DESC],
           [SUBROGATION_RESULT_DESC],
           [ADD_USER_NAME],
           [EDIT_USER_NAME],
           [COURT],
           [FIRSTPRIORITYRECOVERY_CODE],
           [FIRSTPRIORITYRECOVERY],
           [JURISDICTION],
           [RECOVERY_TYPE_CODE],
           [RECOVERYTYPE],
           [HANDLINGATTORNEY],
           [SUBROGATION_FIRM_NAME1],
           [SUBROGATION_FIRM_NAME2]
      FROM [AW_SRC].[darwin].[V_EDW_CLAIM_SUBROGATION];


    -- 07/08/2016  [dbo].[LOOKUP_EDW_CLAIM_LOG] & [dbo].[LOOKUP_EDW_CLAIMANT_LOG] Lookup table script added    

    --[dbo].[LOOKUP_EDW_CLAIM_LOG]
    INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_EDW_CLAIM_LOG] ([CLAIMNO],
                                                            [CLAIM_ID],
                                                            [LOG_ID],
                                                            [EDIT_DATE],
                                                            [EDIT_USER],
                                                            [ADJUSTING_OFFICE_CODE],
                                                            [ADJUSTING_OFFICE_CODE_PRIOR],
                                                            [EXAMINER_CODE],
                                                            [EXAMINER_CODE_PRIOR],
                                                            [EXAMINER_START_DATE],
                                                            [EXAMINER_START_DATE_PRIOR],
                                                            [INCIDENT_TYPE_CODE],
                                                            [INCIDENT_TYPE_CODE_PRIOR],
                                                            [CLAIM_CAUSE_CODE],
                                                            [CLAIM_CAUSE_CODE_PRIOR],
                                                            [INCIDENT_DATE],
                                                            [INCIDENT_DATE_PRIOR],
                                                            [CLAIMS_MADE_DATE],
                                                            [CLAIMS_MADE_DATE_PRIOR],
                                                            [DEDUCTIBLE_AMOUNT],
                                                            [ORG1_CODE],
                                                            [ORG1_CODE_PRIOR],
                                                            [ORG2_CODE],
                                                            [ORG2_CODE_PRIOR],
                                                            [ORG3_CODE],
                                                            [ORG3_CODE_PRIOR],
                                                            [ORG4_CODE],
                                                            [ORG4_CODE_PRIOR],
                                                            [ORG5_CODE],
                                                            [ORG5_CODE_PRIOR],
                                                            [ORG6_CODE],
                                                            [ORG6_CODE_PRIOR],
                                                            [JURISDICTION_CODE],
                                                            [JURISDICTION_CODE_PRIOR],
                                                            [STATE_CODE],
                                                            [STATE_CODE_PRIOR],
                                                            [ESTIMATED_SUBRO_RECOVERY],
                                                            [ESTIMATED_SUBRO_RECOVERY_PREV],
                                                            [ESTIMATED_EXCESS_RECOVERY],
                                                            [ESTIMATED_EXCESS_RECOVERY_PREV],
                                                            [ESTIMATED_INCIDENT_AMOUNT],
                                                            [ESTIMATED_INCIDENT_AMOUNT_PREV],
                                                            [COVERAGE_CONFIRMATION_CODE],
                                                            [COVERAGE_CONFIRMATION_CODE_PR],
                                                            [CITY],
                                                            [CITY_PRIOR],
                                                            [CATASTROPHE_CODE],
                                                            [CATASTROPHE_CODE_PRIOR],
                                                            [INCIDENT_DESC],
                                                            [INCIDENT_DESC_PRIOR],
                                                            [ZIP_CODE],
                                                            [ZIP_CODE_PRIOR],
                                                            [CLAIM_STATUS_CODE],
                                                            [CLAIM_STATUS_CODE_PRIOR],
                                                            [ORGANIZATION_ID],
                                                            [ORGANIZATION_ID_PRIOR],
                                                            [ORG_GROUP_CODE],
                                                            [ORG_GROUP_CODE_PRIOR],
                                                            [ADD_USER_NAME],
                                                            [EDIT_USER_NAME])
    SELECT [CLAIMNO],
           [CLAIM_ID],
           [LOG_ID],
           [EDIT_DATE],
           [EDIT_USER],
           [ADJUSTING_OFFICE_CODE],
           [ADJUSTING_OFFICE_CODE_PRIOR],
           [EXAMINER_CODE],
           [EXAMINER_CODE_PRIOR],
           [EXAMINER_START_DATE],
           [EXAMINER_START_DATE_PRIOR],
           [INCIDENT_TYPE_CODE],
           [INCIDENT_TYPE_CODE_PRIOR],
           [CLAIM_CAUSE_CODE],
           [CLAIM_CAUSE_CODE_PRIOR],
           [INCIDENT_DATE],
           [INCIDENT_DATE_PRIOR],
           [CLAIMS_MADE_DATE],
           [CLAIMS_MADE_DATE_PRIOR],
           [DEDUCTIBLE_AMOUNT],
           [ORG1_CODE],
           [ORG1_CODE_PRIOR],
           [ORG2_CODE],
           [ORG2_CODE_PRIOR],
           [ORG3_CODE],
           [ORG3_CODE_PRIOR],
           [ORG4_CODE],
           [ORG4_CODE_PRIOR],
           [ORG5_CODE],
           [ORG5_CODE_PRIOR],
           [ORG6_CODE],
           [ORG6_CODE_PRIOR],
           [JURISDICTION_CODE],
           [JURISDICTION_CODE_PRIOR],
           [STATE_CODE],
           [STATE_CODE_PRIOR],
           [ESTIMATED_SUBRO_RECOVERY],
           [ESTIMATED_SUBRO_RECOVERY_PREV],
           [ESTIMATED_EXCESS_RECOVERY],
           [ESTIMATED_EXCESS_RECOVERY_PREV],
           [ESTIMATED_INCIDENT_AMOUNT],
           [ESTIMATED_INCIDENT_AMOUNT_PREV],
           [COVERAGE_CONFIRMATION_CODE],
           [COVERAGE_CONFIRMATION_CODE_PR],
           [CITY],
           [CITY_PRIOR],
           [CATASTROPHE_CODE],
           [CATASTROPHE_CODE_PRIOR],
           [INCIDENT_DESC],
           [INCIDENT_DESC_PRIOR],
           [ZIP_CODE],
           [ZIP_CODE_PRIOR],
           [CLAIM_STATUS_CODE],
           [CLAIM_STATUS_CODE_PRIOR],
           [ORGANIZATION_ID],
           [ORGANIZATION_ID_PRIOR],
           [ORG_GROUP_CODE],
           [ORG_GROUP_CODE_PRIOR],
           [ADD_USER_NAME],
           [EDIT_USER_NAME]
      FROM [AW_SRC].[darwin].[V_EDW_CLAIM_LOG];

    --[dbo].[LOOKUP_EDW_CLAIMANT_LOG]


    INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_EDW_CLAIMANT_LOG] ([CLAIMNO],
                                                               [CLAIMANT_ID],
                                                               [LOG_ID],
                                                               [CLAIMANT_TYPE_CODE],
                                                               [INSURANCE_TYPE],
                                                               [CLIENT_CODE],
                                                               [CLAIMANT_STATUS_CODE],
                                                               [CLAIM_ID],
                                                               [CLAIMANT_LOG],
                                                               [CLAIMANT_NAME],
                                                               [EDIT_DATE],
                                                               [SSN],
                                                               [SSN_PRIOR],
                                                               [CLAIMANT_NAME_PRIOR],
                                                               [CLAIMANT_TYPE_CODE_PRIOR],
                                                               [CLAIMANT_STATUS_CODE_PRIOR],
                                                               [LITIGATED],
                                                               [LITIGATED_PRIOR],
                                                               [BODY_PART_CODE],
                                                               [BODY_PART_CODE_PRIOR],
                                                               [NATURE_OF_INJURY_CODE],
                                                               [NATURE_OF_INJURY_CODE_PRIOR],
                                                               [FUTURE_ISSUE],
                                                               [FUTURE_ISSUE_PRIOR],
                                                               [ADJUSTING_LOC_RECEIVED_DATE],
                                                               [ADJUSTING_LOC_RECEIVED_PRIOR],
                                                               [EXAMINER1_CODE],
                                                               [EXAMINER1_CODE_PRIOR],
                                                               [EXAMINER1_STATUS_CODE],
                                                               [EXAMINER1_STATUS_CODE_PRIOR],
                                                               [EXAMINER2_CODE],
                                                               [EXAMINER2_CODE_PRIOR],
                                                               [EXAMINER2_STATUS_CODE],
                                                               [EXAMINER2_STATUS_CODE_PRIOR],
                                                               [EXAMINER3_CODE],
                                                               [EXAMINER3_CODE_PRIOR],
                                                               [EXAMINER3_STATUS_CODE],
                                                               [EXAMINER3_STATUS_CODE_PRIOR],
                                                               [INITIAL_DEMAND],
                                                               [INITIAL_DEMAND_PRIOR],
                                                               [COVERAGE_ID],
                                                               [EXCESS_REPORTABLE],
                                                               [EXCESS_REPORTABLE_PRIOR],
                                                               [REAPP_STATUS_CODE],
                                                               [REAPP_STATUS_CODE_PRIOR],
                                                               [REAPP_DATE],
                                                               [REAPP_DATE_PRIOR],
                                                               [BIRTH_DATE],
                                                               [BIRTH_DATE_PRIOR],
                                                               [CITY],
                                                               [CITY_PRIOR],
                                                               [MARITAL_STATUS_CODE],
                                                               [MARITAL_STATUS_CODE_PRIOR],
                                                               [SEX_CODE],
                                                               [SEX_CODE_PRIOR],
                                                               [STATE_CODE],
                                                               [STATE_CODE_PRIOR],
                                                               [ZIP_CODE],
                                                               [ZIP_CODE_PRIOR],
                                                               [CLOSE_STATUS_CODE],
                                                               [CLOSE_STATUS_CODE_PRIOR],
                                                               [CLOSE_STATUS_DATE],
                                                               [CLOSE_STATUS_DATE_PRIOR],
                                                               [AUTO_ADJUDICATE],
                                                               [AUTO_ADJUDICATE_PRIOR],
                                                               [ACCEPTED],
                                                               [ACCEPTED_DATE],
                                                               [ACCEPTED_PRIOR],
                                                               [ADDRESS1],
                                                               [ADDRESS1_PRIOR],
                                                               [ADDRESS2],
                                                               [ADDRESS2_PRIOR],
                                                               [CLMNT_ACTION_STATUS_CODE],
                                                               [CLMNT_ACTION_STATUS_CODE_PRIOR],
                                                               [DELAYED],
                                                               [DELAYED_PRIOR],
                                                               [DENIED],
                                                               [DENIED_PRIOR],
                                                               [HOME_PHONE],
                                                               [HOME_PHONE_PRIOR],
                                                               [EDIT_USER],
                                                               [ADD_USER_NAME],
                                                               [EDIT_USER_NAME])
    SELECT [CLAIMNO],
           [CLAIMANT_ID],
           [LOG_ID],
           [CLAIMANT_TYPE_CODE],
           [INSURANCE_TYPE],
           [CLIENT_CODE],
           [CLAIMANT_STATUS_CODE],
           [CLAIM_ID],
           [CLAIMANT_LOG],
           [CLAIMANT_NAME],
           [EDIT_DATE],
           [SSN],
           [SSN_PRIOR],
           [CLAIMANT_NAME_PRIOR],
           [CLAIMANT_TYPE_CODE_PRIOR],
           [CLAIMANT_STATUS_CODE_PRIOR],
           [LITIGATED],
           [LITIGATED_PRIOR],
           [BODY_PART_CODE],
           [BODY_PART_CODE_PRIOR],
           [NATURE_OF_INJURY_CODE],
           [NATURE_OF_INJURY_CODE_PRIOR],
           [FUTURE_ISSUE],
           [FUTURE_ISSUE_PRIOR],
           [ADJUSTING_LOC_RECEIVED_DATE],
           [ADJUSTING_LOC_RECEIVED_PRIOR],
           [EXAMINER1_CODE],
           [EXAMINER1_CODE_PRIOR],
           [EXAMINER1_STATUS_CODE],
           [EXAMINER1_STATUS_CODE_PRIOR],
           [EXAMINER2_CODE],
           [EXAMINER2_CODE_PRIOR],
           [EXAMINER2_STATUS_CODE],
           [EXAMINER2_STATUS_CODE_PRIOR],
           [EXAMINER3_CODE],
           [EXAMINER3_CODE_PRIOR],
           [EXAMINER3_STATUS_CODE],
           [EXAMINER3_STATUS_CODE_PRIOR],
           [INITIAL_DEMAND],
           [INITIAL_DEMAND_PRIOR],
           [COVERAGE_ID],
           [EXCESS_REPORTABLE],
           [EXCESS_REPORTABLE_PRIOR],
           [REAPP_STATUS_CODE],
           [REAPP_STATUS_CODE_PRIOR],
           [REAPP_DATE],
           [REAPP_DATE_PRIOR],
           [BIRTH_DATE],
           [BIRTH_DATE_PRIOR],
           [CITY],
           [CITY_PRIOR],
           [MARITAL_STATUS_CODE],
           [MARITAL_STATUS_CODE_PRIOR],
           [SEX_CODE],
           [SEX_CODE_PRIOR],
           [STATE_CODE],
           [STATE_CODE_PRIOR],
           [ZIP_CODE],
           [ZIP_CODE_PRIOR],
           [CLOSE_STATUS_CODE],
           [CLOSE_STATUS_CODE_PRIOR],
           [CLOSE_STATUS_DATE],
           [CLOSE_STATUS_DATE_PRIOR],
           [AUTO_ADJUDICATE],
           [AUTO_ADJUDICATE_PRIOR],
           [ACCEPTED],
           [ACCEPTED_DATE],
           [ACCEPTED_PRIOR],
           [ADDRESS1],
           [ADDRESS1_PRIOR],
           [ADDRESS2],
           [ADDRESS2_PRIOR],
           [CLMNT_ACTION_STATUS_CODE],
           [CLMNT_ACTION_STATUS_CODE_PRIOR],
           [DELAYED],
           [DELAYED_PRIOR],
           [DENIED],
           [DENIED_PRIOR],
           [HOME_PHONE],
           [HOME_PHONE_PRIOR],
           [EDIT_USER],
           [ADD_USER_NAME],
           [EDIT_USER_NAME]
      FROM [AW_SRC].[darwin].[V_EDW_CLAIMANT_LOG];

    INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_CLAIM_MASTER_SUPPLEMENTAL] ([CLAIM_ID],
                                                                               [CLAIMNO],
                                                                               [POLICY_NUMBER],
                                                                               [PROJECT_SIZE],
                                                                               [PROJECT_TYPE],
                                                                               [PARTY_CAUSING_LOSS],
                                                                               [GOVERN_CLASS],
                                                                               [CAUSE_OF_LOSS],
                                                                               [SECONDARY_CLAIM_TYPE],
                                                                               [PROJECT_TYPE_DESC],
                                                                               [PARTY_CAUSING_LOSS_DESC],
                                                                               [GOVERN_CLASS_DESC],
                                                                               [CAUSE_OF_LOSS_DESC],
                                                                               [SECONDARY_CLAIM_TYPE_DESC],
                                                                               [ADD_DATE],
                                                                               [ADD_USER_ID],
                                                                               [ADD_USER_NAME],
                                                                               CLAIM_TYPE,
                                                                               CLAIM_TYPE_DESC,
                                                                               CONST_ACT_TOL,
                                                                               CONST_ACT_TOL_DESC,
                                                                               ABOVE_6_STORIES,
                                                                               ABOVE_6_STORIES_DESC,
                                                                               RISK_TRANSFER_STATUS,
                                                                               RISK_TRANSFER_STATUS_DESC)
    SELECT DISTINCT [CLAIM_ID],
                    [CLAIMNO],
                    [POLICY_NUMBER],
                    [PROJECT_SIZE],
                    [PROJECT_TYPE],
                    [PARTY_CAUSING_LOSS],
                    [GOVERN_CLASS],
                    [CAUSE_OF_LOSS],
                    [SECONDARY_CLAIM_TYPE],
                    [PROJECT_TYPE_DESC],
                    [PARTY_CAUSING_LOSS_DESC],
                    [GOVERN_CLASS_DESC],
                    [CAUSE_OF_LOSS_DESC],
                    [SECONDARY_CLAIM_TYPE_DESC],
                    [ADD_DATE],
                    [ADDUSERID],
                    [ADDUSERNAME],
                    CLAIM_TYPE,
                    CLAIM_TYPE_DESC,
                    CONST_ACT_TOL,
                    CONST_ACT_TOL_DESC,
                    ABOVE_6_STORIES,
                    ABOVE_6_STORIES_DESC,
                    RISK_TRANSFER_STATUS,
                    RISK_TRANSFER_STATUS_DESC
      FROM SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
     WHERE [PROJECT_SIZE] IS NOT NULL
        OR [PROJECT_TYPE] IS NOT NULL
        OR [PARTY_CAUSING_LOSS] IS NOT NULL
        OR [GOVERN_CLASS] IS NOT NULL
        OR [CAUSE_OF_LOSS] IS NOT NULL
        OR [SECONDARY_CLAIM_TYPE] IS NOT NULL
        OR CLAIM_TYPE IS NOT NULL
        OR CLAIM_TYPE_DESC IS NOT NULL
        OR CONST_ACT_TOL IS NOT NULL
        OR CONST_ACT_TOL_DESC IS NOT NULL
        OR ABOVE_6_STORIES IS NOT NULL
        OR ABOVE_6_STORIES_DESC IS NOT NULL
        OR RISK_TRANSFER_STATUS IS NOT NULL
        OR RISK_TRANSFER_STATUS_DESC IS NOT NULL;

    ----------------------------------------------------------------------------
    -- LOOKUP_DRAGON_CLAIM_VENDOR
    ----------------------------------------------------------------------------
    -- Created for SD-15591 SAS; SD-185297- added more colums MAS
    ----------------------------------------------------------------------------
    INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_CLAIM_VENDOR] (
        ------------------------------------------------------------------------
        PAYEE_CD,
        VENDOR_ID,
        COMMENTS,
        ADD_USER
		,[firm_name1]
		,[firm_name2]
		,[firm_phone]
		,[firm_fax]
		,[address1]
		,[address2]
		,[city]
		,[state_code]
		,[zip_code]
		,[county]
		,[country_code]
		,[contact_last_name]
		,[contact_first_name]
		,[contact_middle_name]
		,[contact_phone]
		,[contact_fax]
		,[contact_pager]
		,[contact_cellular]
		,[contact_email]
		,[medical]
		,[hospital]
		,[claimant_attorney]
		,[defense_attorney]
		,[expert]
		,[appraiser_adjuster]
		,[other]
		,[active_vendor]
		,[no_1099]
		,[made_inactive_date]
		,[approved_payment]
		,[mail_vendor_id]
		,[transfer_vendor_id]
		,[transferred]
		,[vendor_number]
		,[external_vendor_number]
		,[vendor_company_type_code]
		,[tax_id]
		,[ppo_vendor_flag]
		,[allow_system_check]
		,[tax_id_type]
		,[add_date]
		,[edit_date]
		,[edit_user]
		,[vendor_type_code]
		,[vendor_hours]
		,[vendor_credentials]
		,[recommended]
		,[export_bill_review]
		,[original_source_primary_key]
		,[combine_payments]
		,[backup_withholding]
		,[service_zip_code]
		,[medical_license]
		,[medical_license_type]
		,[create_medical_surcharge]
		,[audit_type_code]
		,[contact_position]
		,[license_received]
		,[enforcement_risk]
		,[enforcement_info]
		,[effective_date]
		,[national_provider_id]
		,[approved_date]
		,[svc_agree_date]
		,[website]
		,[service_area]
		,[business_license_received]
		,[business_license_exp]
		,[wc_received_date]
		,[wc_expiration_date]
		,[eo_coverage_limits]
		,[eo_expiration_date]
		,[gl_coverage_limits]
		,[gl_expiration_date]
		,[svc_agree_signed]
		,[svc_agree_expired]
		,[negotiated_rate]
		,[price_list]
		,[statistical_reporting]
		,[qc_comment]
		,[mandatory_credit_received]
		,[curriculum_received]
		,[license1_type_code]
		,[license1]
		,[license1_received]
		,[license2_type_code]
		,[license2]
		,[license2_received]
		,[check_memo]
		,[eo_received_date]
		,[gl_received_date]
		,[ptp]
		,[ucr_alternate]
    ----------------------------------------------------------------------------
    )
    ----------------------------------------------------------------------------
    SELECT DISTINCT
        ------------------------------------------------------------------------
           'DRPY' + CAST(PAYEE_ID AS VARCHAR(10)) AS PAYEE_CD,
           ---------------------------------------------------------------------
           vnd.vendor_id,
           vnd.comments,
           vnd.add_user
		  ,[firm_name1]
		  ,[firm_name2]
		  ,[firm_phone]
		  ,[firm_fax]
		  ,vnd.[address1]
		  ,vnd.[address2]
		  ,vnd.[city]
		  ,vnd.[state_code]
		  ,vnd.[zip_code]
		  ,vnd.[county]
		  ,vnd.[country_code]
		  ,[contact_last_name]
		  ,[contact_first_name]
		  ,[contact_middle_name]
		  ,[contact_phone]
		  ,[contact_fax]
		  ,[contact_pager]
		  ,[contact_cellular]
		  ,[contact_email]
		  ,[medical]
		  ,[hospital]
		  ,[claimant_attorney]
		  ,[defense_attorney]
		  ,[expert]
		  ,[appraiser_adjuster]
		  ,[other]
		  ,[active_vendor]
		  ,[no_1099]
		  ,[made_inactive_date]
		  ,[approved_payment]
		  ,[mail_vendor_id]
		  ,[transfer_vendor_id]
		  ,[transferred]
		  ,[vendor_number]
		  ,[external_vendor_number]
		  ,[vendor_company_type_code]
		  ,vnd.[tax_id]
		  ,[ppo_vendor_flag]
		  ,[allow_system_check]
		  ,[tax_id_type]
		  ,vnd.[add_date]
		  ,vnd.[edit_date]
		  ,[edit_user]
		  ,[vendor_type_code]
		  ,[vendor_hours]
		  ,[vendor_credentials]
		  ,[recommended]
		  ,[export_bill_review]
		  ,[original_source_primary_key]
		  ,[combine_payments]
		  ,[backup_withholding]
		  ,[service_zip_code]
		  ,[medical_license]
		  ,[medical_license_type]
		  ,[create_medical_surcharge]
		  ,[audit_type_code]
		  ,[contact_position]
		  ,[license_received]
		  ,[enforcement_risk]
		  ,[enforcement_info]
		  ,[effective_date]
		  ,[national_provider_id]
		  ,[approved_date]
		  ,[svc_agree_date]
		  ,[website]
		  ,[service_area]
		  ,[business_license_received]
		  ,[business_license_exp]
		  ,[wc_received_date]
		  ,[wc_expiration_date]
		  ,[eo_coverage_limits]
		  ,[eo_expiration_date]
		  ,[gl_coverage_limits]
		  ,[gl_expiration_date]
		  ,[svc_agree_signed]
		  ,[svc_agree_expired]
		  ,[negotiated_rate]
		  ,[price_list]
		  ,[statistical_reporting]
		  ,[qc_comment]
		  ,[mandatory_credit_received]
		  ,[curriculum_received]
		  ,[license1_type_code]
		  ,[license1]
		  ,[license1_received]
		  ,[license2_type_code]
		  ,[license2]
		  ,[license2_received]
		  ,[check_memo]
		  ,[eo_received_date]
		  ,[gl_received_date]
		  ,[ptp]
		  ,[ucr_alternate]
   --------------------------------------------------------------------------
      FROM AW_SRC.darwin.V_EDW_MVI_VENDOR AS vnd
      JOIN AW_SRC.darwin.EDW_CLAIM_PAYEE AS pay
        ON pay.VENDOR_ID = vnd.vendor_id;
    ----------------------------------------------------------------------------

INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_WIRE_TRANSFER_BANK]
           ([WT_BANK_ID]
           ,[WT_BANK_INTERMEDIARY_FLAG]
           ,[WT_BANK_IDENTIFIER]
           ,[WT_BANK_ACCOUNT_NUMBER]
           ,[WT_BANK_ADDRESS1]
           ,[WT_BANK_ADDRESS2]
           ,[WT_BANK_ADDRESS3]
           ,[WT_BANK_COUNTRY_CODE]
           ,[WT_PARTY_ID]
           ,[WT_BANK_RELATED_NAME]
           ,[WT_BANK_RELATED_ID]
           ,[ADD_USER]
           ,[EDIT_USER]
           ,[ADD_DATE]
           ,[EDIT_DATE]
           ,[INACTIVE])
SELECT	  [WT_BANK_ID]
           ,[WT_BANK_INTERMEDIARY_FLAG]
           ,[WT_BANK_IDENTIFIER]
           ,[WT_BANK_ACCOUNT_NUMBER]
           ,[WT_BANK_ADDRESS1]
           ,[WT_BANK_ADDRESS2]
           ,[WT_BANK_ADDRESS3]
           ,[WT_BANK_COUNTRY_CODE]
           ,[WT_PARTY_ID]
           ,[WT_BANK_RELATED_NAME]
           ,[WT_BANK_RELATED_ID]
           ,[ADD_USER]
           ,[EDIT_USER]
           ,[ADD_DATE]
           ,[EDIT_DATE]
           ,[INACTIVE]
FROM AW_SRC.darwin.MVI_WIRE_TRANSFER_BANK;


INSERT INTO EDW_PREPROD.[dbo].[LOOKUP_DRAGON_CHEQUE_PAYMENTS]
           ([PAYMENT_ID]
		   ,[CLAIMNO]
           ,[CLAIMID]
		   ,[CLAIMANT_ID]
           ,[CLAIMANT_NAME]
           ,[POLICY_NUMBER]
           ,[INSURED]
           ,[INSURER]
           ,[PROCESSED_DATE]
           ,[AMOUNT]
           ,[PAYMENTMETHOD]
           ,[TRANSACTIONTYPE]
           ,[RESERVECATEGORY]
           ,[PAYEE]
           ,[DRAGON_PRODUCT]
           ,[COVERAGE]
           ,[IVOS_PRODUCT]
           ,[FINPRODGRP]
           ,[BRANCH]
           ,[SUBID]
           ,[TREATYALLOCATION]
           ,[DEFENSEINOUT]
           ,[TREATYNAME]
           ,[NUMBEROFLAWYERS]
           ,[POLICY_EFFECTIVE_DATE]
           ,[INSURED_STATE]
           ,[DATE_REPORTED_TO_DARWIN]
           ,[CLOSED_DATE]
           ,[INCIDENT_DATE]
           ,[DUE_DATE]
           ,[ACCIDENTYEAR]
           ,[GENERALLEDGERAMOUNT]
           ,[ORIGINALCURRENCY]
           ,[EXCHANGERATE]
           ,[CURRENCY_CODE]
           ,[CONVERSIONDATE]
           ,[PMT_CONTACT_COMPANY]
           ,[PMT_CONTACT_NAME]
           ,[PMT_CONTACT_PHONE]
           ,[PMT_CONTACT_ADD1]
           ,[PMT_CONTACT_ADD2]
           ,[PMT_CONTACT_CITY]
           ,[PMT_CONTACT_STATE]
           ,[PMT_CONTACT_ZIP]
           ,[PMT_CONTACT_COUNTRY]
           ,[PMT_SPEC_DELIVERY]
		   ,[PMT_SPEC_DELIVERY_CODE])
SELECT		[PAYMENT_ID]
		   ,[CLAIMNO]
           ,[CLAIMID]
		   ,[CLAIMANT_ID]
           ,[CLAIMANT_NAME]
           ,[POLICY_NUMBER]
           ,[INSURED]
           ,[INSURER]
           ,[PROCESSED_DATE]
           ,[AMOUNT]
           ,[PAYMENTMETHOD]
           ,[TRANSACTIONTYPE]
           ,[RESERVECATEGORY]
           ,[PAYEE]
           ,[DRAGON_PRODUCT]
           ,[COVERAGE]
           ,[IVOS_PRODUCT]
           ,[FINPRODGRP]
           ,[BRANCH]
           ,[SUBID]
           ,[TREATYALLOCATION]
           ,[DEFENSEINOUT]
           ,[TREATYNAME]
           ,[NUMBEROFLAWYERS]
           ,[POLICY_EFFECTIVE_DATE]
           ,[INSURED_STATE]
           ,[DATE_REPORTED_TO_DARWIN]
           ,[CLOSED_DATE]
           ,[INCIDENT_DATE]
           ,[DUE_DATE]
           ,[ACCIDENTYEAR]
           ,[GENERALLEDGERAMOUNT]
           ,[ORIGINALCURRENCY]
           ,[EXCHANGERATE]
           ,[CURRENCY_CODE]
           ,[CONVERSIONDATE]
           ,[PMT_CONTACT_COMPANY]
           ,[PMT_CONTACT_NAME]
           ,[PMT_CONTACT_PHONE]
           ,[PMT_CONTACT_ADD1]
           ,[PMT_CONTACT_ADD2]
           ,[PMT_CONTACT_CITY]
           ,[PMT_CONTACT_STATE]
           ,[PMT_CONTACT_ZIP]
           ,[PMT_CONTACT_COUNTRY]
           ,[PMT_SPEC_DELIVERY]
		   ,[PMT_SPEC_DELIVERY_CODE]
FROM AW_SRC.darwin.MVI_V_CHEQUE_PAYMENTS;

    /*Gather info for etl_controller*/

    SET @vn_rows_processed = ROWCOUNT_BIG()
    SET @vn_last_processed_event_id = SCOPE_IDENTITY()
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)

    SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

    /*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id

    COMMIT TRANSACTION

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

    SET @vs_user_message
        = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.'

    /*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id

    /*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team'

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state)

END CATCH

