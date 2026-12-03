-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_claim_edw


CREATE PROCEDURE [dbo].[usp_load_map_claim_edw]
As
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
	
		MERGE dbo.map_claim_edw mce
		USING (	 
	 SELECT be_id,
            clm,
            clm_sect,
            start_date,
            end_date,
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
			DT_LOSS_FROM AS ACCIDENT_DATE,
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
			CASE
                WHEN source_key IN ( 5, 6, 7 ) THEN
                    'PREMIUM'
                WHEN source_key IN ( 2 ) THEN
                    'GENIUS'
                WHEN source_key IN ( 3 ) THEN
                    'iVOS'
                WHEN source_key IN ( 1 ) THEN
                    'OPENBOX'
                WHEN source_key IN ( 8 ) THEN
                     'ASSIGNRISK'
                WHEN source_key IN ( 9,10 ) THEN
                    'FIRSTGEN'
                WHEN source_key IN ( 11 ) THEN
                    'WEBSURE'
                WHEN source_key IN (13) THEN
                    'STEADFAST'
                WHEN source_key IN (17) THEN
                    'EBAO'
					WHEN source_key IN (19) THEN
                    'EBAO NA'
            END AS CLAIM_SOURCE,
			--- New Dragon Claim cols 10/19/2019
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
			SEVERITY,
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


			 
        FROM AW_STG.dbo.map_clm 
		WHERE source_key IS NOT NULL
		) aw 
		ON (aw.CLM_CD = mce.CLM_CD COLLATE DATABASE_DEFAULT AND aw.CLM_SECT_CD = mce.CLM_SECT_CD COLLATE DATABASE_DEFAULT AND aw.CLAIM_SOURCE = mce.CLAIM_SOURCE COLLATE DATABASE_DEFAULT) 

		WHEN NOT MATCHED THEN
		INSERT (be_id,
				clm,
				clm_sect,
				start_date,
				end_date,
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
				ACCIDENT_DATE,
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
				--claim assured mappings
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
				CLAIM_SOURCE,
				--New Dragon Claim Columns added on 10/18/2019---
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

)
		VALUES (aw.be_id,
				aw.clm,
				aw.clm_sect,
				aw.start_date,
				aw.end_date,
				aw.CLM_TYP,
				aw.CLM_STAT,
				aw.DT_LOSS_QUAL,
				aw.LVL1_CAT,
				aw.LVL2_CAT,
				aw.LVL3_CAT,
				aw.HNDL_BRNCH,
				aw.ORIGIN_BRCH,
				aw.SBRGTN,
				aw.DNL_RSN,
				aw.ACTN,
				aw.INTGRTD_OCC,
				aw.LOSS_AREA,
				aw.NRTV_GRP,
				aw.LOSS_ANAL2,
				aw.LOSS_ANAL3,
				aw.LOSS_ANAL4,
				aw.CLM_HNDLR,
				aw.CLAIMANT,
				aw.LOSS_CAUSE,
				aw.CLM_TYP_NAME,
				aw.CLM_TYPE_CD,
				aw.CLM_STAT_NAME,
				aw.CLM_STATUS_CD,
				aw.DT_LOSS_QUAL_NAME,
				aw.DT_LOSS_QUAL_CD,
				aw.LOSS_CAUSE_NAME,
				aw.LOSS_CAUSE_CD,
				aw.ORIGIN_BRCH_NAME,
				aw.ORIGIN_BRCH_CD,
				aw.SBRGTN_NAME,
				aw.SBRGTN_CD,
				aw.DNL_RSN_NAME,
				aw.DNL_RSN_CD,
				aw.ACTN_NAME,
				aw.ACTN_CD,
				aw.INTGRTD_OCC_NAME,
				aw.INTGRTD_OCC_CD,
				aw.LOSS_AREA_NAME,
				aw.LOSS_AREA_CD,
				aw.NRTV_GRP_NAME,
				aw.NRTV_GRP_CD,
				aw.LOSS_ANAL2_NAME,
				aw.LOSS_ANAL2_CD,
				aw.LOSS_ANAL3_NAME,
				aw.LOSS_ANAL3_CD,
				aw.LOSS_ANAL4_NAME,
				aw.LOSS_ANAL4_CD,
				aw.LVL1_CAT_NAME,
				aw.LVL1_CAT_CD,
				aw.LVL1_CAT_QUAL,
				aw.LVL2_CAT_NAME,
				aw.LVL2_CAT_CD,
				aw.LVL2_CAT_QUAL,
				aw.LVL3_CAT_NAME,
				aw.LVL3_CAT_CD,
				aw.LVL3_CAT_QUAL,
				aw.CLM_HNDLR_NAME,
				aw.CLM_HNDLR_CD,
				aw.CLAIMANT_NAME,
				aw.CLMT_CODE,
				aw.CLMT_LGL_NAME,
				aw.CLMT_ADDR,
				aw.CLMT_ADDR_LINE1,
				aw.CLMT_ADDR_LINE2,
				aw.CLMT_ADDR_LINE3,
				aw.CLMT_ADDR_LINE4,
				aw.CLMT_ADDR_LINE5,
				aw.CLMT_D_AND_B,
				aw.CLMT_DOM_RGN_CD,
				aw.CLMT_DOM_REG_NM,
				aw.CLMT_MKT_CAP,
				aw.CLMT_DOM_CTRY_CD,
				aw.CLMT_DOM_CTRY_NM,
				aw.CLMT_DOM_ST_CD,
				aw.CLMT_DOM_ST_NM,
				aw.CLMT_PHONE_NBR,
				aw.CLMT_ANN_REV,
				aw.CLMT_FORTUNE_500,
				aw.CLMT_ADDR_NM,
				aw.CLMT_POST_CD,
				aw.CLMT_NAIC,
				aw.CLMT_FAX_NBR,
				aw.HNDL_BRNCH_NAME,
				aw.HNDL_BRNCH_CD,
				aw.CLM_NAME,
				aw.CLM_CD,
				aw.DT_LAST_UPDT,
				aw.NEXT_RVW_DT,
				aw.ADVSD_DT,
				aw.LOSS_BRKR_REF1,
				aw.LOSS_BRKR_REF2,
				aw.DT_LAST_MVMT,
				aw.CLAIM_CLOSED_DATE,
				aw.EVNT_DT,
				aw.ATTCH_DT,
				aw.CLM_MSTR_REF,
				aw.DT_LOSS_FROM,
				aw.DT_LOSS_TO,
				aw.ACCIDENT_DATE,
				aw.DT_LAST_SEEN,
				aw.ADVISE_TYPE_QUALIFIER,
				aw.MSTR_PLCY_PARENT,
				aw.AUTH_BY,
				aw.FRST_MVMT_LST_MVD,
				aw.SCND_MVMT_LST_MVD,
				aw.THRD_MVMT_LST_MVD,
				aw.AUTH_BY_NAME,
				aw.AUTHORIZED_BY_CODE,
				aw.CLM_SECT_NAME,
				aw.CLM_SECT_CD,
				aw.MJR_PART_TYPE_CD,
				aw.UA_LN_TYPE,
				aw.PART_GRP_NBR,
				aw.MJR_PART_TYPE,
				aw.FRST_MVMT_LST_MVD_NAME,
				aw.FRST_MVMT_LST_MVD_CD,
				aw.SCND_MVMT_LST_MVD_NAME,
				aw.SCND_MVMT_LST_MVD_CD,
				aw.THRD_MVMT_LST_MVD_NAME,
				aw.THRD_MVMT_LST_MVD_CD,
				--claim assured mappings
				aw.CA,
				aw.CA_NAME,
				aw.CA_CD,
				aw.CA_ADDR_LINE5,
				aw.CA_POSTAL_CD,
				aw.CA_ADDR_LINE3,
				aw.CA_ADDR_LINE1,
				aw.CA_ADDR_NM,
				aw.CA_ADDR_LINE4,
				aw.CA_DOM_CTRY_NM,
				aw.CA_D_AND_B,
				aw.CA_SIC_CD,
				aw.CA_FAX_NBR,
				aw.CA_PHONE_NBR,
				aw.CA_ANN_REV,
				aw.CA_MKT_CAP,
				aw.CA_NAIC,
				aw.CA_FORTUNE_500,
				aw.CA_ADDR,
				aw.CA_ADDR_LINE2,
				aw.CA_DOM_ST_NM,
				aw.CA_DOM_RGN_CD,
				aw.CA_LGL_NM,
				aw.CA_DOM_CTRY_CD,
				aw.CA_DOM_ST_CD,
				aw.CA_DOM_RGN_NM,
				aw.CLAIM_SOURCE,
				---New Dragon Claim Columns 10/18/2019----
				aw.PROCEDE_CLAIM_GROUP_NAME,
				aw.AOP_DESC,
				aw.DATE_IN_INBOX,
				aw.COVERAGE_CONFIRMATION_DESC,
				aw.CONTRACT_AGENCY,
				aw.CONTRACT_NUMBER,
				aw.DUTY_TO_DEFEND_DESC,
				aw.PTSD_FLAG,
				aw.CLAIMSMADE_OCCURRENCE,
				aw.MEDICAL_CLASHES_FLAG_DESC,
				aw.MEDICAL_CLASHES_DESC,
				aw.LOCATION_UNIT,
				aw.SPECIALTY,
				aw.INITIAL_DEMAND,
				aw.CLAIMANT_REOPENED_DATE,
				aw.DRG_COVERAGE,
				aw.EXAMINER2,
				aw.EXAMINER3,
				aw.DATE_CLAIM_ASSERTED,
				aw.INCIDENT_ADDRESS1,
				aw.INCIDENT_ADDRESS2,
				aw.INCIDENT_CITY,
				aw.INCIDENT_STATE,
				aw.INCIDENT_ZIP_CODE,
				aw.INCIDENT_COUNTY,
				aw.ACCIDENT_LOSS_TYPE,
				aw.RPGCERTIFICATEMEMBER,
				aw.RPGCERTIFICATENUMBER,
				aw.ACCIDENT_ZIP,
				aw.LOSS_INDICATOR,
				aw.ACCIDENT_LOSS_TYPE_CODE,
				aw.CLAIMANT_FIRST_NAME,
				aw.CLAIMANT_MIDDLE_NAME,
				aw.CLAIMANT_LAST_NAME,
				aw.ACCIDENT_LOSS_TYPE_GROUP_CODE,
				aw.ACCIDENT_LOSS_TYPE_GROUP_DESC,
				aw.NSMEXAMINERPHONENUMBER,
				aw.NSMEXAMINEREMAILADDRESS,
				aw.SSN,
				aw.BIRTH_DATE,
				aw.CLAIMANT_GENDER,
				
				aw.ADDTL_CLAIMANT_STATUS_CODE,
				aw.ADDTL_CLAIMANT_STATUS_DESC,
				aw.ADDUSERID,
				aw.ADDUSERNAME,
				aw.AFFILIATE_CLAIM_NUMBER,
				aw.CLAIM_ALT_CAUSE_GROUP_CODE,
				aw.CLAIM_ALT_CAUSE_GROUP_DESC,
				aw.CLAIM_ALTERNATE_CAUSE_CODE,
				aw.CLAIM_ALTERNATE_CAUSE_DESC,
				aw.CLAIM_CAUSE_GROUP_CODE,
				aw.CLAIM_CAUSE_GROUP_DESC,
				aw.CLAIM_MADE_DATE,
				aw.CLAIMANT_AFFILIATE_NUMBER,
				aw.CLAIMANT_CLASSIFICATION,
				aw.CLAIMANT_MINOR_COVERAGE,
				aw.CLAIMANTLOSSDESCRIPTION,
				aw.CLAIMSTPADESC,
				aw.CLAIMSTPAID,
				aw.DATE_REPORTED_TO_DARWIN,
				aw.EXAMINER1,
				aw.FILE_TYPE,
				aw.FINPRODGRP,
				aw.INCIDENT_DESC,
				aw.INCIDENT_LOCATION_DESC,
				aw.INSURANCE_TYPE_CODE,
				aw.INSURANCE_TYPE_DESC,
				aw.INSURED_STATE,
				aw.IVOS_PRODUCT,
				aw.LITIGATED,
				aw.LITIGATION_TYPE_DESC,
				aw.MASTER_CLAIM_NUMBER,
				aw.MASTERCLAIM,
				aw.NATURE_OF_ALLEGATION,
				aw.NATURE_OF_ALLEGATION_GROU,
				aw.NATURE_OF_INJURY_DESC,
				aw.NATURE_OF_INJURY_GROUP,
				aw.PER_CLAIM_DEDUCTIBLE,
				aw.PER_CLAIM_LIMIT,
				aw.REPRESENTED,
				aw.SEVERE_REPORTABLE,
				aw.SEVERITY,
				aw.WAR_HAZARD_DATE_APPROVED,
				aw.WAR_HAZARD_DATE_SUBMITTED,
				aw.WAR_HAZARD_STATUS_CODE,
				aw.WAR_HAZARD_STATUS_DESC,
				
				aw.ech,
				aw.ech_name,
				aw.ech_cd,
				aw.ECH_FIRST_NM,
				aw.ECH_LAST_NM,
				aw.ULU,
				aw.ulu_name,
				aw.ulu_cd,
				aw.ULU_FIRST_NM,
				aw.ULU_LAST_NM,

				aw.LB,
				aw.LB_NAME,
				aw.LB_CD,
				aw.LB_DOM_RGN_NM,
				aw.LB_DOM_RGN_CD,
				aw.LB_PHONE_NBR,
				aw.LB_DOM_CTRY_CD,
				aw.LB_SIC_CD,
				aw.LB_FORTUNE_500,
				aw.LB_NAIC,
				aw.LB_ANN_REV,
				aw.LB_DOM_ST_CD,
				aw.LB_POSTAL_CD,
				aw.LB_LGL_NM,
				aw.LB_ADDR_NM,
				aw.LB_ADDR_LINE2,
				aw.LB_ADDR_LINE1,
				aw.LB_MKT_CAP,
				aw.LB_ADDR_LINE4,
				aw.LB_FAX_NBR,
				aw.LB_ADDR,
				aw.LB_DOM_CTRY_NM,
				aw.LB_DOM_ST_NM,
				aw.LB_ADDR_LINE3,
				aw.LB_ADDR_LINE5,
				aw.LB_D_AND_B,
				aw.doc_path,
				aw.CLMT_SIC_CD,
				aw.BE_START_DATE,
				aw.BE_END_DATE								
				 
)

		WHEN MATCHED THEN 
		UPDATE SET 
				mce.be_id = aw.be_id,
				mce.start_date = aw.start_date,
				mce.end_date = aw.end_date,
				mce.CLM_TYP = aw.CLM_TYP,
				mce.CLM_STAT = aw.CLM_STAT,
				mce.DT_LOSS_QUAL = aw.DT_LOSS_QUAL,
				mce.LVL1_CAT = aw.LVL1_CAT,
				mce.LVL2_CAT = aw.LVL2_CAT,
				mce.LVL3_CAT = aw.LVL3_CAT,
				mce.HNDL_BRNCH = aw.HNDL_BRNCH,
				mce.ORIGIN_BRCH = aw.ORIGIN_BRCH,
				mce.SBRGTN = aw.SBRGTN,
				mce.DNL_RSN = aw.DNL_RSN,
				mce.ACTN = aw.ACTN,
				mce.INTGRTD_OCC = aw.INTGRTD_OCC,
				mce.LOSS_AREA = aw.LOSS_AREA,
				mce.NRTV_GRP = aw.NRTV_GRP,
				mce.LOSS_ANAL2 = aw.LOSS_ANAL2,
				mce.LOSS_ANAL3 = aw.LOSS_ANAL3,
				mce.LOSS_ANAL4 = aw.LOSS_ANAL4,
				mce.CLM_HNDLR = aw.CLM_HNDLR,
				mce.CLAIMANT = aw.CLAIMANT,
				mce.LOSS_CAUSE = aw.LOSS_CAUSE,
				mce.CLM_TYP_NAME = aw.CLM_TYP_NAME,
				mce.CLM_TYPE_CD = aw.CLM_TYPE_CD,
				mce.CLM_STAT_NAME = aw.CLM_STAT_NAME,
				mce.CLM_STATUS_CD = aw.CLM_STATUS_CD,
				mce.DT_LOSS_QUAL_NAME = aw.DT_LOSS_QUAL_NAME,
				mce.DT_LOSS_QUAL_CD = aw.DT_LOSS_QUAL_CD,
				mce.LOSS_CAUSE_NAME = aw.LOSS_CAUSE_NAME,
				mce.LOSS_CAUSE_CD = aw.LOSS_CAUSE_CD,
				mce.ORIGIN_BRCH_NAME = aw.ORIGIN_BRCH_NAME,
				mce.ORIGIN_BRCH_CD = aw.ORIGIN_BRCH_CD,
				mce.SBRGTN_NAME = aw.SBRGTN_NAME,
				mce.SBRGTN_CD = aw.SBRGTN_CD,
				mce.DNL_RSN_NAME = aw.DNL_RSN_NAME,
				mce.DNL_RSN_CD = aw.DNL_RSN_CD,
				mce.ACTN_NAME = aw.ACTN_NAME,
				mce.ACTN_CD = aw.ACTN_CD,
				mce.INTGRTD_OCC_NAME = aw.INTGRTD_OCC_NAME,
				mce.INTGRTD_OCC_CD = aw.INTGRTD_OCC_CD,
				mce.LOSS_AREA_NAME = aw.LOSS_AREA_NAME,
				mce.LOSS_AREA_CD = aw.LOSS_AREA_CD,
				mce.NRTV_GRP_NAME = aw.NRTV_GRP_NAME,
				mce.NRTV_GRP_CD = aw.NRTV_GRP_CD,
				mce.LOSS_ANAL2_NAME = aw.LOSS_ANAL2_NAME,
				mce.LOSS_ANAL2_CD = aw.LOSS_ANAL2_CD,
				mce.LOSS_ANAL3_NAME = aw.LOSS_ANAL3_NAME,
				mce.LOSS_ANAL3_CD = aw.LOSS_ANAL3_CD,
				mce.LOSS_ANAL4_NAME = aw.LOSS_ANAL4_NAME,
				mce.LOSS_ANAL4_CD = aw.LOSS_ANAL4_CD,
				mce.LVL1_CAT_NAME = aw.LVL1_CAT_NAME,
				mce.LVL1_CAT_CD = aw.LVL1_CAT_CD,
				mce.LVL1_CAT_QUAL = aw.LVL1_CAT_QUAL,
				mce.LVL2_CAT_NAME = aw.LVL2_CAT_NAME,
				mce.LVL2_CAT_CD = aw.LVL2_CAT_CD,
				mce.LVL2_CAT_QUAL = aw.LVL2_CAT_QUAL,
				mce.LVL3_CAT_NAME = aw.LVL3_CAT_NAME,
				mce.LVL3_CAT_CD = aw.LVL3_CAT_CD,
				mce.LVL3_CAT_QUAL = aw.LVL3_CAT_QUAL,
				mce.CLM_HNDLR_NAME = aw.CLM_HNDLR_NAME,
				mce.CLM_HNDLR_CD = aw.CLM_HNDLR_CD,
				mce.CLAIMANT_NAME = aw.CLAIMANT_NAME,
				mce.CLMT_CODE = aw.CLMT_CODE,
				mce.CLMT_LGL_NAME = aw.CLMT_LGL_NAME,
				mce.CLMT_ADDR = aw.CLMT_ADDR,
				mce.CLMT_ADDR_LINE1 = aw.CLMT_ADDR_LINE1,
				mce.CLMT_ADDR_LINE2 = aw.CLMT_ADDR_LINE2,
				mce.CLMT_ADDR_LINE3 = aw.CLMT_ADDR_LINE3,
				mce.CLMT_ADDR_LINE4 = aw.CLMT_ADDR_LINE4,
				mce.CLMT_ADDR_LINE5 = aw.CLMT_ADDR_LINE5,
				mce.CLMT_D_AND_B = aw.CLMT_D_AND_B,
				mce.CLMT_DOM_RGN_CD = aw.CLMT_DOM_RGN_CD,
				mce.CLMT_DOM_REG_NM = aw.CLMT_DOM_REG_NM,
				mce.CLMT_MKT_CAP = aw.CLMT_MKT_CAP,
				mce.CLMT_DOM_CTRY_CD = aw.CLMT_DOM_CTRY_CD,
				mce.CLMT_DOM_CTRY_NM = aw.CLMT_DOM_CTRY_NM,
				mce.CLMT_DOM_ST_CD = aw.CLMT_DOM_ST_CD,
				mce.CLMT_DOM_ST_NM = aw.CLMT_DOM_ST_NM,
				mce.CLMT_PHONE_NBR = aw.CLMT_PHONE_NBR,
				mce.CLMT_ANN_REV = aw.CLMT_ANN_REV,
				mce.CLMT_FORTUNE_500 = aw.CLMT_FORTUNE_500,
				mce.CLMT_ADDR_NM = aw.CLMT_ADDR_NM,
				mce.CLMT_POST_CD = aw.CLMT_POST_CD,
				mce.CLMT_NAIC = aw.CLMT_NAIC,
				mce.CLMT_FAX_NBR = aw.CLMT_FAX_NBR,
				mce.HNDL_BRNCH_NAME = aw.HNDL_BRNCH_NAME,
				mce.HNDL_BRNCH_CD = aw.HNDL_BRNCH_CD,
				mce.CLM_NAME = aw.CLM_NAME,
				mce.CLM_CD = aw.CLM_CD,
				mce.DT_LAST_UPDT = aw.DT_LAST_UPDT,
				mce.NEXT_RVW_DT = aw.NEXT_RVW_DT,
				mce.ADVSD_DT = aw.ADVSD_DT,
				mce.LOSS_BRKR_REF1 = aw.LOSS_BRKR_REF1,
				mce.LOSS_BRKR_REF2 = aw.LOSS_BRKR_REF2,
				mce.DT_LAST_MVMT = aw.DT_LAST_MVMT,
				mce.CLAIM_CLOSED_DATE = aw.CLAIM_CLOSED_DATE,
				mce.EVNT_DT = aw.EVNT_DT,
				mce.ATTCH_DT = aw.ATTCH_DT,
				mce.CLM_MSTR_REF = aw.CLM_MSTR_REF,
				mce.DT_LOSS_FROM = aw.DT_LOSS_FROM,
				mce.DT_LOSS_TO = aw.DT_LOSS_TO,
				mce.ACCIDENT_DATE = aw.ACCIDENT_DATE,
				mce.DT_LAST_SEEN = aw.DT_LAST_SEEN,
				mce.ADVISE_TYPE_QUALIFIER = aw.ADVISE_TYPE_QUALIFIER,
				mce.MSTR_PLCY_PARENT = aw.MSTR_PLCY_PARENT,
				mce.AUTH_BY = aw.AUTH_BY,
				mce.FRST_MVMT_LST_MVD = aw.FRST_MVMT_LST_MVD,
				mce.SCND_MVMT_LST_MVD = aw.SCND_MVMT_LST_MVD,
				mce.THRD_MVMT_LST_MVD = aw.THRD_MVMT_LST_MVD,
				mce.AUTH_BY_NAME = aw.AUTH_BY_NAME,
				mce.AUTHORIZED_BY_CODE = aw.AUTHORIZED_BY_CODE,
				mce.CLM_SECT_NAME = aw.CLM_SECT_NAME,
				mce.CLM_SECT_CD = aw.CLM_SECT_CD,
				mce.MJR_PART_TYPE_CD = aw.MJR_PART_TYPE_CD,
				mce.UA_LN_TYPE = aw.UA_LN_TYPE,
				mce.PART_GRP_NBR = aw.PART_GRP_NBR,
				mce.MJR_PART_TYPE = aw.MJR_PART_TYPE,
				mce.FRST_MVMT_LST_MVD_NAME = aw.FRST_MVMT_LST_MVD_NAME,
				mce.FRST_MVMT_LST_MVD_CD = aw.FRST_MVMT_LST_MVD_CD,
				mce.SCND_MVMT_LST_MVD_NAME = aw.SCND_MVMT_LST_MVD_NAME,
				mce.SCND_MVMT_LST_MVD_CD = aw.SCND_MVMT_LST_MVD_CD,
				mce.THRD_MVMT_LST_MVD_NAME = aw.THRD_MVMT_LST_MVD_NAME,
				mce.THRD_MVMT_LST_MVD_CD = aw.THRD_MVMT_LST_MVD_CD,
				mce.CA = aw.CA,
				mce.CA_NAME = aw.CA_NAME,
				mce.CA_CD = aw.CA_CD,
				mce.CA_ADDR_LINE5 = aw.CA_ADDR_LINE5,
				mce.CA_POSTAL_CD = aw.CA_POSTAL_CD,
				mce.CA_ADDR_LINE3 = aw.CA_ADDR_LINE3,
				mce.CA_ADDR_LINE1 = aw.CA_ADDR_LINE1,
				mce.CA_ADDR_NM = aw.CA_ADDR_NM,
				mce.CA_ADDR_LINE4 = aw.CA_ADDR_LINE4,
				mce.CA_DOM_CTRY_NM = aw.CA_DOM_CTRY_NM,
				mce.CA_D_AND_B = aw.CA_D_AND_B,
				mce.CA_SIC_CD = aw.CA_SIC_CD,
				mce.CA_FAX_NBR = aw.CA_FAX_NBR,
				mce.CA_PHONE_NBR = aw.CA_PHONE_NBR,
				mce.CA_ANN_REV = aw.CA_ANN_REV,
				mce.CA_MKT_CAP = aw.CA_MKT_CAP,
				mce.CA_NAIC = aw.CA_NAIC,
				mce.CA_FORTUNE_500 = aw.CA_FORTUNE_500,
				mce.CA_ADDR = aw.CA_ADDR,
				mce.CA_ADDR_LINE2 = aw.CA_ADDR_LINE2,
				mce.CA_DOM_ST_NM = aw.CA_DOM_ST_NM,
				mce.CA_DOM_RGN_CD = aw.CA_DOM_RGN_CD,
				mce.CA_LGL_NM = aw.CA_LGL_NM,
				mce.CA_DOM_CTRY_CD = aw.CA_DOM_CTRY_CD,
				mce.CA_DOM_ST_CD = aw.CA_DOM_ST_CD,
				mce.CA_DOM_RGN_NM = aw.CA_DOM_RGN_NM,
				mce.CLAIM_SOURCE = aw.CLAIM_SOURCE,
				--new Dragon Claim columns 10/18/2019---
				mce.PROCEDE_CLAIM_GROUP_NAME=aw.PROCEDE_CLAIM_GROUP_NAME,
				mce.AOP_DESC=aw.AOP_DESC,
				mce.DATE_IN_INBOX=aw.DATE_IN_INBOX,
				mce.COVERAGE_CONFIRMATION_DESC=aw.COVERAGE_CONFIRMATION_DESC,
				mce.CONTRACT_AGENCY=aw.CONTRACT_AGENCY,
				mce.CONTRACT_NUMBER=aw.CONTRACT_NUMBER,
				mce.DUTY_TO_DEFEND_DESC=aw.DUTY_TO_DEFEND_DESC,
				mce.PTSD_FLAG=aw.PTSD_FLAG,
				mce.CLAIMSMADE_OCCURRENCE=aw.CLAIMSMADE_OCCURRENCE,
				mce.MEDICAL_CLASHES_FLAG_DESC=aw.MEDICAL_CLASHES_FLAG_DESC,
				mce.MEDICAL_CLASHES_DESC=aw.MEDICAL_CLASHES_DESC,
				mce.LOCATION_UNIT=aw.LOCATION_UNIT,
				mce.SPECIALTY=aw.SPECIALTY,
				mce.INITIAL_DEMAND=aw.INITIAL_DEMAND,
				mce.CLAIMANT_REOPENED_DATE=aw.CLAIMANT_REOPENED_DATE,
				mce.DRG_COVERAGE=aw.DRG_COVERAGE,
				mce.EXAMINER2=aw.EXAMINER2,
				mce.EXAMINER3=aw.EXAMINER3,
				mce.DATE_CLAIM_ASSERTED=aw.DATE_CLAIM_ASSERTED,
				mce.INCIDENT_ADDRESS1=aw.INCIDENT_ADDRESS1,
				mce.INCIDENT_ADDRESS2=aw.INCIDENT_ADDRESS2,
				mce.INCIDENT_CITY=aw.INCIDENT_CITY,
				mce.INCIDENT_STATE=aw.INCIDENT_STATE,
				mce.INCIDENT_ZIP_CODE=aw.INCIDENT_ZIP_CODE,
				mce.INCIDENT_COUNTY=aw.INCIDENT_COUNTY,
				mce.ACCIDENT_LOSS_TYPE=aw.ACCIDENT_LOSS_TYPE,
				mce.RPGCERTIFICATEMEMBER=aw.RPGCERTIFICATEMEMBER,
				mce.RPGCERTIFICATENUMBER=aw.RPGCERTIFICATENUMBER,
				mce.ACCIDENT_ZIP=aw.ACCIDENT_ZIP,
				mce.LOSS_INDICATOR=aw.LOSS_INDICATOR,
				mce.ACCIDENT_LOSS_TYPE_CODE=aw.ACCIDENT_LOSS_TYPE_CODE,
				mce.CLAIMANT_FIRST_NAME=aw.CLAIMANT_FIRST_NAME,
				mce.CLAIMANT_MIDDLE_NAME=aw.CLAIMANT_MIDDLE_NAME,
				mce.CLAIMANT_LAST_NAME=aw.CLAIMANT_LAST_NAME,
				mce.ACCIDENT_LOSS_TYPE_GROUP_CODE=aw.ACCIDENT_LOSS_TYPE_GROUP_CODE,
				mce.ACCIDENT_LOSS_TYPE_GROUP_DESC=aw.ACCIDENT_LOSS_TYPE_GROUP_DESC,
				mce.NSMEXAMINERPHONENUMBER=aw.NSMEXAMINERPHONENUMBER,
				mce.NSMEXAMINEREMAILADDRESS=aw.NSMEXAMINEREMAILADDRESS,
				mce.SSN=aw.SSN,
				mce.BIRTH_DATE=aw.BIRTH_DATE,
				mce.CLAIMANT_GENDER=aw.CLAIMANT_GENDER,
				
				mce.ADDTL_CLAIMANT_STATUS_CODE=aw.ADDTL_CLAIMANT_STATUS_CODE,
				mce.ADDTL_CLAIMANT_STATUS_DESC=aw.ADDTL_CLAIMANT_STATUS_DESC,
				mce.AFFILIATE_CLAIM_NUMBER=aw.AFFILIATE_CLAIM_NUMBER,
				mce.CLAIM_ALT_CAUSE_GROUP_CODE=aw.CLAIM_ALT_CAUSE_GROUP_CODE,
				mce.CLAIM_ALT_CAUSE_GROUP_DESC=aw.CLAIM_ALT_CAUSE_GROUP_DESC,
				mce.CLAIM_ALTERNATE_CAUSE_CODE=aw.CLAIM_ALTERNATE_CAUSE_CODE,
				mce.CLAIM_ALTERNATE_CAUSE_DESC=aw.CLAIM_ALTERNATE_CAUSE_DESC,
				mce.CLAIM_CAUSE_GROUP_CODE=aw.CLAIM_CAUSE_GROUP_CODE,
				mce.CLAIM_CAUSE_GROUP_DESC=aw.CLAIM_CAUSE_GROUP_DESC,
				mce.CLAIM_MADE_DATE=aw.CLAIM_MADE_DATE,
				mce.CLAIMANT_AFFILIATE_NUMBER=aw.CLAIMANT_AFFILIATE_NUMBER,
				mce.CLAIMANT_CLASSIFICATION=aw.CLAIMANT_CLASSIFICATION,
				mce.CLAIMANT_MINOR_COVERAGE=aw.CLAIMANT_MINOR_COVERAGE,
				mce.CLAIMANTLOSSDESCRIPTION=aw.CLAIMANTLOSSDESCRIPTION,
				mce.CLAIMSTPADESC=aw.CLAIMSTPADESC,
				mce.CLAIMSTPAID=aw.CLAIMSTPAID,
				mce.DATE_REPORTED_TO_DARWIN=aw.DATE_REPORTED_TO_DARWIN,
				mce.EXAMINER1=aw.EXAMINER1,
				mce.FILE_TYPE=aw.FILE_TYPE,
				mce.FINPRODGRP=aw.FINPRODGRP,
				mce.INCIDENT_DESC=aw.INCIDENT_DESC,
				mce.INCIDENT_LOCATION_DESC=aw.INCIDENT_LOCATION_DESC,
				mce.INSURANCE_TYPE_CODE=aw.INSURANCE_TYPE_CODE,
				mce.INSURANCE_TYPE_DESC=aw.INSURANCE_TYPE_DESC,
				mce.INSURED_STATE=aw.INSURED_STATE,
				mce.IVOS_PRODUCT=aw.IVOS_PRODUCT,
				mce.LITIGATED=aw.LITIGATED,
				mce.LITIGATION_TYPE_DESC=aw.LITIGATION_TYPE_DESC,
				mce.MASTER_CLAIM_NUMBER=aw.MASTER_CLAIM_NUMBER,
				mce.MASTERCLAIM=aw.MASTERCLAIM,
				mce.NATURE_OF_ALLEGATION=aw.NATURE_OF_ALLEGATION,
				mce.NATURE_OF_ALLEGATION_GROU=aw.NATURE_OF_ALLEGATION_GROU,
				mce.NATURE_OF_INJURY_DESC=aw.NATURE_OF_INJURY_DESC,
				mce.NATURE_OF_INJURY_GROUP=aw.NATURE_OF_INJURY_GROUP,
				mce.PER_CLAIM_DEDUCTIBLE=aw.PER_CLAIM_DEDUCTIBLE,
				mce.PER_CLAIM_LIMIT=aw.PER_CLAIM_LIMIT,
				mce.REPRESENTED=aw.REPRESENTED,
				mce.SEVERE_REPORTABLE=aw.SEVERE_REPORTABLE,
				mce.SEVERITY_CODE=aw.SEVERITY,
				mce.WAR_HAZARD_DATE_APPROVED=aw.WAR_HAZARD_DATE_APPROVED,
				mce.WAR_HAZARD_DATE_SUBMITTED=aw.WAR_HAZARD_DATE_SUBMITTED,
				mce.WAR_HAZARD_STATUS_CODE=aw.WAR_HAZARD_STATUS_CODE,
				mce.WAR_HAZARD_STATUS_DESC=aw.WAR_HAZARD_STATUS_DESC,
				
				mce.ech= aw.ech,
				mce.ech_name= aw.ech_name,
				mce.ech_cd= aw.ech_cd,
				mce.ECH_FIRST_NM= aw.ECH_FIRST_NM,
				mce.ECH_LAST_NM= aw.ECH_LAST_NM,
				mce.ULU=aw.ULU ,
				mce.ulu_name=aw.ulu_name ,
				mce.ulu_cd=aw.ulu_cd ,
				mce.ULU_FIRST_NM= aw.ULU_FIRST_NM,
				mce.ULU_LAST_NM=aw.ULU_LAST_NM, 
				
				mce.LB	=	aw.LB,
				mce.LB_NAME	=	aw.LB_NAME,
				mce.LB_CD	=	aw.LB_CD,
				mce.LB_DOM_RGN_NM	=	aw.LB_DOM_RGN_NM,
				mce.LB_DOM_RGN_CD	=	aw.LB_DOM_RGN_CD,
				mce.LB_PHONE_NBR	=	aw.LB_PHONE_NBR,
				mce.LB_DOM_CTRY_CD	=	aw.LB_DOM_CTRY_CD,
				mce.LB_SIC_CD	=	aw.LB_SIC_CD,
				mce.LB_FORTUNE_500	=	aw.LB_FORTUNE_500,
				mce.LB_NAIC	=	aw.LB_NAIC,
				mce.LB_ANN_REV	=	aw.LB_ANN_REV,
				mce.LB_DOM_ST_CD	=	aw.LB_DOM_ST_CD,
				mce.LB_POSTAL_CD	=	aw.LB_POSTAL_CD,
				mce.LB_LGL_NM	=	aw.LB_LGL_NM,
				mce.LB_ADDR_NM	=	aw.LB_ADDR_NM,
				mce.LB_ADDR_LINE2	=	aw.LB_ADDR_LINE2,
				mce.LB_ADDR_LINE1	=	aw.LB_ADDR_LINE1,
				mce.LB_MKT_CAP	=	aw.LB_MKT_CAP,
				mce.LB_ADDR_LINE4	=	aw.LB_ADDR_LINE4,
				mce.LB_FAX_NBR	=	aw.LB_FAX_NBR,
				mce.LB_ADDR	=	aw.LB_ADDR,
				mce.LB_DOM_CTRY_NM	=	aw.LB_DOM_CTRY_NM,
				mce.LB_DOM_ST_NM	=	aw.LB_DOM_ST_NM,
				mce.LB_ADDR_LINE3	=	aw.LB_ADDR_LINE3,
				mce.LB_ADDR_LINE5	=	aw.LB_ADDR_LINE5,
				mce.LB_D_AND_B	=	aw.LB_D_AND_B,
				mce.doc_path	=	aw.doc_path,
				mce.CLMT_SIC_CD	=	aw.CLMT_SIC_CD,
				mce.BE_START_DATE	=	aw.BE_START_DATE,
				mce.BE_END_DATE	=	aw.BE_END_DATE
				;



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

