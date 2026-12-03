-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_plcy


CREATE PROCEDURE cognos.usp_load_att_plcy
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
            FROM cognos.att_plcy;

            INSERT INTO cognos.att_plcy
            (
                be_id,
                plcy_cd,
                be_name,
                mstr_plcy_cd,
                plcy_endrsmnt_num,
                plcy_nbr,
                plcy_renew_of,
                last_updt_dt,
                awac_pct_share,
                comm_p_1,
                incept__1,
                exp__1,
                wrttn_dt,
                plcy_admitted_flag,
                recvd_dt,
                bound_dt,
                quote_dt,
                pendlit_dt,
                icp,
                icp_flag,
                us_business_type,
                us_business_type_flag,
                uw__1,
                adr_level,
                pgm_pol_revenue,
                pgm_,
                pgm_secondary_code,
                pol_count_type,
                pol_count_number,
                policy_source,
                policy_subproduct,
                pgm_program_manager,
                dr,
                dr_publicflag,
                dr_reinsuranceonly,
                dr_subdefenseivo,
                dr_source,
                dr_subprogram,
                dr_typeoforg,
                dr_typeoforgid,
                dr_sideadic,
                dr_aspn,
                dr_corecraft,
                dr_goalgroup,
                dr_plangroup,
                dr_lineofbusiness,
                dr_leadgroup,
                dr_statuscomments,
                dr_submissionid,
                SIF_OIF,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
				MaintenancePeriod,
				TestingPeriod,
                source_key,
				renewal_count,
				ACTUARIAL_LOB,
				DRSubAWProductLine,
				GENIUSEXPIRINGPOLICYNUM,
				POLICY_HAS_SUBJECTIVITIES,
				SUBMARKETCAP,
				SUBTOTALASSETS,
				SUBTOTALREVENUE,
				SUBNYFTZCLASS,
				SUBNYFTZCODE,
				SURPLUS_LINES_CONTACT_NAME,
				SURPLUS_LINES_AGENCY_NAME,
				SURPLUS_LINES_ADDRESS_1,
				SURPLUS_LINES_ADDRESS_2,
				SURPLUS_LINES_CITY,
				SURPLUS_LINES_STATE,
				SURPLUS_LINES_ZIP_CODE,
				SURPLUS_LINES_LICENSE_NUMBER,
				SURPLUS_LINES_NJ_TRX_NUMBER,
				SURPLUS_LINES_NH_EMP_ID_NUMBER,
				CONSTRUCTION,
				SUBTREATYALLOC,
				SUBLIMIT37,
				SUBLIMIT38,
				SUBLIMIT39,
				SUBLIMIT40,
				SUBLIMIT41,
				SUBLIMIT42,
				SUBLIMIT43,
				SUBLIMIT44,
				SUBDED18,
				SUBDED19,
				SUBDED20,
				FACULTATIVE_REINSURANCE,
				FACULTATIVE_REINSURANCE2,
				SUBPRODUCTIONSEGMENTID,
				SUBPRODUCTIONSEGMENTDESC,
				REINSDESIGNATIONCODE1,
				REINSDESIGNATIONCODE2,
				SUBLIMIT1,
				SUBLIMIT2,
				SUBLIMIT3,
				SUBLIMIT4,
				SUBLIMIT5,
				SUBLIMIT6,
				SUBLIMIT7,
				SUBLIMIT8,
				SUBLIMIT9,
				SUBLIMIT10,
				SUBLIMIT11,
				SUBLIMIT12,
				SUBLIMIT13,
				SUBLIMIT14,
				SUBLIMIT15,
				SUBLIMIT16,
				SUBLIMIT17,
				SUBLIMIT18,
				SUBLIMIT19,
				SUBLIMIT20,
				SUBLIMIT21,
				SUBLIMIT22,
				SUBLIMIT23,
				SUBLIMIT24,
				SUBLIMIT25,
				SUBLIMIT26,
				SUBLIMIT27,
				SUBLIMIT28,
				SUBLIMIT29,
				SUBLIMIT30,
				SUBLIMIT31,
				SUBLIMIT32,
				SUBLIMIT33,
				SUBLIMIT34,
				SUBLIMIT35,
				SUBLIMIT36,
				SUBDED1,
				SUBDED2,
				SUBDED3,
				SUBDED4,
				SUBDED5,
				SUBDED6,
				SUBDED7,
				SUBDED8,
				SUBDED9,
				SUBDED10,
				SUBDED11,
				SUBDED12,
				SUBDED13,
				SUBDED14,
				SUBDED15,
				SUBDED16,
				SUBDED17,
				MIN_QUOTED_PREMIUM,

				-- Added for OB EDW2 RMG 27/09/2023
				PLCY_LIMIT ,
				PLCY_CURR_CD ,
				PLCY_EXCESS ,
				PLCY_EXPOSURE ,
				PLCY_DEDUCTIBLE ,
				PLCY_LIMIT_EXCH_RATE ,
				PLCY_LIMIT_USD ,
				PLCY_EXCESS_USD ,
				PLCY_EXPOSURE_USD ,
				PLCY_DEDUCTIBLE_USD ,
				LLOYDS_LEADER1_CD ,
				LLOYDS_LEADER1_DESC ,
				LLOYDS_LEADER2_CD ,
				LLOYDS_LEADER2_DESC ,
				-- END Added for OB EDW2 RMG 27/09/2023

				PROOF_ISSUANCE_DATE,
				ISSUANCE_DATE,
				MIDTERM_ISSUANCE_DATE,
				ISSUE_COMMENT,
				SUBJECTIVITY_ALL_COMPLETE,
				EMAIL_DATE_BROKER,
				NOTES_DUE_DATE,
				NOTES_COMPLETED_SENT_DATE,
				ACCOUNTCOORDINATOR,
				SUBJECTIVITIES_FOLLOWUP_DATE,
				SUBENROLLEESNO,
				EXP_DATE_GEN_WARRANTIES,
				SHARP_ACCOUNT,
				SUBQUOTASHARE,
				SUBLAYERPCT,
				AUDITABLE_POLICY,
				RPG_ACCOUNT,
				NEW_BUSINESS_RUNOFF,
				SUBCANCELLATIONDATE,
				CATEGORY_ONTARIO,
				INDUSTRY_CLASS_ONTARIO,
				INDUSTRY_CLASS_CODE_ONTARIO,
				INDUSTRY_STD_EXP_TYPE_ONTARIO,
				EXPOSURE_UNITS_ONTARIO,
				STACKED,
				STACKED_OVER_SUBID,
				MIN_EARN,
				MIN_EARN_PCT,
				HAZARDGROUP,
				INDUSTRYCLASS,
				EARN_FULLY_AT_INCEPTION,
				SUBLIMIT45,
				SUBLIMIT46,
				SUBLIMIT47,
				SUBLIMIT48,
				SUBLIMIT49,
				SUBLIMIT50,
				SUBLIMIT51,
				SUBLIMIT52,
				SUBLIMIT53,
				SUBLIMIT54,
				SUBLIMIT55,
				SUBLIMIT56,
				SUBLIMIT57,
				SUBLIMIT58,
				SUBLIMIT59,
				SUBLIMIT60,
				SUBLIMIT61,
				SUBLIMIT62,
				SUBLIMIT63,
				SUBLIMIT64,
				SUBLIMIT65,
				SUBLIMIT66,
				SUBLIMIT67,
				SUBLIMIT68,
				SUBLIMIT69,
				SUBLIMIT70,
				SUBLIMIT71,
				SUBLIMIT72,
				SUBLIMIT73,
				SUBLIMIT74,
				SUBLIMIT75,
				SUBLIMIT76,
				SUBLIMIT77,
				SUBLIMIT78,
				SUBLIMIT79,
				SUBLIMIT80,
				SUBLIMIT81,
				SUBLIMIT82,
				SUBLIMIT83,
				SUBLIMIT84,
				SUBLIMIT85,
				SUBLIMIT86,
				SUBLIMIT87,
				SUBLIMIT88,
				SUBLIMIT89,
				SUBDED21,
				SUBDED22,
				SUBDED23,
				SUBDED24,
				SUBDED25,
				SUBDED26,
				SUBDED27,
				SUBDED28,
				SUBDED29,
				SUBDED30,
				SUBDED31,
				SUBDED32,
				SUBDED33,
				SUBDED34,
				SUBDED35,
				SUBDED36,
				SUBDED37,
				SUBDED38,
				SUBDED39,
				SUBDED40,
				SUBDED41,
				SUBDED42,
				SUBDED43,
				SUBDED44,
				SUBDED45,
				SUBDED46,
				SUBDED47,
				SUBDED48,
				NON_RENEWABLE_INDICATOR,
				STOP_LOSS_INDICATOR,
				CEDENT_CARRIER,
				SUBCREATEDBY,
				DR_PLCY_NBR,
				DR_SUBRETRODATE,
				SUBPRIORPOLICYNO,
				CANCELLATION_METHOD,
				WORKPLACE_HOTLINE,
				FULL_SRVC_OR_CONTENT_ONLY,
				ACC_NAME,
				ACC_REGION,
				ACC_BRANCH_OFFICE,
				ACC_UNDERWRITER,
				ACC_STATUS,
				ACC_ULTIMATE_DISPOSITION,
				SUBDED49,
				SUBDED50,
				SUBDED51,
				SUBDED52,
				SUBDED53,
				SUBDED54,
				SUBDED55,
				SUBDED56,
				SUBDED57,
				SUBDED58,
				SUBDED59,
				SUBDED60,
				TRIA_ACCEPTED,
				ISO_CLASS_CODE,
				ISO_EXPOSURE_BASE_TYPE,
				EXPOSURE_UNITS_GENERAL_LIABILITY,
				EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
				EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
				EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
				EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
				EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
				EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
				EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
				EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
				EXPOSURE_UNITS_PRIVATE_PASS,
				EXPOSURE_UNITS_BUS,
				EXPOSURE_UNITS_AMBULANCE,
				EXPOSURE_UNITS_POLICE,
				EXPOSURE_UNITS_TOTAL_UNITS,
				WAGE_AND_HOUR_COVERAGE,
				WAGE_AND_HOUR_SUBLIMIT,
				WAGE_AND_HOUR_RETENTION,
				WAGE_AND_HOUR_START_DATE,
				WAGE_AND_HOUR_TRAINING_COMPLETE,
				WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
				STACKED_OVER_PLCY_NBR,
				DEREG_Flag,
				DatePolicyDocsIssued,
				DatePolicyDocsReceivedFromBroker,
				IPO_INDICATOR,
				GPL_INDICATOR,
				LARGE_DEDUCTIBLE_PROGRAM,
				SIR_DEDUCTIBLE_GUARANTEEDCOST,
				NumLawyers,
				IMBR_CONSTRUCTION_TYPE,
				IMCOP_CONSTRUCTION_TYPE,
				IMWLL_CONSTRUCTION_TYPE,
				IMBR_PROTECTION_CLASS,
				IMCOP_PROTECTION_CLASS,
				IMWLL_PROTECTION_CLASS,
				SUBSIC, 
				SUBAUDITFREQUENCY,
				SUBPREMAUDITAPPDATE,
				SUBPREMAUDITBROKERDATE,
				NumEmployees,
		        SURPLUS_LINES_HOME_STATE,
		        SURPLUS_LINES_ENTITY,
		        SURPLUS_LINES_NPN,
				IPO_DESPAC_SPAC_REVERSE_MERGER
            )
            SELECT be_id,
                plcy_cd,
                be_name,
                mstr_plcy_cd,
                plcy_endrsmnt_num,
                plcy_nbr,
                plcy_renew_of,
                last_updt_dt,
                awac_pct_share,
                comm_p_1,
                incept__1,
                exp__1,
                wrttn_dt,
                plcy_admitted_flag,
                recvd_dt,
                bound_dt,
                quote_dt,
                pendlit_dt,
                icp,
                icp_flag,
                us_business_type,
                us_business_type_flag,
                uw__1,
                adr_level,
                pgm_pol_revenue,
                pgm_,
                pgm_secondary_code,
                pol_count_type,
                pol_count_number,
                policy_source,
                policy_subproduct,
                pgm_program_manager,
                dr,
                dr_publicflag,
                dr_reinsuranceonly,
                dr_subdefenseivo,
                dr_source,
                dr_subprogram,
                dr_typeoforg,
                dr_typeoforgid,
                dr_sideadic,
                dr_aspn,
                dr_corecraft,
                dr_goalgroup,
                dr_plangroup,
                dr_lineofbusiness,
                dr_leadgroup,
                dr_statuscomments,
                dr_submissionid,
                SIF_OIF,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
				MaintenancePeriod,
				TestingPeriod,
                source_key,
				renewal_count,
				ACTUARIAL_LOB,
				DRSubAWProductLine,
				GENIUSEXPIRINGPOLICYNUM,
				POLICY_HAS_SUBJECTIVITIES,
				SUBMARKETCAP,
				SUBTOTALASSETS,
				SUBTOTALREVENUE,
				SUBNYFTZCLASS,
				SUBNYFTZCODE,
				SURPLUS_LINES_CONTACT_NAME,
				SURPLUS_LINES_AGENCY_NAME,
				SURPLUS_LINES_ADDRESS_1,
				SURPLUS_LINES_ADDRESS_2,
				SURPLUS_LINES_CITY,
				SURPLUS_LINES_STATE,
				SURPLUS_LINES_ZIP_CODE,
				SURPLUS_LINES_LICENSE_NUMBER,
				SURPLUS_LINES_NJ_TRX_NUMBER,
				SURPLUS_LINES_NH_EMP_ID_NUMBER,
				CONSTRUCTION,
				SUBTREATYALLOC,
				SUBLIMIT37,
				SUBLIMIT38,
				SUBLIMIT39,
				SUBLIMIT40,
				SUBLIMIT41,
				SUBLIMIT42,
				SUBLIMIT43,
				SUBLIMIT44,
				SUBDED18,
				SUBDED19,
				SUBDED20,
				FACULTATIVE_REINSURANCE,
				FACULTATIVE_REINSURANCE2,
				SUBPRODUCTIONSEGMENTID,
				SUBPRODUCTIONSEGMENTDESC,
				REINSDESIGNATIONCODE1,
				REINSDESIGNATIONCODE2,
				SUBLIMIT1,
				SUBLIMIT2,
				SUBLIMIT3,
				SUBLIMIT4,
				SUBLIMIT5,
				SUBLIMIT6,
				SUBLIMIT7,
				SUBLIMIT8,
				SUBLIMIT9,
				SUBLIMIT10,
				SUBLIMIT11,
				SUBLIMIT12,
				SUBLIMIT13,
				SUBLIMIT14,
				SUBLIMIT15,
				SUBLIMIT16,
				SUBLIMIT17,
				SUBLIMIT18,
				SUBLIMIT19,
				SUBLIMIT20,
				SUBLIMIT21,
				SUBLIMIT22,
				SUBLIMIT23,
				SUBLIMIT24,
				SUBLIMIT25,
				SUBLIMIT26,
				SUBLIMIT27,
				SUBLIMIT28,
				SUBLIMIT29,
				SUBLIMIT30,
				SUBLIMIT31,
				SUBLIMIT32,
				SUBLIMIT33,
				SUBLIMIT34,
				SUBLIMIT35,
				SUBLIMIT36,
				SUBDED1,
				SUBDED2,
				SUBDED3,
				SUBDED4,
				SUBDED5,
				SUBDED6,
				SUBDED7,
				SUBDED8,
				SUBDED9,
				SUBDED10,
				SUBDED11,
				SUBDED12,
				SUBDED13,
				SUBDED14,
				SUBDED15,
				SUBDED16,
				SUBDED17,
				MIN_QUOTED_PREMIUM,

				-- Added for OB EDW2 RMG 27/09/2023
				PLCY_LIMIT ,
				PLCY_CURR_CD ,
				PLCY_EXCESS ,
				PLCY_EXPOSURE ,
				PLCY_DEDUCTIBLE ,
				PLCY_LIMIT_EXCH_RATE ,
				PLCY_LIMIT_USD ,
				PLCY_EXCESS_USD ,
				PLCY_EXPOSURE_USD ,
				PLCY_DEDUCTIBLE_USD ,
				LLOYDS_LEADER1_CD ,
				LLOYDS_LEADER1_DESC ,
				LLOYDS_LEADER2_CD ,
				LLOYDS_LEADER2_DESC ,
				-- END Added for OB EDW2 RMG 27/09/2023

				PROOF_ISSUANCE_DATE,
				ISSUANCE_DATE,
				MIDTERM_ISSUANCE_DATE,
				ISSUE_COMMENT,
				SUBJECTIVITY_ALL_COMPLETE,
				EMAIL_DATE_BROKER,
				NOTES_DUE_DATE,
				NOTES_COMPLETED_SENT_DATE,
				ACCOUNTCOORDINATOR,
				SUBJECTIVITIES_FOLLOWUP_DATE,
				SUBENROLLEESNO,
				EXP_DATE_GEN_WARRANTIES,
				SHARP_ACCOUNT,
				SUBQUOTASHARE,
				SUBLAYERPCT,
				AUDITABLE_POLICY,
				RPG_ACCOUNT,
				NEW_BUSINESS_RUNOFF,
				SUBCANCELLATIONDATE,
				CATEGORY_ONTARIO,
				INDUSTRY_CLASS_ONTARIO,
				INDUSTRY_CLASS_CODE_ONTARIO,
				INDUSTRY_STD_EXP_TYPE_ONTARIO,
				EXPOSURE_UNITS_ONTARIO,
				STACKED,
				STACKED_OVER_SUBID,
				MIN_EARN,
				MIN_EARN_PCT,
				HAZARDGROUP,
				INDUSTRYCLASS,
				EARN_FULLY_AT_INCEPTION,
				SUBLIMIT45,
				SUBLIMIT46,
				SUBLIMIT47,
				SUBLIMIT48,
				SUBLIMIT49,
				SUBLIMIT50,
				SUBLIMIT51,
				SUBLIMIT52,
				SUBLIMIT53,
				SUBLIMIT54,
				SUBLIMIT55,
				SUBLIMIT56,
				SUBLIMIT57,
				SUBLIMIT58,
				SUBLIMIT59,
				SUBLIMIT60,
				SUBLIMIT61,
				SUBLIMIT62,
				SUBLIMIT63,
				SUBLIMIT64,
				SUBLIMIT65,
				SUBLIMIT66,
				SUBLIMIT67,
				SUBLIMIT68,
				SUBLIMIT69,
				SUBLIMIT70,
				SUBLIMIT71,
				SUBLIMIT72,
				SUBLIMIT73,
				SUBLIMIT74,
				SUBLIMIT75,
				SUBLIMIT76,
				SUBLIMIT77,
				SUBLIMIT78,
				SUBLIMIT79,
				SUBLIMIT80,
				SUBLIMIT81,
				SUBLIMIT82,
				SUBLIMIT83,
				SUBLIMIT84,
				SUBLIMIT85,
				SUBLIMIT86,
				SUBLIMIT87,
				SUBLIMIT88,
				SUBLIMIT89,
				SUBDED21,
				SUBDED22,
				SUBDED23,
				SUBDED24,
				SUBDED25,
				SUBDED26,
				SUBDED27,
				SUBDED28,
				SUBDED29,
				SUBDED30,
				SUBDED31,
				SUBDED32,
				SUBDED33,
				SUBDED34,
				SUBDED35,
				SUBDED36,
				SUBDED37,
				SUBDED38,
				SUBDED39,
				SUBDED40,
				SUBDED41,
				SUBDED42,
				SUBDED43,
				SUBDED44,
				SUBDED45,
				SUBDED46,
				SUBDED47,
				SUBDED48,
				NON_RENEWABLE_INDICATOR,
				STOP_LOSS_INDICATOR,
				CEDENT_CARRIER,
				SUBCREATEDBY,
				DR_PLCY_NBR,
				DR_SUBRETRODATE,
				SUBPRIORPOLICYNO,
				CANCELLATION_METHOD,
				WORKPLACE_HOTLINE,
				FULL_SRVC_OR_CONTENT_ONLY,
				ACC_NAME,
				ACC_REGION,
				ACC_BRANCH_OFFICE,
				ACC_UNDERWRITER,
				ACC_STATUS,
				ACC_ULTIMATE_DISPOSITION,
				SUBDED49,
				SUBDED50,
				SUBDED51,
				SUBDED52,
				SUBDED53,
				SUBDED54,
				SUBDED55,
				SUBDED56,
				SUBDED57,
				SUBDED58,
				SUBDED59,
				SUBDED60,
				TRIA_ACCEPTED,
				ISO_CLASS_CODE,
				ISO_EXPOSURE_BASE_TYPE,
				EXPOSURE_UNITS_GENERAL_LIABILITY,
				EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
				EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
				EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
				EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
				EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
				EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
				EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
				EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
				EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
				EXPOSURE_UNITS_PRIVATE_PASS,
				EXPOSURE_UNITS_BUS,
				EXPOSURE_UNITS_AMBULANCE,
				EXPOSURE_UNITS_POLICE,
				EXPOSURE_UNITS_TOTAL_UNITS,
				WAGE_AND_HOUR_COVERAGE,
				WAGE_AND_HOUR_SUBLIMIT,
				WAGE_AND_HOUR_RETENTION,
				WAGE_AND_HOUR_START_DATE,
				WAGE_AND_HOUR_TRAINING_COMPLETE,
				WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
				STACKED_OVER_PLCY_NBR,
				DEREG_Flag,
				DatePolicyDocsIssued,
				DatePolicyDocsReceivedFromBroker,
				IPO_INDICATOR,
				GPL_INDICATOR,
				LARGE_DEDUCTIBLE_PROGRAM,
				SIR_DEDUCTIBLE_GUARANTEEDCOST,
				NumLawyers,
				IMBR_CONSTRUCTION_TYPE,
				IMCOP_CONSTRUCTION_TYPE,
				IMWLL_CONSTRUCTION_TYPE,
				IMBR_PROTECTION_CLASS,
				IMCOP_PROTECTION_CLASS,
				IMWLL_PROTECTION_CLASS,
				SUBSIC, 
				SUBAUDITFREQUENCY,
				SUBPREMAUDITAPPDATE,
				SUBPREMAUDITBROKERDATE,
				NumEmployees,
		        SURPLUS_LINES_HOME_STATE,
		        SURPLUS_LINES_ENTITY,
		        SURPLUS_LINES_NPN,
				IPO_DESPAC_SPAC_REVERSE_MERGER

            FROM(MERGE cognos.att_plcy CM
                USING
            (
                SELECT be_id,
                    BE_CD,
                    BE_NAME,
                    MSTR_PLCY_CD,
                    PLCY_ENDRSMNT_NUM,
                    PLCY_NBR,
                    PLCY_RENEW_OF,
                    LAST_UPDT_DT,
                    AWAC_PCT_SHARE,
                    COMM_P_1,
                    INCEPT__1,
                    EXP__1,
                    WRTTN_DT,
                    PLCY_ADMITTED_FLAG,
                    RECVD_DT,
                    BOUND_DT,
                    QUOTE_DT,
                    PENDLIT_DT,
                    ICP,
                    ICP_FLAG,
                    US_BUSINESS_TYPE,
                    US_BUSINESS_TYPE_FLAG,
                    UW__1,
                    ADR_LEVEL,
                    PGM_POL_REVENUE,
                    PGM_,
                    PGM_SECONDARY_CODE,
                    POL_COUNT_TYPE,
                    POL_COUNT_NUMBER,
                    POLICY_SOURCE,
                    POLICY_SUBPRODUCT,
                    PGM_PROGRAM_MANAGER,
                    DR,
                    DR_PUBLICFLAG,
                    DR_REINSURANCEONLY,
                    DR_SUBDEFENSEIVO,
                    DR_SOURCE,
                    DR_SUBPROGRAM,
                    DR_TYPEOFORG,
                    DR_TYPEOFORGID,
                    DR_SIDEADIC,
                    DR_ASPN,
                    DR_CORECRAFT,
                    DR_GOALGROUP,
                    DR_PLANGROUP,
                    DR_LINEOFBUSINESS,
                    DR_LEADGROUP,
                    DR_STATUSCOMMENTS,
                    DR_SUBMISSIONID,
                    SIF_OIF,
                    hash_value,
					MaintenancePeriod,
					TestingPeriod,
                    source_key,
					renewal_count,
					ACTUARIAL_LOB,
					DRSubAWProductLine,
					GENIUSEXPIRINGPOLICYNUM,
					POLICY_HAS_SUBJECTIVITIES,
					SUBMARKETCAP,
					SUBTOTALASSETS,
					SUBTOTALREVENUE,
					SUBNYFTZCLASS,
					SUBNYFTZCODE,
					SURPLUS_LINES_CONTACT_NAME,
					SURPLUS_LINES_AGENCY_NAME,
					SURPLUS_LINES_ADDRESS_1,
					SURPLUS_LINES_ADDRESS_2,
					SURPLUS_LINES_CITY,
					SURPLUS_LINES_STATE,
					SURPLUS_LINES_ZIP_CODE,
					SURPLUS_LINES_LICENSE_NUMBER,
					SURPLUS_LINES_NJ_TRX_NUMBER,
					SURPLUS_LINES_NH_EMP_ID_NUMBER,
					CONSTRUCTION,
					SUBTREATYALLOC,
					SUBLIMIT37,
					SUBLIMIT38,
					SUBLIMIT39,
					SUBLIMIT40,
					SUBLIMIT41,
					SUBLIMIT42,
					SUBLIMIT43,
					SUBLIMIT44,
					SUBDED18,
					SUBDED19,
					SUBDED20,
					FACULTATIVE_REINSURANCE,
					FACULTATIVE_REINSURANCE2,
					SUBPRODUCTIONSEGMENTID,
					SUBPRODUCTIONSEGMENTDESC,
					REINSDESIGNATIONCODE1,
					REINSDESIGNATIONCODE2,
					SUBLIMIT1,
					SUBLIMIT2,
					SUBLIMIT3,
					SUBLIMIT4,
					SUBLIMIT5,
					SUBLIMIT6,
					SUBLIMIT7,
					SUBLIMIT8,
					SUBLIMIT9,
					SUBLIMIT10,
					SUBLIMIT11,
					SUBLIMIT12,
					SUBLIMIT13,
					SUBLIMIT14,
					SUBLIMIT15,
					SUBLIMIT16,
					SUBLIMIT17,
					SUBLIMIT18,
					SUBLIMIT19,
					SUBLIMIT20,
					SUBLIMIT21,
					SUBLIMIT22,
					SUBLIMIT23,
					SUBLIMIT24,
					SUBLIMIT25,
					SUBLIMIT26,
					SUBLIMIT27,
					SUBLIMIT28,
					SUBLIMIT29,
					SUBLIMIT30,
					SUBLIMIT31,
					SUBLIMIT32,
					SUBLIMIT33,
					SUBLIMIT34,
					SUBLIMIT35,
					SUBLIMIT36,
					SUBDED1,
					SUBDED2,
					SUBDED3,
					SUBDED4,
					SUBDED5,
					SUBDED6,
					SUBDED7,
					SUBDED8,
					SUBDED9,
					SUBDED10,
					SUBDED11,
					SUBDED12,
					SUBDED13,
					SUBDED14,
					SUBDED15,
					SUBDED16,
					SUBDED17,
					MIN_QUOTED_PREMIUM,

					-- Added for OB EDW2 RMG 27/09/2023
					PLCY_LIMIT ,
					PLCY_CURR_CD ,
					PLCY_EXCESS ,
					PLCY_EXPOSURE ,
					PLCY_DEDUCTIBLE ,
					PLCY_LIMIT_EXCH_RATE ,
					PLCY_LIMIT_USD ,
					PLCY_EXCESS_USD ,
					PLCY_EXPOSURE_USD ,
					PLCY_DEDUCTIBLE_USD ,
					LLOYDS_LEADER1_CD ,
					LLOYDS_LEADER1_DESC ,
					LLOYDS_LEADER2_CD ,
					LLOYDS_LEADER2_DESC ,
					-- END Added for OB EDW2 RMG 27/09/2023

					PROOF_ISSUANCE_DATE,
					ISSUANCE_DATE,
					MIDTERM_ISSUANCE_DATE,
					ISSUE_COMMENT,
					SUBJECTIVITY_ALL_COMPLETE,
					EMAIL_DATE_BROKER,
					NOTES_DUE_DATE,
					NOTES_COMPLETED_SENT_DATE,
					ACCOUNTCOORDINATOR,
					SUBJECTIVITIES_FOLLOWUP_DATE,
					SUBENROLLEESNO,
					EXP_DATE_GEN_WARRANTIES,
					SHARP_ACCOUNT,
					SUBQUOTASHARE,
					SUBLAYERPCT,
					AUDITABLE_POLICY,
					RPG_ACCOUNT,
					NEW_BUSINESS_RUNOFF,
					SUBCANCELLATIONDATE,
					CATEGORY_ONTARIO,
					INDUSTRY_CLASS_ONTARIO,
					INDUSTRY_CLASS_CODE_ONTARIO,
					INDUSTRY_STD_EXP_TYPE_ONTARIO,
					EXPOSURE_UNITS_ONTARIO,
					STACKED,
					STACKED_OVER_SUBID,
					MIN_EARN,
					MIN_EARN_PCT,
					HAZARDGROUP,
					INDUSTRYCLASS,
					EARN_FULLY_AT_INCEPTION,
					SUBLIMIT45,
					SUBLIMIT46,
					SUBLIMIT47,
					SUBLIMIT48,
					SUBLIMIT49,
					SUBLIMIT50,
					SUBLIMIT51,
					SUBLIMIT52,
					SUBLIMIT53,
					SUBLIMIT54,
					SUBLIMIT55,
					SUBLIMIT56,
					SUBLIMIT57,
					SUBLIMIT58,
					SUBLIMIT59,
					SUBLIMIT60,
					SUBLIMIT61,
					SUBLIMIT62,
					SUBLIMIT63,
					SUBLIMIT64,
					SUBLIMIT65,
					SUBLIMIT66,
					SUBLIMIT67,
					SUBLIMIT68,
					SUBLIMIT69,
					SUBLIMIT70,
					SUBLIMIT71,
					SUBLIMIT72,
					SUBLIMIT73,
					SUBLIMIT74,
					SUBLIMIT75,
					SUBLIMIT76,
					SUBLIMIT77,
					SUBLIMIT78,
					SUBLIMIT79,
					SUBLIMIT80,
					SUBLIMIT81,
					SUBLIMIT82,
					SUBLIMIT83,
					SUBLIMIT84,
					SUBLIMIT85,
					SUBLIMIT86,
					SUBLIMIT87,
					SUBLIMIT88,
					SUBLIMIT89,
					SUBDED21,
					SUBDED22,
					SUBDED23,
					SUBDED24,
					SUBDED25,
					SUBDED26,
					SUBDED27,
					SUBDED28,
					SUBDED29,
					SUBDED30,
					SUBDED31,
					SUBDED32,
					SUBDED33,
					SUBDED34,
					SUBDED35,
					SUBDED36,
					SUBDED37,
					SUBDED38,
					SUBDED39,
					SUBDED40,
					SUBDED41,
					SUBDED42,
					SUBDED43,
					SUBDED44,
					SUBDED45,
					SUBDED46,
					SUBDED47,
					SUBDED48,
					NON_RENEWABLE_INDICATOR,
					STOP_LOSS_INDICATOR,
					CEDENT_CARRIER,
					SUBCREATEDBY,
					DR_PLCY_NBR,
					DR_SUBRETRODATE,
					SUBPRIORPOLICYNO,
					CANCELLATION_METHOD,
					WORKPLACE_HOTLINE,
					FULL_SRVC_OR_CONTENT_ONLY,
					ACC_NAME,
					ACC_REGION,
					ACC_BRANCH_OFFICE,
					ACC_UNDERWRITER,
					ACC_STATUS,
					ACC_ULTIMATE_DISPOSITION,
					SUBDED49,
					SUBDED50,
					SUBDED51,
					SUBDED52,
					SUBDED53,
					SUBDED54,
					SUBDED55,
					SUBDED56,
					SUBDED57,
					SUBDED58,
					SUBDED59,
					SUBDED60,
					TRIA_ACCEPTED,
					ISO_CLASS_CODE,
					ISO_EXPOSURE_BASE_TYPE,
					EXPOSURE_UNITS_GENERAL_LIABILITY,
					EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
					EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
					EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
					EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
					EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
					EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
					EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
					EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
					EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
					EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
					EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
					EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
					EXPOSURE_UNITS_PRIVATE_PASS,
					EXPOSURE_UNITS_BUS,
					EXPOSURE_UNITS_AMBULANCE,
					EXPOSURE_UNITS_POLICE,
					EXPOSURE_UNITS_TOTAL_UNITS,
					WAGE_AND_HOUR_COVERAGE,
					WAGE_AND_HOUR_SUBLIMIT,
					WAGE_AND_HOUR_RETENTION,
					WAGE_AND_HOUR_START_DATE,
					WAGE_AND_HOUR_TRAINING_COMPLETE,
					WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
					STACKED_OVER_PLCY_NBR,
					DEREG_Flag,
					DatePolicyDocsIssued,
					DatePolicyDocsReceivedFromBroker,
					IPO_INDICATOR,
					GPL_INDICATOR,
					LARGE_DEDUCTIBLE_PROGRAM,
					SIR_DEDUCTIBLE_GUARANTEEDCOST,
					NumLawyers,
					IMBR_CONSTRUCTION_TYPE,
					IMCOP_CONSTRUCTION_TYPE,
					IMWLL_CONSTRUCTION_TYPE,
					IMBR_PROTECTION_CLASS,
					IMCOP_PROTECTION_CLASS,
					IMWLL_PROTECTION_CLASS,
					SUBSIC, 
					SUBAUDITFREQUENCY,
					SUBPREMAUDITAPPDATE,
					SUBPREMAUDITBROKERDATE,
					NumEmployees,
		            SURPLUS_LINES_HOME_STATE,
		            SURPLUS_LINES_ENTITY,
		            SURPLUS_LINES_NPN,
					IPO_DESPAC_SPAC_REVERSE_MERGER
                FROM AW_STG.cognos.stage_att_PLCY
				WHERE be_cd IS NOT null
            ) CS
                ON
                (
                    CM.plcy_cd = CS.BE_CD
                    AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        plcy_cd,
                        be_name,
                        mstr_plcy_cd,
                        plcy_endrsmnt_num,
                        plcy_nbr,
                        plcy_renew_of,
                        last_updt_dt,
                        awac_pct_share,
                        comm_p_1,
                        incept__1,
                        exp__1,
                        wrttn_dt,
                        plcy_admitted_flag,
                        recvd_dt,
                        bound_dt,
                        quote_dt,
                        pendlit_dt,
                        icp,
                        icp_flag,
                        us_business_type,
                        us_business_type_flag,
                        uw__1,
                        adr_level,
                        pgm_pol_revenue,
                        pgm_,
                        pgm_secondary_code,
                        pol_count_type,
                        pol_count_number,
                        policy_source,
                        policy_subproduct,
                        pgm_program_manager,
                        dr,
                        dr_publicflag,
                        dr_reinsuranceonly,
                        dr_subdefenseivo,
                        dr_source,
                        dr_subprogram,
                        dr_typeoforg,
                        dr_typeoforgid,
                        dr_sideadic,
                        dr_aspn,
                        dr_corecraft,
                        dr_goalgroup,
                        dr_plangroup,
                        dr_lineofbusiness,
                        dr_leadgroup,
                        dr_statuscomments,
                        dr_submissionid,
                        SIF_OIF,
                        insert_batch_key,
                        hash_value,
						MaintenancePeriod,
						TestingPeriod,
                        source_key,
						renewal_count,
						ACTUARIAL_LOB,
						DRSubAWProductLine,
						GENIUSEXPIRINGPOLICYNUM,
						POLICY_HAS_SUBJECTIVITIES,
						SUBMARKETCAP,
						SUBTOTALASSETS,
						SUBTOTALREVENUE,
						SUBNYFTZCLASS,
						SUBNYFTZCODE,
						SURPLUS_LINES_CONTACT_NAME,
						SURPLUS_LINES_AGENCY_NAME,
						SURPLUS_LINES_ADDRESS_1,
						SURPLUS_LINES_ADDRESS_2,
						SURPLUS_LINES_CITY,
						SURPLUS_LINES_STATE,
						SURPLUS_LINES_ZIP_CODE,
						SURPLUS_LINES_LICENSE_NUMBER,
						SURPLUS_LINES_NJ_TRX_NUMBER,
						SURPLUS_LINES_NH_EMP_ID_NUMBER,
						CONSTRUCTION,
						SUBTREATYALLOC,
						SUBLIMIT37,
						SUBLIMIT38,
						SUBLIMIT39,
						SUBLIMIT40,
						SUBLIMIT41,
						SUBLIMIT42,
						SUBLIMIT43,
						SUBLIMIT44,
						SUBDED18,
						SUBDED19,
						SUBDED20,
						FACULTATIVE_REINSURANCE,
						FACULTATIVE_REINSURANCE2,
						SUBPRODUCTIONSEGMENTID,
						SUBPRODUCTIONSEGMENTDESC,
						REINSDESIGNATIONCODE1,
						REINSDESIGNATIONCODE2,
						SUBLIMIT1,
						SUBLIMIT2,
						SUBLIMIT3,
						SUBLIMIT4,
						SUBLIMIT5,
						SUBLIMIT6,
						SUBLIMIT7,
						SUBLIMIT8,
						SUBLIMIT9,
						SUBLIMIT10,
						SUBLIMIT11,
						SUBLIMIT12,
						SUBLIMIT13,
						SUBLIMIT14,
						SUBLIMIT15,
						SUBLIMIT16,
						SUBLIMIT17,
						SUBLIMIT18,
						SUBLIMIT19,
						SUBLIMIT20,
						SUBLIMIT21,
						SUBLIMIT22,
						SUBLIMIT23,
						SUBLIMIT24,
						SUBLIMIT25,
						SUBLIMIT26,
						SUBLIMIT27,
						SUBLIMIT28,
						SUBLIMIT29,
						SUBLIMIT30,
						SUBLIMIT31,
						SUBLIMIT32,
						SUBLIMIT33,
						SUBLIMIT34,
						SUBLIMIT35,
						SUBLIMIT36,
						SUBDED1,
						SUBDED2,
						SUBDED3,
						SUBDED4,
						SUBDED5,
						SUBDED6,
						SUBDED7,
						SUBDED8,
						SUBDED9,
						SUBDED10,
						SUBDED11,
						SUBDED12,
						SUBDED13,
						SUBDED14,
						SUBDED15,
						SUBDED16,
						SUBDED17,
						MIN_QUOTED_PREMIUM,

						-- Added for OB EDW2 RMG 27/09/2023
						PLCY_LIMIT ,
						PLCY_CURR_CD ,
						PLCY_EXCESS ,
						PLCY_EXPOSURE ,
						PLCY_DEDUCTIBLE ,
						PLCY_LIMIT_EXCH_RATE ,
						PLCY_LIMIT_USD ,
						PLCY_EXCESS_USD ,
						PLCY_EXPOSURE_USD ,
						PLCY_DEDUCTIBLE_USD ,
						LLOYDS_LEADER1_CD ,
						LLOYDS_LEADER1_DESC ,
						LLOYDS_LEADER2_CD ,
						LLOYDS_LEADER2_DESC ,
						-- END Added for OB EDW2 RMG 27/09/2023

						PROOF_ISSUANCE_DATE,
						ISSUANCE_DATE,
						MIDTERM_ISSUANCE_DATE,
						ISSUE_COMMENT,
						SUBJECTIVITY_ALL_COMPLETE,
						EMAIL_DATE_BROKER,
						NOTES_DUE_DATE,
						NOTES_COMPLETED_SENT_DATE,
						ACCOUNTCOORDINATOR,
						SUBJECTIVITIES_FOLLOWUP_DATE,
						SUBENROLLEESNO,
						EXP_DATE_GEN_WARRANTIES,
						SHARP_ACCOUNT,
						SUBQUOTASHARE,
						SUBLAYERPCT,
						AUDITABLE_POLICY,
						RPG_ACCOUNT,
						NEW_BUSINESS_RUNOFF,
						SUBCANCELLATIONDATE,
						CATEGORY_ONTARIO,
						INDUSTRY_CLASS_ONTARIO,
						INDUSTRY_CLASS_CODE_ONTARIO,
						INDUSTRY_STD_EXP_TYPE_ONTARIO,
						EXPOSURE_UNITS_ONTARIO,
						STACKED,
						STACKED_OVER_SUBID,
						MIN_EARN,
						MIN_EARN_PCT,
						HAZARDGROUP,
						INDUSTRYCLASS,
						EARN_FULLY_AT_INCEPTION,
						SUBLIMIT45,
						SUBLIMIT46,
						SUBLIMIT47,
						SUBLIMIT48,
						SUBLIMIT49,
						SUBLIMIT50,
						SUBLIMIT51,
						SUBLIMIT52,
						SUBLIMIT53,
						SUBLIMIT54,
						SUBLIMIT55,
						SUBLIMIT56,
						SUBLIMIT57,
						SUBLIMIT58,
						SUBLIMIT59,
						SUBLIMIT60,
						SUBLIMIT61,
						SUBLIMIT62,
						SUBLIMIT63,
						SUBLIMIT64,
						SUBLIMIT65,
						SUBLIMIT66,
						SUBLIMIT67,
						SUBLIMIT68,
						SUBLIMIT69,
						SUBLIMIT70,
						SUBLIMIT71,
						SUBLIMIT72,
						SUBLIMIT73,
						SUBLIMIT74,
						SUBLIMIT75,
						SUBLIMIT76,
						SUBLIMIT77,
						SUBLIMIT78,
						SUBLIMIT79,
						SUBLIMIT80,
						SUBLIMIT81,
						SUBLIMIT82,
						SUBLIMIT83,
						SUBLIMIT84,
						SUBLIMIT85,
						SUBLIMIT86,
						SUBLIMIT87,
						SUBLIMIT88,
						SUBLIMIT89,
						SUBDED21,
						SUBDED22,
						SUBDED23,
						SUBDED24,
						SUBDED25,
						SUBDED26,
						SUBDED27,
						SUBDED28,
						SUBDED29,
						SUBDED30,
						SUBDED31,
						SUBDED32,
						SUBDED33,
						SUBDED34,
						SUBDED35,
						SUBDED36,
						SUBDED37,
						SUBDED38,
						SUBDED39,
						SUBDED40,
						SUBDED41,
						SUBDED42,
						SUBDED43,
						SUBDED44,
						SUBDED45,
						SUBDED46,
						SUBDED47,
						SUBDED48,
						NON_RENEWABLE_INDICATOR,
						STOP_LOSS_INDICATOR,
						CEDENT_CARRIER,
						SUBCREATEDBY,
						DR_PLCY_NBR,
						DR_SUBRETRODATE,
						SUBPRIORPOLICYNO,
						CANCELLATION_METHOD,
						WORKPLACE_HOTLINE,
						FULL_SRVC_OR_CONTENT_ONLY,
						ACC_NAME,
						ACC_REGION,
						ACC_BRANCH_OFFICE,
						ACC_UNDERWRITER,
						ACC_STATUS,
						ACC_ULTIMATE_DISPOSITION,
						SUBDED49,
						SUBDED50,
						SUBDED51,
						SUBDED52,
						SUBDED53,
						SUBDED54,
						SUBDED55,
						SUBDED56,
						SUBDED57,
						SUBDED58,
						SUBDED59,
						SUBDED60,
						TRIA_ACCEPTED,
						ISO_CLASS_CODE,
						ISO_EXPOSURE_BASE_TYPE,
						EXPOSURE_UNITS_GENERAL_LIABILITY,
						EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
						EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
						EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
						EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
						EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
						EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
						EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
						EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
						EXPOSURE_UNITS_PRIVATE_PASS,
						EXPOSURE_UNITS_BUS,
						EXPOSURE_UNITS_AMBULANCE,
						EXPOSURE_UNITS_POLICE,
						EXPOSURE_UNITS_TOTAL_UNITS,
						WAGE_AND_HOUR_COVERAGE,
						WAGE_AND_HOUR_SUBLIMIT,
						WAGE_AND_HOUR_RETENTION,
						WAGE_AND_HOUR_START_DATE,
						WAGE_AND_HOUR_TRAINING_COMPLETE,
						WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
						STACKED_OVER_PLCY_NBR,
						DEREG_Flag,
						DatePolicyDocsIssued,
						DatePolicyDocsReceivedFromBroker,
						IPO_INDICATOR,
						GPL_INDICATOR,
						LARGE_DEDUCTIBLE_PROGRAM,
						SIR_DEDUCTIBLE_GUARANTEEDCOST,
						NumLawyers,
						IMBR_CONSTRUCTION_TYPE,
						IMCOP_CONSTRUCTION_TYPE,
						IMWLL_CONSTRUCTION_TYPE,
						IMBR_PROTECTION_CLASS,
						IMCOP_PROTECTION_CLASS,
						IMWLL_PROTECTION_CLASS,
						SUBSIC, 
						SUBAUDITFREQUENCY,
						SUBPREMAUDITAPPDATE,
						SUBPREMAUDITBROKERDATE,
						NumEmployees,
		                SURPLUS_LINES_HOME_STATE,
		                SURPLUS_LINES_ENTITY,
		                SURPLUS_LINES_NPN,
						IPO_DESPAC_SPAC_REVERSE_MERGER
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.BE_CD,
                        CS.BE_NAME,
                        CS.MSTR_PLCY_CD,
                        CS.PLCY_ENDRSMNT_NUM,
                        CS.PLCY_NBR,
                        CS.PLCY_RENEW_OF,
                        CS.LAST_UPDT_DT,
                        CS.AWAC_PCT_SHARE,
                        CS.COMM_P_1,
                        CS.INCEPT__1,
                        CS.EXP__1,
                        CS.WRTTN_DT,
                        CS.PLCY_ADMITTED_FLAG,
                        CS.RECVD_DT,
                        CS.BOUND_DT,
                        CS.QUOTE_DT,
                        CS.PENDLIT_DT,
                        CS.ICP,
                        CS.ICP_FLAG,
                        CS.US_BUSINESS_TYPE,
                        CS.US_BUSINESS_TYPE_FLAG,
                        CS.UW__1,
                        CS.ADR_LEVEL,
                        CS.PGM_POL_REVENUE,
                        CS.PGM_,
                        CS.PGM_SECONDARY_CODE,
                        CS.POL_COUNT_TYPE,
                        CS.POL_COUNT_NUMBER,
                        CS.POLICY_SOURCE,
                        CS.POLICY_SUBPRODUCT,
                        CS.PGM_PROGRAM_MANAGER,
                        CS.DR,
                        CS.DR_PUBLICFLAG,
                        CS.DR_REINSURANCEONLY,
                        CS.DR_SUBDEFENSEIVO,
                        CS.DR_SOURCE,
                        CS.DR_SUBPROGRAM,
                        CS.DR_TYPEOFORG,
                        CS.DR_TYPEOFORGID,
                        CS.DR_SIDEADIC,
                        CS.DR_ASPN,
                        CS.DR_CORECRAFT,
                        CS.DR_GOALGROUP,
                        CS.DR_PLANGROUP,
                        CS.DR_LINEOFBUSINESS,
                        CS.DR_LEADGROUP,
                        CS.DR_STATUSCOMMENTS,
                        CS.DR_SUBMISSIONID,
                        CS.SIF_OIF,
                        @v_batch_key,
                        CS.hash_value,
						CS.MaintenancePeriod,
						CS.TestingPeriod,
                        CS.source_key,
                        CS.renewal_count,
                        CS.ACTUARIAL_LOB,
                        CS.DRSubAWProductLine,
                        CS.GENIUSEXPIRINGPOLICYNUM,
                        CS.POLICY_HAS_SUBJECTIVITIES,
                        CS.SUBMARKETCAP,
                        CS.SUBTOTALASSETS,
                        CS.SUBTOTALREVENUE,
                        CS.SUBNYFTZCLASS,
                        CS.SUBNYFTZCODE,
                        CS.SURPLUS_LINES_CONTACT_NAME,
                        CS.SURPLUS_LINES_AGENCY_NAME,
                        CS.SURPLUS_LINES_ADDRESS_1,
                        CS.SURPLUS_LINES_ADDRESS_2,
                        CS.SURPLUS_LINES_CITY,
                        CS.SURPLUS_LINES_STATE,
                        CS.SURPLUS_LINES_ZIP_CODE,
                        CS.SURPLUS_LINES_LICENSE_NUMBER,
                        CS.SURPLUS_LINES_NJ_TRX_NUMBER,
                        CS.SURPLUS_LINES_NH_EMP_ID_NUMBER,
                        CS.CONSTRUCTION,
                        CS.SUBTREATYALLOC,
                        CS.SUBLIMIT37,
                        CS.SUBLIMIT38,
                        CS.SUBLIMIT39,
                        CS.SUBLIMIT40,
                        CS.SUBLIMIT41,
                        CS.SUBLIMIT42,
                        CS.SUBLIMIT43,
                        CS.SUBLIMIT44,
                        CS.SUBDED18,
                        CS.SUBDED19,
                        CS.SUBDED20,
                        CS.FACULTATIVE_REINSURANCE,
                        CS.FACULTATIVE_REINSURANCE2,
                        CS.SUBPRODUCTIONSEGMENTID,
                        CS.SUBPRODUCTIONSEGMENTDESC,
                        CS.REINSDESIGNATIONCODE1,
                        CS.REINSDESIGNATIONCODE2,
                        CS.SUBLIMIT1,
                        CS.SUBLIMIT2,
                        CS.SUBLIMIT3,
                        CS.SUBLIMIT4,
                        CS.SUBLIMIT5,
                        CS.SUBLIMIT6,
                        CS.SUBLIMIT7,
                        CS.SUBLIMIT8,
                        CS.SUBLIMIT9,
                        CS.SUBLIMIT10,
                        CS.SUBLIMIT11,
                        CS.SUBLIMIT12,
                        CS.SUBLIMIT13,
                        CS.SUBLIMIT14,
                        CS.SUBLIMIT15,
                        CS.SUBLIMIT16,
                        CS.SUBLIMIT17,
                        CS.SUBLIMIT18,
                        CS.SUBLIMIT19,
                        CS.SUBLIMIT20,
                        CS.SUBLIMIT21,
                        CS.SUBLIMIT22,
                        CS.SUBLIMIT23,
                        CS.SUBLIMIT24,
                        CS.SUBLIMIT25,
                        CS.SUBLIMIT26,
                        CS.SUBLIMIT27,
                        CS.SUBLIMIT28,
                        CS.SUBLIMIT29,
                        CS.SUBLIMIT30,
                        CS.SUBLIMIT31,
                        CS.SUBLIMIT32,
                        CS.SUBLIMIT33,
                        CS.SUBLIMIT34,
                        CS.SUBLIMIT35,
                        CS.SUBLIMIT36,
                        CS.SUBDED1,
                        CS.SUBDED2,
                        CS.SUBDED3,
                        CS.SUBDED4,
                        CS.SUBDED5,
                        CS.SUBDED6,
                        CS.SUBDED7,
                        CS.SUBDED8,
                        CS.SUBDED9,
                        CS.SUBDED10,
                        CS.SUBDED11,
                        CS.SUBDED12,
                        CS.SUBDED13,
                        CS.SUBDED14,
                        CS.SUBDED15,
                        CS.SUBDED16,
                        CS.SUBDED17,
                        CS.MIN_QUOTED_PREMIUM,

						-- Added for OB EDW2 RMG 27/09/2023
						CS.PLCY_LIMIT ,
						CS.PLCY_CURR_CD ,
						CS.PLCY_EXCESS ,
						CS.PLCY_EXPOSURE ,
						CS.PLCY_DEDUCTIBLE ,
						CS.PLCY_LIMIT_EXCH_RATE ,
						CS.PLCY_LIMIT_USD ,
						CS.PLCY_EXCESS_USD ,
						CS.PLCY_EXPOSURE_USD ,
						CS.PLCY_DEDUCTIBLE_USD ,
						CS.LLOYDS_LEADER1_CD ,
						CS.LLOYDS_LEADER1_DESC ,
						CS.LLOYDS_LEADER2_CD ,
						CS.LLOYDS_LEADER2_DESC ,
						-- END Added for OB EDW2 RMG 27/09/2023

                        CS.PROOF_ISSUANCE_DATE,
                        CS.ISSUANCE_DATE,
                        CS.MIDTERM_ISSUANCE_DATE,
                        CS.ISSUE_COMMENT,
                        CS.SUBJECTIVITY_ALL_COMPLETE,
                        CS.EMAIL_DATE_BROKER,
                        CS.NOTES_DUE_DATE,
                        CS.NOTES_COMPLETED_SENT_DATE,
                        CS.ACCOUNTCOORDINATOR,
                        CS.SUBJECTIVITIES_FOLLOWUP_DATE,
                        CS.SUBENROLLEESNO,
                        CS.EXP_DATE_GEN_WARRANTIES,
                        CS.SHARP_ACCOUNT,
                        CS.SUBQUOTASHARE,
                        CS.SUBLAYERPCT,
                        CS.AUDITABLE_POLICY,
                        CS.RPG_ACCOUNT,
                        CS.NEW_BUSINESS_RUNOFF,
                        CS.SUBCANCELLATIONDATE,
                        CS.CATEGORY_ONTARIO,
                        CS.INDUSTRY_CLASS_ONTARIO,
                        CS.INDUSTRY_CLASS_CODE_ONTARIO,
                        CS.INDUSTRY_STD_EXP_TYPE_ONTARIO,
                        CS.EXPOSURE_UNITS_ONTARIO,
                        CS.STACKED,
                        CS.STACKED_OVER_SUBID,
                        CS.MIN_EARN,
                        CS.MIN_EARN_PCT,
                        CS.HAZARDGROUP,
                        CS.INDUSTRYCLASS,
                        CS.EARN_FULLY_AT_INCEPTION,
                        CS.SUBLIMIT45,
                        CS.SUBLIMIT46,
                        CS.SUBLIMIT47,
                        CS.SUBLIMIT48,
                        CS.SUBLIMIT49,
                        CS.SUBLIMIT50,
                        CS.SUBLIMIT51,
                        CS.SUBLIMIT52,
                        CS.SUBLIMIT53,
                        CS.SUBLIMIT54,
                        CS.SUBLIMIT55,
                        CS.SUBLIMIT56,
                        CS.SUBLIMIT57,
                        CS.SUBLIMIT58,
                        CS.SUBLIMIT59,
                        CS.SUBLIMIT60,
                        CS.SUBLIMIT61,
                        CS.SUBLIMIT62,
                        CS.SUBLIMIT63,
                        CS.SUBLIMIT64,
                        CS.SUBLIMIT65,
                        CS.SUBLIMIT66,
                        CS.SUBLIMIT67,
                        CS.SUBLIMIT68,
                        CS.SUBLIMIT69,
                        CS.SUBLIMIT70,
                        CS.SUBLIMIT71,
                        CS.SUBLIMIT72,
                        CS.SUBLIMIT73,
                        CS.SUBLIMIT74,
                        CS.SUBLIMIT75,
                        CS.SUBLIMIT76,
                        CS.SUBLIMIT77,
                        CS.SUBLIMIT78,
                        CS.SUBLIMIT79,
                        CS.SUBLIMIT80,
                        CS.SUBLIMIT81,
                        CS.SUBLIMIT82,
                        CS.SUBLIMIT83,
                        CS.SUBLIMIT84,
                        CS.SUBLIMIT85,
                        CS.SUBLIMIT86,
                        CS.SUBLIMIT87,
                        CS.SUBLIMIT88,
                        CS.SUBLIMIT89,
                        CS.SUBDED21,
                        CS.SUBDED22,
                        CS.SUBDED23,
                        CS.SUBDED24,
                        CS.SUBDED25,
                        CS.SUBDED26,
                        CS.SUBDED27,
                        CS.SUBDED28,
                        CS.SUBDED29,
                        CS.SUBDED30,
                        CS.SUBDED31,
                        CS.SUBDED32,
                        CS.SUBDED33,
                        CS.SUBDED34,
                        CS.SUBDED35,
                        CS.SUBDED36,
                        CS.SUBDED37,
                        CS.SUBDED38,
                        CS.SUBDED39,
                        CS.SUBDED40,
                        CS.SUBDED41,
                        CS.SUBDED42,
                        CS.SUBDED43,
                        CS.SUBDED44,
                        CS.SUBDED45,
                        CS.SUBDED46,
                        CS.SUBDED47,
                        CS.SUBDED48,
                        CS.NON_RENEWABLE_INDICATOR,
                        CS.STOP_LOSS_INDICATOR,
                        CS.CEDENT_CARRIER,
                        CS.SUBCREATEDBY,
                        CS.DR_PLCY_NBR,
                        CS.DR_SUBRETRODATE,
                        CS.SUBPRIORPOLICYNO,
                        CS.CANCELLATION_METHOD,
                        CS.WORKPLACE_HOTLINE,
                        CS.FULL_SRVC_OR_CONTENT_ONLY,
                        CS.ACC_NAME,
                        CS.ACC_REGION,
                        CS.ACC_BRANCH_OFFICE,
                        CS.ACC_UNDERWRITER,
                        CS.ACC_STATUS,
                        CS.ACC_ULTIMATE_DISPOSITION,
                        CS.SUBDED49,
                        CS.SUBDED50,
                        CS.SUBDED51,
                        CS.SUBDED52,
                        CS.SUBDED53,
                        CS.SUBDED54,
                        CS.SUBDED55,
                        CS.SUBDED56,
                        CS.SUBDED57,
                        CS.SUBDED58,
                        CS.SUBDED59,
                        CS.SUBDED60,
                        CS.TRIA_ACCEPTED,
                        CS.ISO_CLASS_CODE,
                        CS.ISO_EXPOSURE_BASE_TYPE,
                        CS.EXPOSURE_UNITS_GENERAL_LIABILITY,
                        CS.EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
                        CS.EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
                        CS.EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
                        CS.EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
                        CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
                        CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
                        CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
                        CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
                        CS.EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
                        CS.EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
                        CS.EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
                        CS.EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
                        CS.EXPOSURE_UNITS_PRIVATE_PASS,
                        CS.EXPOSURE_UNITS_BUS,
                        CS.EXPOSURE_UNITS_AMBULANCE,
                        CS.EXPOSURE_UNITS_POLICE,
                        CS.EXPOSURE_UNITS_TOTAL_UNITS,
                        CS.WAGE_AND_HOUR_COVERAGE,
                        CS.WAGE_AND_HOUR_SUBLIMIT,
                        CS.WAGE_AND_HOUR_RETENTION,
                        CS.WAGE_AND_HOUR_START_DATE,
                        CS.WAGE_AND_HOUR_TRAINING_COMPLETE,
                        CS.WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
                        CS.STACKED_OVER_PLCY_NBR,
                        CS.DEREG_Flag,
                        CS.DatePolicyDocsIssued,
                        CS.DatePolicyDocsReceivedFromBroker,
                        CS.IPO_INDICATOR,
                        CS.GPL_INDICATOR,
                        CS.LARGE_DEDUCTIBLE_PROGRAM,
                        CS.SIR_DEDUCTIBLE_GUARANTEEDCOST,
                        CS.NumLawyers,
                        CS.IMBR_CONSTRUCTION_TYPE,
                        CS.IMCOP_CONSTRUCTION_TYPE,
                        CS.IMWLL_CONSTRUCTION_TYPE,
                        CS.IMBR_PROTECTION_CLASS,
                        CS.IMCOP_PROTECTION_CLASS,
                        CS.IMWLL_PROTECTION_CLASS,
						CS.SUBSIC, 
						CS.SUBAUDITFREQUENCY,
						CS.SUBPREMAUDITAPPDATE,
						CS.SUBPREMAUDITBROKERDATE,
						CS.NumEmployees,
		                CS.SURPLUS_LINES_HOME_STATE,
		                CS.SURPLUS_LINES_ENTITY,
		                CS.SURPLUS_LINES_NPN,
						CS.IPO_DESPAC_SPAC_REVERSE_MERGER
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.plcy_cd,
                     CS.BE_NAME,
                     CS.MSTR_PLCY_CD,
                     CS.PLCY_ENDRSMNT_NUM,
                     CS.PLCY_NBR,
                     CS.PLCY_RENEW_OF,
                     CS.LAST_UPDT_DT,
                     CS.AWAC_PCT_SHARE,
                     CS.COMM_P_1,
                     CS.INCEPT__1,
                     CS.EXP__1,
                     CS.WRTTN_DT,
                     CS.PLCY_ADMITTED_FLAG,
                     CS.RECVD_DT,
                     CS.BOUND_DT,
                     CS.QUOTE_DT,
                     CS.PENDLIT_DT,
                     CS.ICP,
                     CS.ICP_FLAG,
                     CS.US_BUSINESS_TYPE,
                     CS.US_BUSINESS_TYPE_FLAG,
                     CS.UW__1,
                     CS.ADR_LEVEL,
                     CS.PGM_POL_REVENUE,
                     CS.PGM_,
                     CS.PGM_SECONDARY_CODE,
                     CS.POL_COUNT_TYPE,
                     CS.POL_COUNT_NUMBER,
                     CS.POLICY_SOURCE,
                     CS.POLICY_SUBPRODUCT,
                     CS.PGM_PROGRAM_MANAGER,
                     CS.DR,
                     CS.DR_PUBLICFLAG,
                     CS.DR_REINSURANCEONLY,
                     CS.DR_SUBDEFENSEIVO,
                     CS.DR_SOURCE,
                     CS.DR_SUBPROGRAM,
                     CS.DR_TYPEOFORG,
                     CS.DR_TYPEOFORGID,
                     CS.DR_SIDEADIC,
                     CS.DR_ASPN,
                     CS.DR_CORECRAFT,
                     CS.DR_GOALGROUP,
                     CS.DR_PLANGROUP,
                     CS.DR_LINEOFBUSINESS,
                     CS.DR_LEADGROUP,
                     CS.DR_STATUSCOMMENTS,
                     CS.DR_SUBMISSIONID,
                     CS.SIF_OIF,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
					 CS.MaintenancePeriod,
					 CS.TestingPeriod,
                     CS.source_key,
                     CS.renewal_count,
                     CS.ACTUARIAL_LOB,
                     CS.DRSubAWProductLine,
                     CS.GENIUSEXPIRINGPOLICYNUM,
                     CS.POLICY_HAS_SUBJECTIVITIES,
                     CS.SUBMARKETCAP,
                     CS.SUBTOTALASSETS,
                     CS.SUBTOTALREVENUE,
                     CS.SUBNYFTZCLASS,
                     CS.SUBNYFTZCODE,
                     CS.SURPLUS_LINES_CONTACT_NAME,
                     CS.SURPLUS_LINES_AGENCY_NAME,
                     CS.SURPLUS_LINES_ADDRESS_1,
                     CS.SURPLUS_LINES_ADDRESS_2,
                     CS.SURPLUS_LINES_CITY,
                     CS.SURPLUS_LINES_STATE,
                     CS.SURPLUS_LINES_ZIP_CODE,
                     CS.SURPLUS_LINES_LICENSE_NUMBER,
                     CS.SURPLUS_LINES_NJ_TRX_NUMBER,
                     CS.SURPLUS_LINES_NH_EMP_ID_NUMBER,
                     CS.CONSTRUCTION,
                     CS.SUBTREATYALLOC,
                     CS.SUBLIMIT37,
                     CS.SUBLIMIT38,
                     CS.SUBLIMIT39,
                     CS.SUBLIMIT40,
                     CS.SUBLIMIT41,
                     CS.SUBLIMIT42,
                     CS.SUBLIMIT43,
                     CS.SUBLIMIT44,
                     CS.SUBDED18,
                     CS.SUBDED19,
                     CS.SUBDED20,
                     CS.FACULTATIVE_REINSURANCE,
                     CS.FACULTATIVE_REINSURANCE2,
                     CS.SUBPRODUCTIONSEGMENTID,
                     CS.SUBPRODUCTIONSEGMENTDESC,
                     CS.REINSDESIGNATIONCODE1,
                     CS.REINSDESIGNATIONCODE2,
                     CS.SUBLIMIT1,
                     CS.SUBLIMIT2,
                     CS.SUBLIMIT3,
                     CS.SUBLIMIT4,
                     CS.SUBLIMIT5,
                     CS.SUBLIMIT6,
                     CS.SUBLIMIT7,
                     CS.SUBLIMIT8,
                     CS.SUBLIMIT9,
                     CS.SUBLIMIT10,
                     CS.SUBLIMIT11,
                     CS.SUBLIMIT12,
                     CS.SUBLIMIT13,
                     CS.SUBLIMIT14,
                     CS.SUBLIMIT15,
                     CS.SUBLIMIT16,
                     CS.SUBLIMIT17,
                     CS.SUBLIMIT18,
                     CS.SUBLIMIT19,
                     CS.SUBLIMIT20,
                     CS.SUBLIMIT21,
                     CS.SUBLIMIT22,
                     CS.SUBLIMIT23,
                     CS.SUBLIMIT24,
                     CS.SUBLIMIT25,
                     CS.SUBLIMIT26,
                     CS.SUBLIMIT27,
                     CS.SUBLIMIT28,
                     CS.SUBLIMIT29,
                     CS.SUBLIMIT30,
                     CS.SUBLIMIT31,
                     CS.SUBLIMIT32,
                     CS.SUBLIMIT33,
                     CS.SUBLIMIT34,
                     CS.SUBLIMIT35,
                     CS.SUBLIMIT36,
                     CS.SUBDED1,
                     CS.SUBDED2,
                     CS.SUBDED3,
                     CS.SUBDED4,
                     CS.SUBDED5,
                     CS.SUBDED6,
                     CS.SUBDED7,
                     CS.SUBDED8,
                     CS.SUBDED9,
                     CS.SUBDED10,
                     CS.SUBDED11,
                     CS.SUBDED12,
                     CS.SUBDED13,
                     CS.SUBDED14,
                     CS.SUBDED15,
                     CS.SUBDED16,
                     CS.SUBDED17,
                     CS.MIN_QUOTED_PREMIUM,

					-- Added for OB EDW2 RMG 27/09/2023
					CS.PLCY_LIMIT ,
					CS.PLCY_CURR_CD ,
					CS.PLCY_EXCESS ,
					CS.PLCY_EXPOSURE ,
					CS.PLCY_DEDUCTIBLE ,
					CS.PLCY_LIMIT_EXCH_RATE ,
					CS.PLCY_LIMIT_USD ,
					CS.PLCY_EXCESS_USD ,
					CS.PLCY_EXPOSURE_USD ,
					CS.PLCY_DEDUCTIBLE_USD ,
					CS.LLOYDS_LEADER1_CD ,
					CS.LLOYDS_LEADER1_DESC ,
					CS.LLOYDS_LEADER2_CD ,
					CS.LLOYDS_LEADER2_DESC ,
					-- END Added for OB EDW2 RMG 27/09/2023

                     CS.PROOF_ISSUANCE_DATE,
                     CS.ISSUANCE_DATE,
                     CS.MIDTERM_ISSUANCE_DATE,
                     CS.ISSUE_COMMENT,
                     CS.SUBJECTIVITY_ALL_COMPLETE,
                     CS.EMAIL_DATE_BROKER,
                     CS.NOTES_DUE_DATE,
                     CS.NOTES_COMPLETED_SENT_DATE,
                     CS.ACCOUNTCOORDINATOR,
                     CS.SUBJECTIVITIES_FOLLOWUP_DATE,
                     CS.SUBENROLLEESNO,
                     CS.EXP_DATE_GEN_WARRANTIES,
                     CS.SHARP_ACCOUNT,
                     CS.SUBQUOTASHARE,
                     CS.SUBLAYERPCT,
                     CS.AUDITABLE_POLICY,
                     CS.RPG_ACCOUNT,
                     CS.NEW_BUSINESS_RUNOFF,
                     CS.SUBCANCELLATIONDATE,
                     CS.CATEGORY_ONTARIO,
                     CS.INDUSTRY_CLASS_ONTARIO,
                     CS.INDUSTRY_CLASS_CODE_ONTARIO,
                     CS.INDUSTRY_STD_EXP_TYPE_ONTARIO,
                     CS.EXPOSURE_UNITS_ONTARIO,
                     CS.STACKED,
                     CS.STACKED_OVER_SUBID,
                     CS.MIN_EARN,
                     CS.MIN_EARN_PCT,
                     CS.HAZARDGROUP,
                     CS.INDUSTRYCLASS,
                     CS.EARN_FULLY_AT_INCEPTION,
                     CS.SUBLIMIT45,
                     CS.SUBLIMIT46,
                     CS.SUBLIMIT47,
                     CS.SUBLIMIT48,
                     CS.SUBLIMIT49,
                     CS.SUBLIMIT50,
                     CS.SUBLIMIT51,
                     CS.SUBLIMIT52,
                     CS.SUBLIMIT53,
                     CS.SUBLIMIT54,
                     CS.SUBLIMIT55,
                     CS.SUBLIMIT56,
                     CS.SUBLIMIT57,
                     CS.SUBLIMIT58,
                     CS.SUBLIMIT59,
                     CS.SUBLIMIT60,
                     CS.SUBLIMIT61,
                     CS.SUBLIMIT62,
                     CS.SUBLIMIT63,
                     CS.SUBLIMIT64,
                     CS.SUBLIMIT65,
                     CS.SUBLIMIT66,
                     CS.SUBLIMIT67,
                     CS.SUBLIMIT68,
                     CS.SUBLIMIT69,
                     CS.SUBLIMIT70,
                     CS.SUBLIMIT71,
                     CS.SUBLIMIT72,
                     CS.SUBLIMIT73,
                     CS.SUBLIMIT74,
                     CS.SUBLIMIT75,
                     CS.SUBLIMIT76,
                     CS.SUBLIMIT77,
                     CS.SUBLIMIT78,
                     CS.SUBLIMIT79,
                     CS.SUBLIMIT80,
                     CS.SUBLIMIT81,
                     CS.SUBLIMIT82,
                     CS.SUBLIMIT83,
                     CS.SUBLIMIT84,
                     CS.SUBLIMIT85,
                     CS.SUBLIMIT86,
                     CS.SUBLIMIT87,
                     CS.SUBLIMIT88,
                     CS.SUBLIMIT89,
                     CS.SUBDED21,
                     CS.SUBDED22,
                     CS.SUBDED23,
                     CS.SUBDED24,
                     CS.SUBDED25,
                     CS.SUBDED26,
                     CS.SUBDED27,
                     CS.SUBDED28,
                     CS.SUBDED29,
                     CS.SUBDED30,
                     CS.SUBDED31,
                     CS.SUBDED32,
                     CS.SUBDED33,
                     CS.SUBDED34,
                     CS.SUBDED35,
                     CS.SUBDED36,
                     CS.SUBDED37,
                     CS.SUBDED38,
                     CS.SUBDED39,
                     CS.SUBDED40,
                     CS.SUBDED41,
                     CS.SUBDED42,
                     CS.SUBDED43,
                     CS.SUBDED44,
                     CS.SUBDED45,
                     CS.SUBDED46,
                     CS.SUBDED47,
                     CS.SUBDED48,
                     CS.NON_RENEWABLE_INDICATOR,
                     CS.STOP_LOSS_INDICATOR,
                     CS.CEDENT_CARRIER,
                     CS.SUBCREATEDBY,
                     CS.DR_PLCY_NBR,
                     CS.DR_SUBRETRODATE,
                     CS.SUBPRIORPOLICYNO,
                     CS.CANCELLATION_METHOD,
                     CS.WORKPLACE_HOTLINE,
                     CS.FULL_SRVC_OR_CONTENT_ONLY,
                     CS.ACC_NAME,
                     CS.ACC_REGION,
                     CS.ACC_BRANCH_OFFICE,
                     CS.ACC_UNDERWRITER,
                     CS.ACC_STATUS,
                     CS.ACC_ULTIMATE_DISPOSITION,
                     CS.SUBDED49,
                     CS.SUBDED50,
                     CS.SUBDED51,
                     CS.SUBDED52,
                     CS.SUBDED53,
                     CS.SUBDED54,
                     CS.SUBDED55,
                     CS.SUBDED56,
                     CS.SUBDED57,
                     CS.SUBDED58,
                     CS.SUBDED59,
                     CS.SUBDED60,
                     CS.TRIA_ACCEPTED,
                     CS.ISO_CLASS_CODE,
                     CS.ISO_EXPOSURE_BASE_TYPE,
                     CS.EXPOSURE_UNITS_GENERAL_LIABILITY,
                     CS.EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
                     CS.EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
                     CS.EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
                     CS.EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
                     CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
                     CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
                     CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
                     CS.EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
                     CS.EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
                     CS.EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
                     CS.EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
                     CS.EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
                     CS.EXPOSURE_UNITS_PRIVATE_PASS,
                     CS.EXPOSURE_UNITS_BUS,
                     CS.EXPOSURE_UNITS_AMBULANCE,
                     CS.EXPOSURE_UNITS_POLICE,
                     CS.EXPOSURE_UNITS_TOTAL_UNITS,
                     CS.WAGE_AND_HOUR_COVERAGE,
                     CS.WAGE_AND_HOUR_SUBLIMIT,
                     CS.WAGE_AND_HOUR_RETENTION,
                     CS.WAGE_AND_HOUR_START_DATE,
                     CS.WAGE_AND_HOUR_TRAINING_COMPLETE,
                     CS.WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
                     CS.STACKED_OVER_PLCY_NBR,
                     CS.DEREG_Flag,
                     CS.DatePolicyDocsIssued,
                     CS.DatePolicyDocsReceivedFromBroker,
                     CS.IPO_INDICATOR,
                     CS.GPL_INDICATOR,
                     CS.LARGE_DEDUCTIBLE_PROGRAM,
                     CS.SIR_DEDUCTIBLE_GUARANTEEDCOST,
                     CS.NumLawyers,
                     CS.IMBR_CONSTRUCTION_TYPE,
                     CS.IMCOP_CONSTRUCTION_TYPE,
                     CS.IMWLL_CONSTRUCTION_TYPE,
                     CS.IMBR_PROTECTION_CLASS,
                     CS.IMCOP_PROTECTION_CLASS,
                     CS.IMWLL_PROTECTION_CLASS,
					 CS.SUBSIC, 
					 CS.SUBAUDITFREQUENCY,
					 CS.SUBPREMAUDITAPPDATE,
					 CS.SUBPREMAUDITBROKERDATE,
					 CS.NumEmployees,
		             CS.SURPLUS_LINES_HOME_STATE,
		             CS.SURPLUS_LINES_ENTITY,
		             CS.SURPLUS_LINES_NPN,
					 CS.IPO_DESPAC_SPAC_REVERSE_MERGER
					 ) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_plcy (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date <= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_PLCY between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

