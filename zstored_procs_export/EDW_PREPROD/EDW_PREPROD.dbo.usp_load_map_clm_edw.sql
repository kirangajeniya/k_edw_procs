-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_clm_edw



CREATE PROCEDURE [dbo].[usp_load_map_clm_edw] (@source_key AS INT) 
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

		DECLARE	@CLAIM_SOURCE AS VARCHAR(50)
		SET @CLAIM_SOURCE =	CASE
							WHEN @source_key IN ( 5, 6, 7 ) THEN
								'PREMIUM'
							WHEN @source_key IN ( 2 ) THEN
								'GENIUS'
							WHEN @source_key IN ( 3 ) THEN
								'iVOS'
							WHEN @source_key IN ( 1 ) THEN
								'OPENBOX'
							WHEN @source_key IN ( 8 ) THEN
								'ASSIGNRISK'
							WHEN @source_key IN ( 9,10 ) THEN
								'FIRSTGEN'
							WHEN @source_key IN ( 11 ) THEN
								'WEBSURE'
							WHEN @source_key IN (13) THEN 
								'STEADFAST'
							WHEN @source_key IN (17) THEN 
								'EBAO'
								WHEN @source_key IN (19) THEN 
								'EBAO NA'
							END

		--Delete already existing claim rows
		DELETE FROM EDW_PREPROD.dbo.MAP_CLM_EDW WHERE CLAIM_SOURCE = @CLAIM_SOURCE
    

--Insert new claim rows that have changed
INSERT INTO EDW_PREPROD..MAP_CLM_EDW
(
    BE_ID,
    CLM,
    CLM_SECT,
    START_DATE,
    END_DATE,
    CLM_TYP,
    CLM_STAT,
    DT_LOSS_QUAL,
    LVL1_CAT,
    LVL2_CAT,
    LVL3_CAT,
    HNDL_BRNCH,
    ORIGIN_BRCH,
    SBRGTN,
    DNL_RSN,
    ACTN,
    INTGRTD_OCC,
    LOSS_AREA,
    NRTV_GRP,
    LOSS_ANAL2,
    LOSS_ANAL3,
    LOSS_ANAL4,
    CLM_HNDLR,
    CLAIMANT,
    LOSS_CAUSE,
    CLM_TYP_NAME,
    CLM_TYPE_CD,
    CLM_STAT_NAME,
    CLM_STATUS_CD,
    DT_LOSS_QUAL_NAME,
    DT_LOSS_QUAL_CD,
    LOSS_CAUSE_NAME,
    LOSS_CAUSE_CD,
    ORIGIN_BRCH_NAME,
    ORIGIN_BRCH_CD,
    SBRGTN_NAME,
    SBRGTN_CD,
    DNL_RSN_NAME,
    DNL_RSN_CD,
    ACTN_NAME,
    ACTN_CD,
    INTGRTD_OCC_NAME,
    INTGRTD_OCC_CD,
    LOSS_AREA_NAME,
    LOSS_AREA_CD,
    NRTV_GRP_NAME,
    NRTV_GRP_CD,
    LOSS_ANAL2_NAME,
    LOSS_ANAL2_CD,
    LOSS_ANAL3_NAME,
    LOSS_ANAL3_CD,
    LOSS_ANAL4_NAME,
    LOSS_ANAL4_CD,
    LVL1_CAT_NAME,
    LVL1_CAT_CD,
    LVL1_CAT_QUAL,
    LVL2_CAT_NAME,
    LVL2_CAT_CD,
    LVL2_CAT_QUAL,
    LVL3_CAT_NAME,
    LVL3_CAT_CD,
    LVL3_CAT_QUAL,
    CLM_HNDLR_NAME,
    CLM_HNDLR_CD,
    CLAIMANT_NAME,
    CLMT_CODE,
    CLMT_LGL_NAME,
    CLMT_ADDR,
    CLMT_ADDR_LINE1,
    CLMT_ADDR_LINE2,
    CLMT_ADDR_LINE3,
    CLMT_ADDR_LINE4,
    CLMT_ADDR_LINE5,
    CLMT_D_AND_B,
    CLMT_DOM_RGN_CD,
    CLMT_DOM_REG_NM,
    CLMT_MKT_CAP,
    CLMT_DOM_CTRY_CD,
    CLMT_DOM_CTRY_NM,
    CLMT_DOM_ST_CD,
    CLMT_DOM_ST_NM,
    CLMT_PHONE_NBR,
    CLMT_ANN_REV,
    CLMT_FORTUNE_500,
    CLMT_ADDR_NM,
    CLMT_POST_CD,
    CLMT_NAIC,
    CLMT_FAX_NBR,
    HNDL_BRNCH_NAME,
    HNDL_BRNCH_CD,
    CLM_NAME,
    CLM_CD,
    DT_LAST_UPDT,
    NEXT_RVW_DT,
    ADVSD_DT,
    LOSS_BRKR_REF1,
    LOSS_BRKR_REF2,
    DT_LAST_MVMT,
    CLAIM_CLOSED_DATE,
    EVNT_DT,
    ATTCH_DT,
    CLM_MSTR_REF,
    DT_LOSS_FROM,
    DT_LOSS_TO,
    DT_LAST_SEEN,
    ADVISE_TYPE_QUALIFIER,
    MSTR_PLCY_PARENT,
    AUTH_BY,
    FRST_MVMT_LST_MVD,
    SCND_MVMT_LST_MVD,
    THRD_MVMT_LST_MVD,
    AUTH_BY_NAME,
    AUTHORIZED_BY_CODE,
    CLM_SECT_NAME,
    CLM_SECT_CD,
    MJR_PART_TYPE_CD,
    UA_LN_TYPE,
    PART_GRP_NBR,
    MJR_PART_TYPE,
    FRST_MVMT_LST_MVD_NAME,
    FRST_MVMT_LST_MVD_CD,
    SCND_MVMT_LST_MVD_NAME,
    SCND_MVMT_LST_MVD_CD,
    THRD_MVMT_LST_MVD_NAME,
    THRD_MVMT_LST_MVD_CD,
    CLAIM_SOURCE,
    ACCIDENT_DATE,
	--claim assured fields
	CA,
	CA_NAME,
	CA_CD,
	CA_ADDR_LINE5,
	CA_POSTAL_CD,
	CA_ADDR_LINE3,
	CA_ADDR_LINE1,
	CA_ADDR_NM,
	CA_ADDR_LINE4,
	CA_DOM_CTRY_NM,
	CA_D_AND_B,
	CA_SIC_CD,
	CA_FAX_NBR,
	CA_PHONE_NBR,
	CA_ANN_REV,
	CA_MKT_CAP,
	CA_NAIC,
	CA_FORTUNE_500,
	CA_ADDR,
	CA_ADDR_LINE2,
	CA_DOM_ST_NM,
	CA_DOM_RGN_CD,
	CA_LGL_NM,
	CA_DOM_CTRY_CD,
	CA_DOM_ST_CD,
	CA_DOM_RGN_NM,
	--- New Dragon Fields --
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
	--- Added on 10/29/2019

	ADDTL_CLAIMANT_STATUS_CODE,
	ADDTL_CLAIMANT_STATUS_DESC,
	ADDUSERID,
	ADDUSERNAME,
	AFFILIATE_CLAIM_NUMBER,
	CLAIM_ALT_CAUSE_GROUP_CODE,
	CLAIM_ALT_CAUSE_GROUP_DESC,
	CLAIM_ALTERNATE_CAUSE_CODE,
	CLAIM_ALTERNATE_CAUSE_DESC,
	CLAIM_CAUSE_GROUP_CODE,
	CLAIM_CAUSE_GROUP_DESC,
	CLAIM_MADE_DATE,
	CLAIMANT_AFFILIATE_NUMBER,
	CLAIMANT_CLASSIFICATION,
	CLAIMANT_MINOR_COVERAGE,
	CLAIMANTLOSSDESCRIPTION,
	CLAIMSTPADESC,
	CLAIMSTPAID,
	DATE_REPORTED_TO_DARWIN,
	EXAMINER1,
	FILE_TYPE,
	FINPRODGRP,
	INCIDENT_DESC,
	INCIDENT_LOCATION_DESC,
	INSURANCE_TYPE_CODE,
	INSURANCE_TYPE_DESC,
	INSURED_STATE,
	IVOS_PRODUCT,
	LITIGATED,
	LITIGATION_TYPE_DESC,
	MASTER_CLAIM_NUMBER,
	MASTERCLAIM,
	NATURE_OF_ALLEGATION,
	NATURE_OF_ALLEGATION_GROU,
	NATURE_OF_INJURY_DESC,
	NATURE_OF_INJURY_GROUP,
	PER_CLAIM_DEDUCTIBLE,
	PER_CLAIM_LIMIT,
	REPRESENTED,
	SEVERE_REPORTABLE,
	SEVERITY_CODE,
	WAR_HAZARD_DATE_APPROVED,
	WAR_HAZARD_DATE_SUBMITTED,
	WAR_HAZARD_STATUS_CODE,
	WAR_HAZARD_STATUS_DESC,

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
	doc_path,
	CLMT_SIC_CD,
	BE_START_DATE,
	BE_END_DATE

)
SELECT 
		BE_ID,
		CLM,
		CLM_SECT,
		START_DATE,
		END_DATE,
		CLM_TYP,
		CLM_STAT,
		DT_LOSS_QUAL,
		LVL1_CAT,
		LVL2_CAT,
		LVL3_CAT,
		HNDL_BRNCH,
		ORIGIN_BRCH,
		SBRGTN,
		DNL_RSN,
		ACTN,
		INTGRTD_OCC,
		LOSS_AREA,
		NRTV_GRP,
		LOSS_ANAL2,
		LOSS_ANAL3,
		LOSS_ANAL4,
		CLM_HNDLR,
		CLAIMANT,
		LOSS_CAUSE,
		CLM_TYP_NAME,
		CLM_TYPE_CD,
		CLM_STAT_NAME,
		CLM_STATUS_CD,
		DT_LOSS_QUAL_NAME,
		DT_LOSS_QUAL_CD,
		LOSS_CAUSE_NAME,
		LOSS_CAUSE_CD,
		ORIGIN_BRCH_NAME,
		ORIGIN_BRCH_CD,
		SBRGTN_NAME,
		SBRGTN_CD,
		DNL_RSN_NAME,
		DNL_RSN_CD,
		ACTN_NAME,
		ACTN_CD,
		INTGRTD_OCC_NAME,
		INTGRTD_OCC_CD,
		LOSS_AREA_NAME,
		LOSS_AREA_CD,
		NRTV_GRP_NAME,
		NRTV_GRP_CD,
		LOSS_ANAL2_NAME,
		LOSS_ANAL2_CD,
		LOSS_ANAL3_NAME,
		LOSS_ANAL3_CD,
		LOSS_ANAL4_NAME,
		LOSS_ANAL4_CD,
		LVL1_CAT_NAME,
		LVL1_CAT_CD,
		LVL1_CAT_QUAL,
		LVL2_CAT_NAME,
		LVL2_CAT_CD,
		LVL2_CAT_QUAL,
		LVL3_CAT_NAME,
		LVL3_CAT_CD,
		LVL3_CAT_QUAL,
		CLM_HNDLR_NAME,
		CLM_HNDLR_CD,
		CLAIMANT_NAME,
		CLMT_CODE,
		CLMT_LGL_NAME,
		CLMT_ADDR,
		CLMT_ADDR_LINE1,
		CLMT_ADDR_LINE2,
		CLMT_ADDR_LINE3,
		CLMT_ADDR_LINE4,
		CLMT_ADDR_LINE5,
		CLMT_D_AND_B,
		CLMT_DOM_RGN_CD,
		CLMT_DOM_REG_NM,
		CLMT_MKT_CAP,
		CLMT_DOM_CTRY_CD,
		CLMT_DOM_CTRY_NM,
		CLMT_DOM_ST_CD,
		CLMT_DOM_ST_NM,
		CLMT_PHONE_NBR,
		CLMT_ANN_REV,
		CLMT_FORTUNE_500,
		CLMT_ADDR_NM,
		CLMT_POST_CD,
		CLMT_NAIC,
		CLMT_FAX_NBR,
		HNDL_BRNCH_NAME,
		HNDL_BRNCH_CD,
		CLM_NAME,
		CLM_CD,
		DT_LAST_UPDT,
		NEXT_RVW_DT,
		ADVSD_DT,
		LOSS_BRKR_REF1,
		LOSS_BRKR_REF2,
		DT_LAST_MVMT,
		CLAIM_CLOSED_DATE,
		EVNT_DT,
		ATTCH_DT,
		CLM_MSTR_REF,
		DT_LOSS_FROM,
		DT_LOSS_TO,
		DT_LAST_SEEN,
		ADVISE_TYPE_QUALIFIER,
		MSTR_PLCY_PARENT,
		AUTH_BY,
		FRST_MVMT_LST_MVD,
		SCND_MVMT_LST_MVD,
		THRD_MVMT_LST_MVD,
		AUTH_BY_NAME,
		AUTHORIZED_BY_CODE,
		CLM_SECT_NAME,
		CLM_SECT_CD,
		MJR_PART_TYPE_CD,
		UA_LN_TYPE,
		PART_GRP_NBR,
		MJR_PART_TYPE,
		FRST_MVMT_LST_MVD_NAME,
		FRST_MVMT_LST_MVD_CD,
		SCND_MVMT_LST_MVD_NAME,
		SCND_MVMT_LST_MVD_CD,
		THRD_MVMT_LST_MVD_NAME,
		THRD_MVMT_LST_MVD_CD,
		CLAIM_SOURCE,
		ACCIDENT_DATE,
		--claim assured fields
		CA,
		CA_NAME,
		CA_CD,
		CA_ADDR_LINE5,
		CA_POSTAL_CD,
		CA_ADDR_LINE3,
		CA_ADDR_LINE1,
		CA_ADDR_NM,
		CA_ADDR_LINE4,
		CA_DOM_CTRY_NM,
		CA_D_AND_B,
		CA_SIC_CD,
		CA_FAX_NBR,
		CA_PHONE_NBR,
		CA_ANN_REV,
		CA_MKT_CAP,
		CA_NAIC,
		CA_FORTUNE_500,
		CA_ADDR,
		CA_ADDR_LINE2,
		CA_DOM_ST_NM,
		CA_DOM_RGN_CD,
		CA_LGL_NM,
		CA_DOM_CTRY_CD,
		CA_DOM_ST_CD,
		CA_DOM_RGN_NM,
		-- New Dragon Claim Fields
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
		ADDTL_CLAIMANT_STATUS_CODE,
		ADDTL_CLAIMANT_STATUS_DESC,
		ADDUSERID,
		ADDUSERNAME,
		AFFILIATE_CLAIM_NUMBER,
		CLAIM_ALT_CAUSE_GROUP_CODE,
		CLAIM_ALT_CAUSE_GROUP_DESC,
		CLAIM_ALTERNATE_CAUSE_CODE,
		CLAIM_ALTERNATE_CAUSE_DESC,
		CLAIM_CAUSE_GROUP_CODE,
		CLAIM_CAUSE_GROUP_DESC,
		CLAIM_MADE_DATE,
		CLAIMANT_AFFILIATE_NUMBER,
		CLAIMANT_CLASSIFICATION,
		CLAIMANT_MINOR_COVERAGE,
		CLAIMANTLOSSDESCRIPTION,
		CLAIMSTPADESC,
		CLAIMSTPAID,
		DATE_REPORTED_TO_DARWIN,
		EXAMINER1,
		FILE_TYPE,
		FINPRODGRP,
		INCIDENT_DESC,
		INCIDENT_LOCATION_DESC,
		INSURANCE_TYPE_CODE,
		INSURANCE_TYPE_DESC,
		INSURED_STATE,
		IVOS_PRODUCT,
		LITIGATED,
		LITIGATION_TYPE_DESC,
		MASTER_CLAIM_NUMBER,
		MASTERCLAIM,
		NATURE_OF_ALLEGATION,
		NATURE_OF_ALLEGATION_GROU,
		NATURE_OF_INJURY_DESC,
		NATURE_OF_INJURY_GROUP,
		PER_CLAIM_DEDUCTIBLE,
		PER_CLAIM_LIMIT,
		REPRESENTED,
		SEVERE_REPORTABLE,
		SEVERITY_CODE,
		WAR_HAZARD_DATE_APPROVED,
		WAR_HAZARD_DATE_SUBMITTED,
		WAR_HAZARD_STATUS_CODE,
		WAR_HAZARD_STATUS_DESC,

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
		doc_path,
		CLMT_SIC_CD,
		BE_START_DATE,
		BE_END_DATE

FROM	EDW_PREPROD..map_claim_edw
WHERE	CLAIM_SOURCE = @CLAIM_SOURCE;

IF @source_key IN (1)
BEGIN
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
	FROM EDW_PREPROD.dbo.map_clm_edw_deleted
        WHERE BE_ID LIKE 'LCLS%';
END

--Commenting out this mysterious bit of code.
--RMG 08/01/2024
-- Source_key should be executed for iVOS/DRAGON
IF @source_key IN (3)
BEGIN
	Update EDW_preprod.dbo.map_clm_edw
	Set CLM_CD = STUFF(CLM_CD, 1, PATINDEX('%[A-Za-z]%', CLM_CD)-0, '') from edw_preprod..map_clm_edw
	WHERE CLAIM_SOURCE = 'iVOS'
END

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

