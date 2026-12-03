-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_PLCY_EDW


 
CREATE  PROCEDURE dbo.usp_load_ATT_PLCY_EDW
AS
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP; 	
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1
    
	BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 

            MERGE dbo.ATT_PLCY_EDW t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            [plcy_cd] ,
                            [mstr_plcy_cd] ,
                            [plcy_endrsmnt_num] ,
                            [plcy_nbr] ,
                            [plcy_renew_of] ,
                            [last_updt_dt] ,
                            [awac_pct_share] ,
                            [comm_p_1] ,
                            [incept__1] ,
                            [exp__1] ,
                            [wrttn_dt] ,
                            [plcy_admitted_flag] ,
                            [recvd_dt] ,
                            [bound_dt] ,
                            [quote_dt] ,
                            [pendlit_dt] ,
                            [icp] ,
                            [icp_flag] ,
                            [us_business_type] ,
                            [us_business_type_flag] ,
                            [uw__1] ,
                            [adr_level] ,
                            [pgm_pol_revenue] ,
                            [pgm_] ,
                            [pgm_secondary_code] ,
                            [pol_count_type] ,
                            [pol_count_number] ,
                            [policy_source] ,
                            [policy_subproduct] ,
                            [pgm_program_manager] ,
                            [dr] ,
                            [dr_publicflag] ,
                            [dr_reinsuranceonly] ,
                            [dr_subdefenseivo] ,
                            [dr_source] ,
                            [dr_subprogram] ,
                            [dr_typeoforg] ,
                            [dr_typeoforgid] ,
                            [dr_sideadic] ,
                            [dr_aspn] ,
                            [dr_corecraft] ,
                            [dr_goalgroup] ,
                            [dr_plangroup] ,
                            [dr_lineofbusiness] ,
                            [dr_leadgroup] ,
                            [dr_statuscomments] ,
                            [dr_submissionid] ,
                            [DRSubAWProductLine] ,
                            [ACTUARIAL_LOB] ,
                            [GENIUSEXPIRINGPOLICYNUM] ,
                            NULL AS [PolicyProductCategory] ,
                            [POLICY_HAS_SUBJECTIVITIES] ,
                            [SUBMARKETCAP] ,
                            [SUBTOTALASSETS] ,
                            [SUBTOTALREVENUE] ,
                            [SUBNYFTZCLASS] ,
                            [SUBNYFTZCODE] ,
                            [SURPLUS_LINES_CONTACT_NAME] ,
                            [SURPLUS_LINES_AGENCY_NAME] ,
                            [SURPLUS_LINES_ADDRESS_1] ,
                            [SURPLUS_LINES_ADDRESS_2] ,
                            [SURPLUS_LINES_CITY] ,
                            [SURPLUS_LINES_STATE] ,
                            [SURPLUS_LINES_ZIP_CODE] ,
                            [SURPLUS_LINES_LICENSE_NUMBER] ,
                            [SURPLUS_LINES_NJ_TRX_NUMBER] ,
                            [SURPLUS_LINES_NH_EMP_ID_NUMBER] ,
                            [CONSTRUCTION] ,
                            [SUBTREATYALLOC] ,
                            [SUBLIMIT37] ,
                            [SUBLIMIT38] ,
                            [SUBLIMIT39] ,
                            [SUBLIMIT40] ,
                            [SUBLIMIT41] ,
                            [SUBLIMIT42] ,
                            [SUBLIMIT43] ,
                            [SUBLIMIT44] ,
                            [SUBDED18] ,
                            [SUBDED19] ,
                            [SUBDED20] ,
                            [FACULTATIVE_REINSURANCE] ,
                            [FACULTATIVE_REINSURANCE2] ,
                            [SUBPRODUCTIONSEGMENTID] ,
                            [SUBPRODUCTIONSEGMENTDESC] ,
                            NULL AS [IS_ORIG_BRK] ,
                            NULL AS [CERTAINTY_DESC] ,
                            NULL AS [WORDING] ,
                            [DatePolicyDocsIssued] ,
                            NULL AS [DatePolicyDocsSentToBroker] ,
                            [DatePolicyDocsReceivedFromBroker] ,
                            SIF_OIF AS [SIF_OIF] ,
                            NULL AS [BrokerUMR] ,
                            [NumLawyers] ,
                            NULL AS [RenewalNotMatchExpiry] ,
                            [REINSDESIGNATIONCODE1] ,
                            [REINSDESIGNATIONCODE2] ,
                            [SUBLIMIT1] ,
                            [SUBLIMIT2] ,
                            [SUBLIMIT3] ,
                            [SUBLIMIT4] ,
                            [SUBLIMIT5] ,
                            [SUBLIMIT6] ,
                            [SUBLIMIT7] ,
                            [SUBLIMIT8] ,
                            [SUBLIMIT9] ,
                            [SUBLIMIT10] ,
                            [SUBLIMIT11] ,
                            [SUBLIMIT12] ,
                            [SUBLIMIT13] ,
                            [SUBLIMIT14] ,
                            [SUBLIMIT15] ,
                            [SUBLIMIT16] ,
                            [SUBLIMIT17] ,
                            [SUBLIMIT18] ,
                            [SUBLIMIT19] ,
                            [SUBLIMIT20] ,
                            [SUBLIMIT21] ,
                            [SUBLIMIT22] ,
                            [SUBLIMIT23] ,
                            [SUBLIMIT24] ,
                            [SUBLIMIT25] ,
                            [SUBLIMIT26] ,
                            [SUBLIMIT27] ,
                            [SUBLIMIT28] ,
                            [SUBLIMIT29] ,
                            [SUBLIMIT30] ,
                            [SUBLIMIT31] ,
                            [SUBLIMIT32] ,
                            [SUBLIMIT33] ,
                            [SUBLIMIT34] ,
                            [SUBLIMIT35] ,
                            [SUBLIMIT36] ,
                            [SUBDED1] ,
                            [SUBDED2] ,
                            [SUBDED3] ,
                            [SUBDED4] ,
                            [SUBDED5] ,
                            [SUBDED6] ,
                            [SUBDED7] ,
                            [SUBDED8] ,
                            [SUBDED9] ,
                            [SUBDED10] ,
                            [SUBDED11] ,
                            [SUBDED12] ,
                            [SUBDED13] ,
                            [SUBDED14] ,
                            [SUBDED15] ,
                            [SUBDED16] ,
                            [SUBDED17] ,
                            [MIN_QUOTED_PREMIUM] ,
                            [LLOYDS_LEADER1_CD] ,
                            [LLOYDS_LEADER1_DESC] ,
                            [LLOYDS_LEADER2_CD] ,
                            [LLOYDS_LEADER2_DESC] ,
                            [PLCY_LIMIT] ,
                            [PLCY_CURR_CD] ,
                            [PLCY_EXCESS] ,
                            [PLCY_EXPOSURE] ,
                            [PLCY_DEDUCTIBLE] ,
                            [PLCY_LIMIT_EXCH_RATE] ,
                            [PLCY_LIMIT_USD] ,
                            [PLCY_EXCESS_USD] ,
                            [PLCY_EXPOSURE_USD] ,
                            [PLCY_DEDUCTIBLE_USD] ,
                            [PROOF_ISSUANCE_DATE] ,
                            [ISSUANCE_DATE] ,
                            [MIDTERM_ISSUANCE_DATE] ,
                            [ISSUE_COMMENT] ,
                            [SUBJECTIVITY_ALL_COMPLETE] ,
                            [EMAIL_DATE_BROKER] ,
                            [NOTES_DUE_DATE] ,
                            [NOTES_COMPLETED_SENT_DATE] ,
                            [ACCOUNTCOORDINATOR] ,
                            [SUBJECTIVITIES_FOLLOWUP_DATE] ,
                            [SUBENROLLEESNO] ,
                            [EXP_DATE_GEN_WARRANTIES] ,
                            NULL AS [AwwFlag] ,
                            NULL AS [MasterAffiliateFlag] ,
                            NULL AS [MasterPolicyNumber] ,
                            NULL AS [AwwTiedLimits] ,
                            NULL AS [AwwTiedLimitsDetails] ,
                            [SHARP_ACCOUNT] ,
                            [SUBQUOTASHARE] ,
                            [SUBLAYERPCT] ,
                            [AUDITABLE_POLICY] ,
                            [RPG_ACCOUNT] ,
                            [NEW_BUSINESS_RUNOFF] ,
                            [SUBCANCELLATIONDATE] ,
                            [CATEGORY_ONTARIO] ,
                            [INDUSTRY_CLASS_ONTARIO] ,
                            [INDUSTRY_CLASS_CODE_ONTARIO] ,
                            [INDUSTRY_STD_EXP_TYPE_ONTARIO] ,
                            [EXPOSURE_UNITS_ONTARIO] ,
                            NULL AS [RI_LOSS_COVER_PERCENT] ,
                            [STACKED] ,
                            [STACKED_OVER_SUBID] ,
                            [MIN_EARN] ,
                            [MIN_EARN_PCT] ,
                            [STACKED_OVER_PLCY_NBR] ,
                            [ISO_CLASS_CODE] ,
                            [ISO_EXPOSURE_BASE_TYPE] ,
                            [EXPOSURE_UNITS_GENERAL_LIABILITY] ,
                            [EXPOSURE_UNITS_AUTO_LOCAL_LIGHT] ,
                            [EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM] ,
                            [EXPOSURE_UNITS_AUTO_LOCAL_HEAVY] ,
                            [EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY] ,
                            [EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT] ,
                            [EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM] ,
                            [EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY] ,
                            [EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY] ,
                            [EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT] ,
                            [EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM] ,
                            [EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY] ,
                            [EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY] ,
                            [EXPOSURE_UNITS_PRIVATE_PASS] ,
                            [EXPOSURE_UNITS_BUS] ,
                            [EXPOSURE_UNITS_AMBULANCE] ,
                            [EXPOSURE_UNITS_POLICE] ,
                            [EXPOSURE_UNITS_TOTAL_UNITS] ,
                            [HAZARDGROUP] ,
                            [INDUSTRYCLASS] ,
                            [EARN_FULLY_AT_INCEPTION] ,
                            [DEREG_Flag] ,
                            [SUBLIMIT45] ,
                            [SUBLIMIT46] ,
                            [SUBLIMIT47] ,
                            [SUBLIMIT48] ,
                            [SUBLIMIT49] ,
                            [SUBLIMIT50] ,
                            [SUBLIMIT51] ,
                            [SUBLIMIT52] ,
                            [SUBLIMIT53] ,
                            [SUBLIMIT54] ,
                            [SUBLIMIT55] ,
                            [SUBLIMIT56] ,
                            [SUBLIMIT57] ,
                            [SUBLIMIT58] ,
                            [SUBLIMIT59] ,
                            [SUBLIMIT60] ,
                            [SUBLIMIT61] ,
                            [SUBLIMIT62] ,
                            [SUBLIMIT63] ,
                            [SUBLIMIT64] ,
                            [SUBLIMIT65] ,
                            [SUBLIMIT66] ,
                            [SUBLIMIT67] ,
                            [SUBLIMIT68] ,
                            [SUBLIMIT69] ,
                            [SUBLIMIT70] ,
                            [SUBLIMIT71] ,
                            [SUBLIMIT72] ,
                            [SUBLIMIT73] ,
                            [SUBLIMIT74] ,
                            [SUBLIMIT75] ,
                            [SUBLIMIT76] ,
                            [SUBLIMIT77] ,
                            [SUBLIMIT78] ,
                            [SUBLIMIT79] ,
                            [SUBLIMIT80] ,
                            [SUBLIMIT81] ,
                            [SUBLIMIT82] ,
                            [SUBLIMIT83] ,
                            [SUBLIMIT84] ,
                            [SUBLIMIT85] ,
                            [SUBLIMIT86] ,
                            [SUBLIMIT87] ,
                            [SUBLIMIT88] ,
                            [SUBLIMIT89] ,
                            [SUBDED21] ,
                            [SUBDED22] ,
                            [SUBDED23] ,
                            [SUBDED24] ,
                            [SUBDED25] ,
                            [SUBDED26] ,
                            [SUBDED27] ,
                            [SUBDED28] ,
                            [SUBDED29] ,
                            [SUBDED30] ,
                            [SUBDED31] ,
                            [SUBDED32] ,
                            [SUBDED33] ,
                            [SUBDED34] ,
                            [SUBDED35] ,
                            [SUBDED36] ,
                            [SUBDED37] ,
                            [SUBDED38] ,
                            [SUBDED39] ,
                            [SUBDED40] ,
                            [SUBDED41] ,
                            [SUBDED42] ,
                            [SUBDED43] ,
                            [SUBDED44] ,
                            [SUBDED45] ,
                            [SUBDED46] ,
                            [SUBDED47] ,
                            [SUBDED48] ,
                            [NON_RENEWABLE_INDICATOR] ,
                            [IPO_INDICATOR] ,
                            [STOP_LOSS_INDICATOR] ,
                            [LARGE_DEDUCTIBLE_PROGRAM] ,
                            [GPL_INDICATOR] ,
                            [SIR_DEDUCTIBLE_GUARANTEEDCOST],
                            [CEDENT_CARRIER],
                            [SUBCREATEDBY],
                            [DR_PLCY_NBR],
                            [IMBR_CONSTRUCTION_TYPE],
                            [IMCOP_CONSTRUCTION_TYPE],
                            [IMWLL_CONSTRUCTION_TYPE],
                            [IMBR_PROTECTION_CLASS],
                            [IMCOP_PROTECTION_CLASS],
                            [IMWLL_PROTECTION_CLASS],
                            [DR_SUBRETRODATE],
                            [SUBPRIORPOLICYNO],
                            [CANCELLATION_METHOD],
                            [WORKPLACE_HOTLINE],
                            [FULL_SRVC_OR_CONTENT_ONLY],
                            [ACC_NAME],
                            [ACC_REGION],
                            [ACC_BRANCH_OFFICE],
                            [ACC_UNDERWRITER],
                            [ACC_STATUS],
                            [ACC_ULTIMATE_DISPOSITION],
							renewal_count,
							MaintenancePeriod,
							TestingPeriod,
                            [WAGE_AND_HOUR_COVERAGE],
                            [WAGE_AND_HOUR_SUBLIMIT],
                            [WAGE_AND_HOUR_RETENTION],
                            [WAGE_AND_HOUR_START_DATE],
                            [WAGE_AND_HOUR_TRAINING_COMPLETE],
                            [WAGE_AND_HOUR_TRAINING_COMPLETION_DATE],
                            [SUBDED49],
                            [SUBDED50],
                            [SUBDED51],
                            [SUBDED52],
                            [SUBDED53],
                            [SUBDED54],
                            [SUBDED55],
                            [SUBDED56],
                            [SUBDED57],
                            [SUBDED58],
                            [SUBDED59],
                            [SUBDED60],
                            [TRIA_ACCEPTED],
							SUBSIC, 
							SUBAUDITFREQUENCY,
							SUBPREMAUDITAPPDATE,
							SUBPREMAUDITBROKERDATE,
							NumEmployees,
		                    SURPLUS_LINES_HOME_STATE,
		                    SURPLUS_LINES_ENTITY,
		                    SURPLUS_LINES_NPN,
                            old_be_id,
                            IPO_DESPAC_SPAC_REVERSE_MERGER
                  FROM      cognos.att_plcy
                  WHERE     end_date = '12-31-9999' --AND source_key > 1
                ) AS s
            ON t.BE_ID = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
                AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%' or t.BE_ID LIKE 'L%') THEN  -- Dragon ('D'), EDW2 sources such as Genius, Websure and Premium ('P'), Openbox ('L')
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         PLCY_CD = s.PLCY_CD ,
                         MSTR_PLCY_CD = s.MSTR_PLCY_CD ,
                         PLCY_ENDRSMNT_NUM = s.PLCY_ENDRSMNT_NUM ,
                         PLCY_NBR = s.PLCY_NBR ,
                         PLCY_RENEW_OF = s.PLCY_RENEW_OF ,
                         LAST_UPDT_DT = s.LAST_UPDT_DT ,
                         AWAC_PCT_SHARE = s.AWAC_PCT_SHARE ,
                         COMM_P_1 = s.COMM_P_1 ,
                         INCEPT__1 = s.INCEPT__1 ,
                         EXP__1 = s.EXP__1 ,
                         WRTTN_DT = s.WRTTN_DT ,
                         PLCY_ADMITTED_FLAG = s.PLCY_ADMITTED_FLAG ,
                         RECVD_DT = s.RECVD_DT ,
                         BOUND_DT = s.BOUND_DT ,
                         QUOTE_DT = s.QUOTE_DT ,
                         PENDLIT_DT = s.PENDLIT_DT ,
                         ICP = s.ICP ,
                         ICP_FLAG = s.ICP_FLAG ,
                         US_BUSINESS_TYPE = s.US_BUSINESS_TYPE ,
                         US_BUSINESS_TYPE_FLAG = s.US_BUSINESS_TYPE_FLAG ,
                         UW__1 = s.UW__1 ,
                         ADR_LEVEL = s.ADR_LEVEL ,
                         PGM_POL_REVENUE = s.PGM_POL_REVENUE ,
                         PGM_ = s.PGM_ ,
                         PGM_SECONDARY_CODE = s.PGM_SECONDARY_CODE ,
                         POL_COUNT_TYPE = s.POL_COUNT_TYPE ,
                         POL_COUNT_NUMBER = s.POL_COUNT_NUMBER ,
                         POLICY_SOURCE = s.POLICY_SOURCE ,
                         POLICY_SUBPRODUCT = s.POLICY_SUBPRODUCT ,
                         PGM_PROGRAM_MANAGER = s.PGM_PROGRAM_MANAGER ,
                         DR = s.DR ,
                         DR_PUBLICFLAG = s.DR_PUBLICFLAG ,
                         DR_REINSURANCEONLY = s.DR_REINSURANCEONLY ,
                         DR_SUBDEFENSEIVO = s.DR_SUBDEFENSEIVO ,
                         DR_SOURCE = s.DR_SOURCE ,
                         DR_SUBPROGRAM = s.DR_SUBPROGRAM ,
                         DR_TYPEOFORG = s.DR_TYPEOFORG ,
                         DR_TYPEOFORGID = s.DR_TYPEOFORGID ,
                         DR_SIDEADIC = s.DR_SIDEADIC ,
                         DR_ASPN = s.DR_ASPN ,
                         DR_CORECRAFT = s.DR_CORECRAFT ,
                         DR_GOALGROUP = s.DR_GOALGROUP ,
                         DR_PLANGROUP = s.DR_PLANGROUP ,
                         DR_LINEOFBUSINESS = s.DR_LINEOFBUSINESS ,
                         DR_LEADGROUP = s.DR_LEADGROUP ,
                         DR_STATUSCOMMENTS = s.DR_STATUSCOMMENTS ,
                         DR_SUBMISSIONID = s.DR_SUBMISSIONID ,
                         DRSubAWProductLine = s.DRSubAWProductLine ,
                         ACTUARIAL_LOB = s.ACTUARIAL_LOB ,
                         GENIUSEXPIRINGPOLICYNUM = s.GENIUSEXPIRINGPOLICYNUM ,
                         PolicyProductCategory = s.PolicyProductCategory ,
                         POLICY_HAS_SUBJECTIVITIES = s.POLICY_HAS_SUBJECTIVITIES ,
                         SUBMARKETCAP = s.SUBMARKETCAP ,
                         SUBTOTALASSETS = s.SUBTOTALASSETS ,
                         SUBTOTALREVENUE = s.SUBTOTALREVENUE ,
                         SUBNYFTZCLASS = s.SUBNYFTZCLASS ,
                         SUBNYFTZCODE = s.SUBNYFTZCODE ,
                         SURPLUS_LINES_CONTACT_NAME = s.SURPLUS_LINES_CONTACT_NAME ,
                         SURPLUS_LINES_AGENCY_NAME = s.SURPLUS_LINES_AGENCY_NAME ,
                         SURPLUS_LINES_ADDRESS_1 = s.SURPLUS_LINES_ADDRESS_1 ,
                         SURPLUS_LINES_ADDRESS_2 = s.SURPLUS_LINES_ADDRESS_2 ,
                         SURPLUS_LINES_CITY = s.SURPLUS_LINES_CITY ,
                         SURPLUS_LINES_STATE = s.SURPLUS_LINES_STATE ,
                         SURPLUS_LINES_ZIP_CODE = s.SURPLUS_LINES_ZIP_CODE ,
                         SURPLUS_LINES_LICENSE_NUMBER = s.SURPLUS_LINES_LICENSE_NUMBER ,
                         SURPLUS_LINES_NJ_TRX_NUMBER = s.SURPLUS_LINES_NJ_TRX_NUMBER ,
                         SURPLUS_LINES_NH_EMP_ID_NUMBER = s.SURPLUS_LINES_NH_EMP_ID_NUMBER ,
                         CONSTRUCTION = s.CONSTRUCTION ,
                         SUBTREATYALLOC = s.SUBTREATYALLOC ,
                         SUBLIMIT37 = s.SUBLIMIT37 ,
                         SUBLIMIT38 = s.SUBLIMIT38 ,
                         SUBLIMIT39 = s.SUBLIMIT39 ,
                         SUBLIMIT40 = s.SUBLIMIT40 ,
                         SUBLIMIT41 = s.SUBLIMIT41 ,
                         SUBLIMIT42 = s.SUBLIMIT42 ,
                         SUBLIMIT43 = s.SUBLIMIT43 ,
                         SUBLIMIT44 = s.SUBLIMIT44 ,
                         SUBDED18 = s.SUBDED18 ,
                         SUBDED19 = s.SUBDED19 ,
                         SUBDED20 = s.SUBDED20 ,
                         FACULTATIVE_REINSURANCE = s.FACULTATIVE_REINSURANCE ,
                         FACULTATIVE_REINSURANCE2 = s.FACULTATIVE_REINSURANCE2 ,
                         SUBPRODUCTIONSEGMENTID = s.SUBPRODUCTIONSEGMENTID ,
                         SUBPRODUCTIONSEGMENTDESC = s.SUBPRODUCTIONSEGMENTDESC ,
                         IS_ORIG_BRK = s.IS_ORIG_BRK ,
                         CERTAINTY_DESC = s.CERTAINTY_DESC ,
                         WORDING = s.WORDING ,
                         DatePolicyDocsIssued = s.DatePolicyDocsIssued ,
                         DatePolicyDocsSentToBroker = s.DatePolicyDocsSentToBroker ,
                         DatePolicyDocsReceivedFromBroker = s.DatePolicyDocsReceivedFromBroker ,
                         SIF_OIF = s.SIF_OIF ,
                         BrokerUMR = s.BrokerUMR ,
                         NumLawyers = s.NumLawyers ,
                         RenewalNotMatchExpiry = s.RenewalNotMatchExpiry ,
                         REINSDESIGNATIONCODE1 = s.REINSDESIGNATIONCODE1 ,
                         REINSDESIGNATIONCODE2 = s.REINSDESIGNATIONCODE2 ,
                         SUBLIMIT1 = s.SUBLIMIT1 ,
                         SUBLIMIT2 = s.SUBLIMIT2 ,
                         SUBLIMIT3 = s.SUBLIMIT3 ,
                         SUBLIMIT4 = s.SUBLIMIT4 ,
                         SUBLIMIT5 = s.SUBLIMIT5 ,
                         SUBLIMIT6 = s.SUBLIMIT6 ,
                         SUBLIMIT7 = s.SUBLIMIT7 ,
                         SUBLIMIT8 = s.SUBLIMIT8 ,
                         SUBLIMIT9 = s.SUBLIMIT9 ,
                         SUBLIMIT10 = s.SUBLIMIT10 ,
                         SUBLIMIT11 = s.SUBLIMIT11 ,
                         SUBLIMIT12 = s.SUBLIMIT12 ,
                         SUBLIMIT13 = s.SUBLIMIT13 ,
                         SUBLIMIT14 = s.SUBLIMIT14 ,
                         SUBLIMIT15 = s.SUBLIMIT15 ,
                         SUBLIMIT16 = s.SUBLIMIT16 ,
                         SUBLIMIT17 = s.SUBLIMIT17 ,
                         SUBLIMIT18 = s.SUBLIMIT18 ,
                         SUBLIMIT19 = s.SUBLIMIT19 ,
                         SUBLIMIT20 = s.SUBLIMIT20 ,
                         SUBLIMIT21 = s.SUBLIMIT21 ,
                         SUBLIMIT22 = s.SUBLIMIT22 ,
                         SUBLIMIT23 = s.SUBLIMIT23 ,
                         SUBLIMIT24 = s.SUBLIMIT24 ,
                         SUBLIMIT25 = s.SUBLIMIT25 ,
                         SUBLIMIT26 = s.SUBLIMIT26 ,
                         SUBLIMIT27 = s.SUBLIMIT27 ,
                         SUBLIMIT28 = s.SUBLIMIT28 ,
                         SUBLIMIT29 = s.SUBLIMIT29 ,
                         SUBLIMIT30 = s.SUBLIMIT30 ,
                         SUBLIMIT31 = s.SUBLIMIT31 ,
                         SUBLIMIT32 = s.SUBLIMIT32 ,
                         SUBLIMIT33 = s.SUBLIMIT33 ,
                         SUBLIMIT34 = s.SUBLIMIT34 ,
                         SUBLIMIT35 = s.SUBLIMIT35 ,
                         SUBLIMIT36 = s.SUBLIMIT36 ,
                         SUBDED1 = s.SUBDED1 ,
                         SUBDED2 = s.SUBDED2 ,
                         SUBDED3 = s.SUBDED3 ,
                         SUBDED4 = s.SUBDED4 ,
                         SUBDED5 = s.SUBDED5 ,
                         SUBDED6 = s.SUBDED6 ,
                         SUBDED7 = s.SUBDED7 ,
                         SUBDED8 = s.SUBDED8 ,
                         SUBDED9 = s.SUBDED9 ,
                         SUBDED10 = s.SUBDED10 ,
                         SUBDED11 = s.SUBDED11 ,
                         SUBDED12 = s.SUBDED12 ,
                         SUBDED13 = s.SUBDED13 ,
                         SUBDED14 = s.SUBDED14 ,
                         SUBDED15 = s.SUBDED15 ,
                         SUBDED16 = s.SUBDED16 ,
                         SUBDED17 = s.SUBDED17 ,
                         MIN_QUOTED_PREMIUM = s.MIN_QUOTED_PREMIUM ,
                         LLOYDS_LEADER1_CD = s.LLOYDS_LEADER1_CD ,
                         LLOYDS_LEADER1_DESC = s.LLOYDS_LEADER1_DESC ,
                         LLOYDS_LEADER2_CD = s.LLOYDS_LEADER2_CD ,
                         LLOYDS_LEADER2_DESC = s.LLOYDS_LEADER2_DESC ,
                         PLCY_LIMIT = s.PLCY_LIMIT ,
                         PLCY_CURR_CD = s.PLCY_CURR_CD ,
                         PLCY_EXCESS = s.PLCY_EXCESS ,
                         PLCY_EXPOSURE = s.PLCY_EXPOSURE ,
                         PLCY_DEDUCTIBLE = s.PLCY_DEDUCTIBLE ,
                         PLCY_LIMIT_EXCH_RATE = s.PLCY_LIMIT_EXCH_RATE ,
                         PLCY_LIMIT_USD = s.PLCY_LIMIT_USD ,
                         PLCY_EXCESS_USD = s.PLCY_EXCESS_USD ,
                         PLCY_EXPOSURE_USD = s.PLCY_EXPOSURE_USD ,
                         PLCY_DEDUCTIBLE_USD = s.PLCY_DEDUCTIBLE_USD ,
                         PROOF_ISSUANCE_DATE = s.PROOF_ISSUANCE_DATE ,
                         ISSUANCE_DATE = s.ISSUANCE_DATE ,
                         MIDTERM_ISSUANCE_DATE = s.MIDTERM_ISSUANCE_DATE ,
                         ISSUE_COMMENT = s.ISSUE_COMMENT ,
                         SUBJECTIVITY_ALL_COMPLETE = s.SUBJECTIVITY_ALL_COMPLETE ,
                         EMAIL_DATE_BROKER = s.EMAIL_DATE_BROKER ,
                         NOTES_DUE_DATE = s.NOTES_DUE_DATE ,
                         NOTES_COMPLETED_SENT_DATE = s.NOTES_COMPLETED_SENT_DATE ,
                         ACCOUNTCOORDINATOR = s.ACCOUNTCOORDINATOR ,
                         SUBJECTIVITIES_FOLLOWUP_DATE = s.SUBJECTIVITIES_FOLLOWUP_DATE ,
                         SUBENROLLEESNO = s.SUBENROLLEESNO ,
                         EXP_DATE_GEN_WARRANTIES = s.EXP_DATE_GEN_WARRANTIES ,
                         AwwFlag = s.AwwFlag ,
                         MasterAffiliateFlag = s.MasterAffiliateFlag ,
                         MasterPolicyNumber = s.MasterPolicyNumber ,
                         AwwTiedLimits = s.AwwTiedLimits ,
                         AwwTiedLimitsDetails = s.AwwTiedLimitsDetails ,
                         SHARP_ACCOUNT = s.SHARP_ACCOUNT ,
                         SUBQUOTASHARE = s.SUBQUOTASHARE ,
                         SUBLAYERPCT = s.SUBLAYERPCT ,
                         AUDITABLE_POLICY = s.AUDITABLE_POLICY ,
                         RPG_ACCOUNT = s.RPG_ACCOUNT ,
                         NEW_BUSINESS_RUNOFF = s.NEW_BUSINESS_RUNOFF ,
                         SUBCANCELLATIONDATE = s.SUBCANCELLATIONDATE ,
                         CATEGORY_ONTARIO = s.CATEGORY_ONTARIO ,
                         INDUSTRY_CLASS_ONTARIO = s.INDUSTRY_CLASS_ONTARIO ,
                         INDUSTRY_CLASS_CODE_ONTARIO = s.INDUSTRY_CLASS_CODE_ONTARIO ,
                         INDUSTRY_STD_EXP_TYPE_ONTARIO = s.INDUSTRY_STD_EXP_TYPE_ONTARIO ,
                         EXPOSURE_UNITS_ONTARIO = s.EXPOSURE_UNITS_ONTARIO ,
                         RI_LOSS_COVER_PERCENT = s.RI_LOSS_COVER_PERCENT ,
                         STACKED = s.STACKED ,
                         STACKED_OVER_SUBID = s.STACKED_OVER_SUBID ,
                         MIN_EARN = s.MIN_EARN ,
                         MIN_EARN_PCT = s.MIN_EARN_PCT ,
                         STACKED_OVER_PLCY_NBR = s.STACKED_OVER_PLCY_NBR ,
                         ISO_CLASS_CODE = s.ISO_CLASS_CODE ,
                         ISO_EXPOSURE_BASE_TYPE = s.ISO_EXPOSURE_BASE_TYPE ,
                         EXPOSURE_UNITS_GENERAL_LIABILITY = s.EXPOSURE_UNITS_GENERAL_LIABILITY ,
                         EXPOSURE_UNITS_AUTO_LOCAL_LIGHT = s.EXPOSURE_UNITS_AUTO_LOCAL_LIGHT ,
                         EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM = s.EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_LOCAL_HEAVY = s.EXPOSURE_UNITS_AUTO_LOCAL_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY = s.EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT = s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM = s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY = s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY = s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT = s.EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM = s.EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY = s.EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY = s.EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_PRIVATE_PASS = s.EXPOSURE_UNITS_PRIVATE_PASS ,
                         EXPOSURE_UNITS_BUS = s.EXPOSURE_UNITS_BUS ,
                         EXPOSURE_UNITS_AMBULANCE = s.EXPOSURE_UNITS_AMBULANCE ,
                         EXPOSURE_UNITS_POLICE = s.EXPOSURE_UNITS_POLICE ,
                         EXPOSURE_UNITS_TOTAL_UNITS = s.EXPOSURE_UNITS_TOTAL_UNITS ,
                         HAZARDGROUP = s.HAZARDGROUP ,
                         INDUSTRYCLASS = s.INDUSTRYCLASS ,
                         EARN_FULLY_AT_INCEPTION = s.EARN_FULLY_AT_INCEPTION ,
                         DEREG_Flag = s.DEREG_Flag ,
                         SUBLIMIT45 = s.SUBLIMIT45 ,
                         SUBLIMIT46 = s.SUBLIMIT46 ,
                         SUBLIMIT47 = s.SUBLIMIT47 ,
                         SUBLIMIT48 = s.SUBLIMIT48 ,
                         SUBLIMIT49 = s.SUBLIMIT49 ,
                         SUBLIMIT50 = s.SUBLIMIT50 ,
                         SUBLIMIT51 = s.SUBLIMIT51 ,
                         SUBLIMIT52 = s.SUBLIMIT52 ,
                         SUBLIMIT53 = s.SUBLIMIT53 ,
                         SUBLIMIT54 = s.SUBLIMIT54 ,
                         SUBLIMIT55 = s.SUBLIMIT55 ,
                         SUBLIMIT56 = s.SUBLIMIT56 ,
                         SUBLIMIT57 = s.SUBLIMIT57 ,
                         SUBLIMIT58 = s.SUBLIMIT58 ,
                         SUBLIMIT59 = s.SUBLIMIT59 ,
                         SUBLIMIT60 = s.SUBLIMIT60 ,
                         SUBLIMIT61 = s.SUBLIMIT61 ,
                         SUBLIMIT62 = s.SUBLIMIT62 ,
                         SUBLIMIT63 = s.SUBLIMIT63 ,
                         SUBLIMIT64 = s.SUBLIMIT64 ,
                         SUBLIMIT65 = s.SUBLIMIT65 ,
                         SUBLIMIT66 = s.SUBLIMIT66 ,
                         SUBLIMIT67 = s.SUBLIMIT67 ,
                         SUBLIMIT68 = s.SUBLIMIT68 ,
                         SUBLIMIT69 = s.SUBLIMIT69 ,
                         SUBLIMIT70 = s.SUBLIMIT70 ,
                         SUBLIMIT71 = s.SUBLIMIT71 ,
                         SUBLIMIT72 = s.SUBLIMIT72 ,
                         SUBLIMIT73 = s.SUBLIMIT73 ,
                         SUBLIMIT74 = s.SUBLIMIT74 ,
                         SUBLIMIT75 = s.SUBLIMIT75 ,
                         SUBLIMIT76 = s.SUBLIMIT76 ,
                         SUBLIMIT77 = s.SUBLIMIT77 ,
                         SUBLIMIT78 = s.SUBLIMIT78 ,
                         SUBLIMIT79 = s.SUBLIMIT79 ,
                         SUBLIMIT80 = s.SUBLIMIT80 ,
                         SUBLIMIT81 = s.SUBLIMIT81 ,
                         SUBLIMIT82 = s.SUBLIMIT82 ,
                         SUBLIMIT83 = s.SUBLIMIT83 ,
                         SUBLIMIT84 = s.SUBLIMIT84 ,
                         SUBLIMIT85 = s.SUBLIMIT85 ,
                         SUBLIMIT86 = s.SUBLIMIT86 ,
                         SUBLIMIT87 = s.SUBLIMIT87 ,
                         SUBLIMIT88 = s.SUBLIMIT88 ,
                         SUBLIMIT89 = s.SUBLIMIT89 ,
                         SUBDED21 = s.SUBDED21 ,
                         SUBDED22 = s.SUBDED22 ,
                         SUBDED23 = s.SUBDED23 ,
                         SUBDED24 = s.SUBDED24 ,
                         SUBDED25 = s.SUBDED25 ,
                         SUBDED26 = s.SUBDED26 ,
                         SUBDED27 = s.SUBDED27 ,
                         SUBDED28 = s.SUBDED28 ,
                         SUBDED29 = s.SUBDED29 ,
                         SUBDED30 = s.SUBDED30 ,
                         SUBDED31 = s.SUBDED31 ,
                         SUBDED32 = s.SUBDED32 ,
                         SUBDED33 = s.SUBDED33 ,
                         SUBDED34 = s.SUBDED34 ,
                         SUBDED35 = s.SUBDED35 ,
                         SUBDED36 = s.SUBDED36 ,
                         SUBDED37 = s.SUBDED37 ,
                         SUBDED38 = s.SUBDED38 ,
                         SUBDED39 = s.SUBDED39 ,
                         SUBDED40 = s.SUBDED40 ,
                         SUBDED41 = s.SUBDED41 ,
                         SUBDED42 = s.SUBDED42 ,
                         SUBDED43 = s.SUBDED43 ,
                         SUBDED44 = s.SUBDED44 ,
                         SUBDED45 = s.SUBDED45 ,
                         SUBDED46 = s.SUBDED46 ,
                         SUBDED47 = s.SUBDED47 ,
                         SUBDED48 = s.SUBDED48 ,
                         NON_RENEWABLE_INDICATOR = s.NON_RENEWABLE_INDICATOR ,
                         IPO_INDICATOR = s.IPO_INDICATOR ,
                         STOP_LOSS_INDICATOR = s.STOP_LOSS_INDICATOR ,
                         LARGE_DEDUCTIBLE_PROGRAM = s.LARGE_DEDUCTIBLE_PROGRAM ,
                         GPL_INDICATOR = s.GPL_INDICATOR ,
                         SIR_DEDUCTIBLE_GUARANTEEDCOST = s.SIR_DEDUCTIBLE_GUARANTEEDCOST,
                         CEDENT_CARRIER = s.CEDENT_CARRIER ,
                         SUBCREATEDBY = s.SUBCREATEDBY ,
                         DR_PLCY_NBR = s.DR_PLCY_NBR ,
                         IMBR_CONSTRUCTION_TYPE = s.IMBR_CONSTRUCTION_TYPE ,
                         IMCOP_CONSTRUCTION_TYPE = s.IMCOP_CONSTRUCTION_TYPE ,
                         IMWLL_CONSTRUCTION_TYPE = s.IMWLL_CONSTRUCTION_TYPE ,
                         IMBR_PROTECTION_CLASS = s.IMBR_PROTECTION_CLASS ,
                         IMCOP_PROTECTION_CLASS = s.IMCOP_PROTECTION_CLASS ,
                         IMWLL_PROTECTION_CLASS = s.IMWLL_PROTECTION_CLASS ,
                         DR_SUBRETRODATE = s.DR_SUBRETRODATE ,
                         SUBPRIORPOLICYNO = s.SUBPRIORPOLICYNO ,
                         CANCELLATION_METHOD = s.CANCELLATION_METHOD ,
                         WORKPLACE_HOTLINE = s.WORKPLACE_HOTLINE ,
                         FULL_SRVC_OR_CONTENT_ONLY = s.FULL_SRVC_OR_CONTENT_ONLY ,
                         ACC_NAME = s.ACC_NAME ,
                         ACC_REGION = s.ACC_REGION ,
                         ACC_BRANCH_OFFICE = s.ACC_BRANCH_OFFICE ,
                         ACC_UNDERWRITER = s.ACC_UNDERWRITER ,
                         ACC_STATUS = s.ACC_STATUS ,
                         ACC_ULTIMATE_DISPOSITION = s.ACC_ULTIMATE_DISPOSITION ,
						 renewal_count=s.renewal_count,
						 MaintenancePeriod=s.MaintenancePeriod,
						 TestingPeriod=s.TestingPeriod,
						 WAGE_AND_HOUR_COVERAGE=s.WAGE_AND_HOUR_COVERAGE,
						 WAGE_AND_HOUR_SUBLIMIT=s.WAGE_AND_HOUR_SUBLIMIT,
						 WAGE_AND_HOUR_RETENTION=s.WAGE_AND_HOUR_RETENTION,
						 WAGE_AND_HOUR_START_DATE=s.WAGE_AND_HOUR_START_DATE,
						 WAGE_AND_HOUR_TRAINING_COMPLETE=s.WAGE_AND_HOUR_TRAINING_COMPLETE,
						 WAGE_AND_HOUR_TRAINING_COMPLETION_DATE=s.WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
						 SUBDED49=s.SUBDED49,
						 SUBDED50=s.SUBDED50,
						 SUBDED51=s.SUBDED51,
						 SUBDED52=s.SUBDED52,
						 SUBDED53=s.SUBDED53,
						 SUBDED54=s.SUBDED54,
						 SUBDED55=s.SUBDED55,
						 SUBDED56=s.SUBDED56,
						 SUBDED57=s.SUBDED57,
						 SUBDED58=s.SUBDED58,
						 SUBDED59=s.SUBDED59,
						 SUBDED60=s.SUBDED60,
						 TRIA_ACCEPTED=s.TRIA_ACCEPTED,
						 SUBSIC = s. SUBSIC, 
						 SUBAUDITFREQUENCY = s.SUBAUDITFREQUENCY ,
						 SUBPREMAUDITAPPDATE = s.SUBPREMAUDITAPPDATE ,
						 SUBPREMAUDITBROKERDATE = s.SUBPREMAUDITBROKERDATE ,
						 NumEmployees = s.NumEmployees,
		                 SURPLUS_LINES_HOME_STATE = s.SURPLUS_LINES_HOME_STATE,
		                 SURPLUS_LINES_ENTITY = s.SURPLUS_LINES_ENTITY,
		                 SURPLUS_LINES_NPN = s.SURPLUS_LINES_NPN,
                         IPO_DESPAC_SPAC_REVERSE_MERGER = s.IPO_DESPAC_SPAC_REVERSE_MERGER
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         PLCY_CD ,
                         MSTR_PLCY_CD ,
                         PLCY_ENDRSMNT_NUM ,
                         PLCY_NBR ,
                         PLCY_RENEW_OF ,
                         LAST_UPDT_DT ,
                         AWAC_PCT_SHARE ,
                         COMM_P_1 ,
                         INCEPT__1 ,
                         EXP__1 ,
                         WRTTN_DT ,
                         PLCY_ADMITTED_FLAG ,
                         RECVD_DT ,
                         BOUND_DT ,
                         QUOTE_DT ,
                         PENDLIT_DT ,
                         ICP ,
                         ICP_FLAG ,
                         US_BUSINESS_TYPE ,
                         US_BUSINESS_TYPE_FLAG ,
                         UW__1 ,
                         ADR_LEVEL ,
                         PGM_POL_REVENUE ,
                         PGM_ ,
                         PGM_SECONDARY_CODE ,
                         POL_COUNT_TYPE ,
                         POL_COUNT_NUMBER ,
                         POLICY_SOURCE ,
                         POLICY_SUBPRODUCT ,
                         PGM_PROGRAM_MANAGER ,
                         DR ,
                         DR_PUBLICFLAG ,
                         DR_REINSURANCEONLY ,
                         DR_SUBDEFENSEIVO ,
                         DR_SOURCE ,
                         DR_SUBPROGRAM ,
                         DR_TYPEOFORG ,
                         DR_TYPEOFORGID ,
                         DR_SIDEADIC ,
                         DR_ASPN ,
                         DR_CORECRAFT ,
                         DR_GOALGROUP ,
                         DR_PLANGROUP ,
                         DR_LINEOFBUSINESS ,
                         DR_LEADGROUP ,
                         DR_STATUSCOMMENTS ,
                         DR_SUBMISSIONID ,
                         DRSubAWProductLine ,
                         ACTUARIAL_LOB ,
                         GENIUSEXPIRINGPOLICYNUM ,
                         PolicyProductCategory ,
                         POLICY_HAS_SUBJECTIVITIES ,
                         SUBMARKETCAP ,
                         SUBTOTALASSETS ,
                         SUBTOTALREVENUE ,
                         SUBNYFTZCLASS ,
                         SUBNYFTZCODE ,
                         SURPLUS_LINES_CONTACT_NAME ,
                         SURPLUS_LINES_AGENCY_NAME ,
                         SURPLUS_LINES_ADDRESS_1 ,
                         SURPLUS_LINES_ADDRESS_2 ,
                         SURPLUS_LINES_CITY ,
                         SURPLUS_LINES_STATE ,
                         SURPLUS_LINES_ZIP_CODE ,
                         SURPLUS_LINES_LICENSE_NUMBER ,
                         SURPLUS_LINES_NJ_TRX_NUMBER ,
                         SURPLUS_LINES_NH_EMP_ID_NUMBER ,
                         CONSTRUCTION ,
                         SUBTREATYALLOC ,
                         SUBLIMIT37 ,
                         SUBLIMIT38 ,
                         SUBLIMIT39 ,
                         SUBLIMIT40 ,
                         SUBLIMIT41 ,
                         SUBLIMIT42 ,
                         SUBLIMIT43 ,
                         SUBLIMIT44 ,
                         SUBDED18 ,
                         SUBDED19 ,
                         SUBDED20 ,
                         FACULTATIVE_REINSURANCE ,
                         FACULTATIVE_REINSURANCE2 ,
                         SUBPRODUCTIONSEGMENTID ,
                         SUBPRODUCTIONSEGMENTDESC ,
                         IS_ORIG_BRK ,
                         CERTAINTY_DESC ,
                         WORDING ,
                         DatePolicyDocsIssued ,
                         DatePolicyDocsSentToBroker ,
                         DatePolicyDocsReceivedFromBroker ,
                         SIF_OIF ,
                         BrokerUMR ,
                         NumLawyers ,
                         RenewalNotMatchExpiry ,
                         REINSDESIGNATIONCODE1 ,
                         REINSDESIGNATIONCODE2 ,
                         SUBLIMIT1 ,
                         SUBLIMIT2 ,
                         SUBLIMIT3 ,
                         SUBLIMIT4 ,
                         SUBLIMIT5 ,
                         SUBLIMIT6 ,
                         SUBLIMIT7 ,
                         SUBLIMIT8 ,
                         SUBLIMIT9 ,
                         SUBLIMIT10 ,
                         SUBLIMIT11 ,
                         SUBLIMIT12 ,
                         SUBLIMIT13 ,
                         SUBLIMIT14 ,
                         SUBLIMIT15 ,
                         SUBLIMIT16 ,
                         SUBLIMIT17 ,
                         SUBLIMIT18 ,
                         SUBLIMIT19 ,
                         SUBLIMIT20 ,
                         SUBLIMIT21 ,
                         SUBLIMIT22 ,
                         SUBLIMIT23 ,
                         SUBLIMIT24 ,
                         SUBLIMIT25 ,
                         SUBLIMIT26 ,
                         SUBLIMIT27 ,
                         SUBLIMIT28 ,
                         SUBLIMIT29 ,
                         SUBLIMIT30 ,
                         SUBLIMIT31 ,
                         SUBLIMIT32 ,
                         SUBLIMIT33 ,
                         SUBLIMIT34 ,
                         SUBLIMIT35 ,
                         SUBLIMIT36 ,
                         SUBDED1 ,
                         SUBDED2 ,
                         SUBDED3 ,
                         SUBDED4 ,
                         SUBDED5 ,
                         SUBDED6 ,
                         SUBDED7 ,
                         SUBDED8 ,
                         SUBDED9 ,
                         SUBDED10 ,
                         SUBDED11 ,
                         SUBDED12 ,
                         SUBDED13 ,
                         SUBDED14 ,
                         SUBDED15 ,
                         SUBDED16 ,
                         SUBDED17 ,
                         MIN_QUOTED_PREMIUM ,
                         LLOYDS_LEADER1_CD ,
                         LLOYDS_LEADER1_DESC ,
                         LLOYDS_LEADER2_CD ,
                         LLOYDS_LEADER2_DESC ,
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
                         PROOF_ISSUANCE_DATE ,
                         ISSUANCE_DATE ,
                         MIDTERM_ISSUANCE_DATE ,
                         ISSUE_COMMENT ,
                         SUBJECTIVITY_ALL_COMPLETE ,
                         EMAIL_DATE_BROKER ,
                         NOTES_DUE_DATE ,
                         NOTES_COMPLETED_SENT_DATE ,
                         ACCOUNTCOORDINATOR ,
                         SUBJECTIVITIES_FOLLOWUP_DATE ,
                         SUBENROLLEESNO ,
                         EXP_DATE_GEN_WARRANTIES ,
                         AwwFlag ,
                         MasterAffiliateFlag ,
                         MasterPolicyNumber ,
                         AwwTiedLimits ,
                         AwwTiedLimitsDetails ,
                         SHARP_ACCOUNT ,
                         SUBQUOTASHARE ,
                         SUBLAYERPCT ,
                         AUDITABLE_POLICY ,
                         RPG_ACCOUNT ,
                         NEW_BUSINESS_RUNOFF ,
                         SUBCANCELLATIONDATE ,
                         CATEGORY_ONTARIO ,
                         INDUSTRY_CLASS_ONTARIO ,
                         INDUSTRY_CLASS_CODE_ONTARIO ,
                         INDUSTRY_STD_EXP_TYPE_ONTARIO ,
                         EXPOSURE_UNITS_ONTARIO ,
                         RI_LOSS_COVER_PERCENT ,
                         STACKED ,
                         STACKED_OVER_SUBID ,
                         MIN_EARN ,
                         MIN_EARN_PCT ,
                         STACKED_OVER_PLCY_NBR ,
                         ISO_CLASS_CODE ,
                         ISO_EXPOSURE_BASE_TYPE ,
                         EXPOSURE_UNITS_GENERAL_LIABILITY ,
                         EXPOSURE_UNITS_AUTO_LOCAL_LIGHT ,
                         EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_LOCAL_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY ,
                         EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY ,
                         EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY ,
                         EXPOSURE_UNITS_PRIVATE_PASS ,
                         EXPOSURE_UNITS_BUS ,
                         EXPOSURE_UNITS_AMBULANCE ,
                         EXPOSURE_UNITS_POLICE ,
                         EXPOSURE_UNITS_TOTAL_UNITS ,
                         HAZARDGROUP ,
                         INDUSTRYCLASS ,
                         EARN_FULLY_AT_INCEPTION ,
                         DEREG_Flag ,
                         SUBLIMIT45 ,
                         SUBLIMIT46 ,
                         SUBLIMIT47 ,
                         SUBLIMIT48 ,
                         SUBLIMIT49 ,
                         SUBLIMIT50 ,
                         SUBLIMIT51 ,
                         SUBLIMIT52 ,
                         SUBLIMIT53 ,
                         SUBLIMIT54 ,
                         SUBLIMIT55 ,
                         SUBLIMIT56 ,
                         SUBLIMIT57 ,
                         SUBLIMIT58 ,
                         SUBLIMIT59 ,
                         SUBLIMIT60 ,
                         SUBLIMIT61 ,
                         SUBLIMIT62 ,
                         SUBLIMIT63 ,
                         SUBLIMIT64 ,
                         SUBLIMIT65 ,
                         SUBLIMIT66 ,
                         SUBLIMIT67 ,
                         SUBLIMIT68 ,
                         SUBLIMIT69 ,
                         SUBLIMIT70 ,
                         SUBLIMIT71 ,
                         SUBLIMIT72 ,
                         SUBLIMIT73 ,
                         SUBLIMIT74 ,
                         SUBLIMIT75 ,
                         SUBLIMIT76 ,
                         SUBLIMIT77 ,
                         SUBLIMIT78 ,
                         SUBLIMIT79 ,
                         SUBLIMIT80 ,
                         SUBLIMIT81 ,
                         SUBLIMIT82 ,
                         SUBLIMIT83 ,
                         SUBLIMIT84 ,
                         SUBLIMIT85 ,
                         SUBLIMIT86 ,
                         SUBLIMIT87 ,
                         SUBLIMIT88 ,
                         SUBLIMIT89 ,
                         SUBDED21 ,
                         SUBDED22 ,
                         SUBDED23 ,
                         SUBDED24 ,
                         SUBDED25 ,
                         SUBDED26 ,
                         SUBDED27 ,
                         SUBDED28 ,
                         SUBDED29 ,
                         SUBDED30 ,
                         SUBDED31 ,
                         SUBDED32 ,
                         SUBDED33 ,
                         SUBDED34 ,
                         SUBDED35 ,
                         SUBDED36 ,
                         SUBDED37 ,
                         SUBDED38 ,
                         SUBDED39 ,
                         SUBDED40 ,
                         SUBDED41 ,
                         SUBDED42 ,
                         SUBDED43 ,
                         SUBDED44 ,
                         SUBDED45 ,
                         SUBDED46 ,
                         SUBDED47 ,
                         SUBDED48 ,
                         NON_RENEWABLE_INDICATOR ,
                         IPO_INDICATOR ,
                         STOP_LOSS_INDICATOR ,
                         LARGE_DEDUCTIBLE_PROGRAM ,
                         GPL_INDICATOR ,
                         SIR_DEDUCTIBLE_GUARANTEEDCOST,
                         CEDENT_CARRIER,
                         SUBCREATEDBY,
                         DR_PLCY_NBR,
                         IMBR_CONSTRUCTION_TYPE,
                         IMCOP_CONSTRUCTION_TYPE,
                         IMWLL_CONSTRUCTION_TYPE,
                         IMBR_PROTECTION_CLASS,
                         IMCOP_PROTECTION_CLASS,
                         IMWLL_PROTECTION_CLASS,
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
						 renewal_count,
						 MaintenancePeriod,
						 TestingPeriod,
						 WAGE_AND_HOUR_COVERAGE,
						 WAGE_AND_HOUR_SUBLIMIT,
						 WAGE_AND_HOUR_RETENTION,
						 WAGE_AND_HOUR_START_DATE,
						 WAGE_AND_HOUR_TRAINING_COMPLETE,
						 WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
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
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.PLCY_CD ,
                         s.MSTR_PLCY_CD ,
                         s.PLCY_ENDRSMNT_NUM ,
                         s.PLCY_NBR ,
                         s.PLCY_RENEW_OF ,
                         s.LAST_UPDT_DT ,
                         s.AWAC_PCT_SHARE ,
                         s.COMM_P_1 ,
                         s.INCEPT__1 ,
                         s.EXP__1 ,
                         s.WRTTN_DT ,
                         s.PLCY_ADMITTED_FLAG ,
                         s.RECVD_DT ,
                         s.BOUND_DT ,
                         s.QUOTE_DT ,
                         s.PENDLIT_DT ,
                         s.ICP ,
                         s.ICP_FLAG ,
                         s.US_BUSINESS_TYPE ,
                         s.US_BUSINESS_TYPE_FLAG ,
                         s.UW__1 ,
                         s.ADR_LEVEL ,
                         s.PGM_POL_REVENUE ,
                         s.PGM_ ,
                         s.PGM_SECONDARY_CODE ,
                         s.POL_COUNT_TYPE ,
                         s.POL_COUNT_NUMBER ,
                         s.POLICY_SOURCE ,
                         s.POLICY_SUBPRODUCT ,
                         s.PGM_PROGRAM_MANAGER ,
                         s.DR ,
                         s.DR_PUBLICFLAG ,
                         s.DR_REINSURANCEONLY ,
                         s.DR_SUBDEFENSEIVO ,
                         s.DR_SOURCE ,
                         s.DR_SUBPROGRAM ,
                         s.DR_TYPEOFORG ,
                         s.DR_TYPEOFORGID ,
                         s.DR_SIDEADIC ,
                         s.DR_ASPN ,
                         s.DR_CORECRAFT ,
                         s.DR_GOALGROUP ,
                         s.DR_PLANGROUP ,
                         s.DR_LINEOFBUSINESS ,
                         s.DR_LEADGROUP ,
                         s.DR_STATUSCOMMENTS ,
                         s.DR_SUBMISSIONID ,
                         s.DRSubAWProductLine ,
                         s.ACTUARIAL_LOB ,
                         s.GENIUSEXPIRINGPOLICYNUM ,
                         s.PolicyProductCategory ,
                         s.POLICY_HAS_SUBJECTIVITIES ,
                         s.SUBMARKETCAP ,
                         s.SUBTOTALASSETS ,
                         s.SUBTOTALREVENUE ,
                         s.SUBNYFTZCLASS ,
                         s.SUBNYFTZCODE ,
                         s.SURPLUS_LINES_CONTACT_NAME ,
                         s.SURPLUS_LINES_AGENCY_NAME ,
                         s.SURPLUS_LINES_ADDRESS_1 ,
                         s.SURPLUS_LINES_ADDRESS_2 ,
                         s.SURPLUS_LINES_CITY ,
                         s.SURPLUS_LINES_STATE ,
                         s.SURPLUS_LINES_ZIP_CODE ,
                         s.SURPLUS_LINES_LICENSE_NUMBER ,
                         s.SURPLUS_LINES_NJ_TRX_NUMBER ,
                         s.SURPLUS_LINES_NH_EMP_ID_NUMBER ,
                         s.CONSTRUCTION ,
                         s.SUBTREATYALLOC ,
                         s.SUBLIMIT37 ,
                         s.SUBLIMIT38 ,
                         s.SUBLIMIT39 ,
                         s.SUBLIMIT40 ,
                         s.SUBLIMIT41 ,
                         s.SUBLIMIT42 ,
                         s.SUBLIMIT43 ,
                         s.SUBLIMIT44 ,
                         s.SUBDED18 ,
                         s.SUBDED19 ,
                         s.SUBDED20 ,
                         s.FACULTATIVE_REINSURANCE ,
                         s.FACULTATIVE_REINSURANCE2 ,
                         s.SUBPRODUCTIONSEGMENTID ,
                         s.SUBPRODUCTIONSEGMENTDESC ,
                         s.IS_ORIG_BRK ,
                         s.CERTAINTY_DESC ,
                         s.WORDING ,
                         s.DatePolicyDocsIssued ,
                         s.DatePolicyDocsSentToBroker ,
                         s.DatePolicyDocsReceivedFromBroker ,
                         s.SIF_OIF ,
                         s.BrokerUMR ,
                         s.NumLawyers ,
                         s.RenewalNotMatchExpiry ,
                         s.REINSDESIGNATIONCODE1 ,
                         s.REINSDESIGNATIONCODE2 ,
                         s.SUBLIMIT1 ,
                         s.SUBLIMIT2 ,
                         s.SUBLIMIT3 ,
                         s.SUBLIMIT4 ,
                         s.SUBLIMIT5 ,
                         s.SUBLIMIT6 ,
                         s.SUBLIMIT7 ,
                         s.SUBLIMIT8 ,
                         s.SUBLIMIT9 ,
                         s.SUBLIMIT10 ,
                         s.SUBLIMIT11 ,
                         s.SUBLIMIT12 ,
                         s.SUBLIMIT13 ,
                         s.SUBLIMIT14 ,
                         s.SUBLIMIT15 ,
                         s.SUBLIMIT16 ,
                         s.SUBLIMIT17 ,
                         s.SUBLIMIT18 ,
                         s.SUBLIMIT19 ,
                         s.SUBLIMIT20 ,
                         s.SUBLIMIT21 ,
                         s.SUBLIMIT22 ,
                         s.SUBLIMIT23 ,
                         s.SUBLIMIT24 ,
                         s.SUBLIMIT25 ,
                         s.SUBLIMIT26 ,
                         s.SUBLIMIT27 ,
                         s.SUBLIMIT28 ,
                         s.SUBLIMIT29 ,
                         s.SUBLIMIT30 ,
                         s.SUBLIMIT31 ,
                         s.SUBLIMIT32 ,
                         s.SUBLIMIT33 ,
                         s.SUBLIMIT34 ,
                         s.SUBLIMIT35 ,
                         s.SUBLIMIT36 ,
                         s.SUBDED1 ,
                         s.SUBDED2 ,
                         s.SUBDED3 ,
                         s.SUBDED4 ,
                         s.SUBDED5 ,
                         s.SUBDED6 ,
                         s.SUBDED7 ,
                         s.SUBDED8 ,
                         s.SUBDED9 ,
                         s.SUBDED10 ,
                         s.SUBDED11 ,
                         s.SUBDED12 ,
                         s.SUBDED13 ,
                         s.SUBDED14 ,
                         s.SUBDED15 ,
                         s.SUBDED16 ,
                         s.SUBDED17 ,
                         s.MIN_QUOTED_PREMIUM ,
                         s.LLOYDS_LEADER1_CD ,
                         s.LLOYDS_LEADER1_DESC ,
                         s.LLOYDS_LEADER2_CD ,
                         s.LLOYDS_LEADER2_DESC ,
                         s.PLCY_LIMIT ,
                         s.PLCY_CURR_CD ,
                         s.PLCY_EXCESS ,
                         s.PLCY_EXPOSURE ,
                         s.PLCY_DEDUCTIBLE ,
                         s.PLCY_LIMIT_EXCH_RATE ,
                         s.PLCY_LIMIT_USD ,
                         s.PLCY_EXCESS_USD ,
                         s.PLCY_EXPOSURE_USD ,
                         s.PLCY_DEDUCTIBLE_USD ,
                         s.PROOF_ISSUANCE_DATE ,
                         s.ISSUANCE_DATE ,
                         s.MIDTERM_ISSUANCE_DATE ,
                         s.ISSUE_COMMENT ,
                         s.SUBJECTIVITY_ALL_COMPLETE ,
                         s.EMAIL_DATE_BROKER ,
                         s.NOTES_DUE_DATE ,
                         s.NOTES_COMPLETED_SENT_DATE ,
                         s.ACCOUNTCOORDINATOR ,
                         s.SUBJECTIVITIES_FOLLOWUP_DATE ,
                         s.SUBENROLLEESNO ,
                         s.EXP_DATE_GEN_WARRANTIES ,
                         s.AwwFlag ,
                         s.MasterAffiliateFlag ,
                         s.MasterPolicyNumber ,
                         s.AwwTiedLimits ,
                         s.AwwTiedLimitsDetails ,
                         s.SHARP_ACCOUNT ,
                         s.SUBQUOTASHARE ,
                         s.SUBLAYERPCT ,
                         s.AUDITABLE_POLICY ,
                         s.RPG_ACCOUNT ,
                         s.NEW_BUSINESS_RUNOFF ,
                         s.SUBCANCELLATIONDATE ,
                         s.CATEGORY_ONTARIO ,
                         s.INDUSTRY_CLASS_ONTARIO ,
                         s.INDUSTRY_CLASS_CODE_ONTARIO ,
                         s.INDUSTRY_STD_EXP_TYPE_ONTARIO ,
                         s.EXPOSURE_UNITS_ONTARIO ,
                         s.RI_LOSS_COVER_PERCENT ,
                         s.STACKED ,
                         s.STACKED_OVER_SUBID ,
                         s.MIN_EARN ,
                         s.MIN_EARN_PCT ,
                         s.STACKED_OVER_PLCY_NBR ,
                         s.ISO_CLASS_CODE ,
                         s.ISO_EXPOSURE_BASE_TYPE ,
                         s.EXPOSURE_UNITS_GENERAL_LIABILITY ,
                         s.EXPOSURE_UNITS_AUTO_LOCAL_LIGHT ,
                         s.EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM ,
                         s.EXPOSURE_UNITS_AUTO_LOCAL_HEAVY ,
                         s.EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY ,
                         s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT ,
                         s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM ,
                         s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY ,
                         s.EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY ,
                         s.EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT ,
                         s.EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM ,
                         s.EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY ,
                         s.EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY ,
                         s.EXPOSURE_UNITS_PRIVATE_PASS ,
                         s.EXPOSURE_UNITS_BUS ,
                         s.EXPOSURE_UNITS_AMBULANCE ,
                         s.EXPOSURE_UNITS_POLICE ,
                         s.EXPOSURE_UNITS_TOTAL_UNITS ,
                         s.HAZARDGROUP ,
                         s.INDUSTRYCLASS ,
                         s.EARN_FULLY_AT_INCEPTION ,
                         s.DEREG_Flag ,
                         s.SUBLIMIT45 ,
                         s.SUBLIMIT46 ,
                         s.SUBLIMIT47 ,
                         s.SUBLIMIT48 ,
                         s.SUBLIMIT49 ,
                         s.SUBLIMIT50 ,
                         s.SUBLIMIT51 ,
                         s.SUBLIMIT52 ,
                         s.SUBLIMIT53 ,
                         s.SUBLIMIT54 ,
                         s.SUBLIMIT55 ,
                         s.SUBLIMIT56 ,
                         s.SUBLIMIT57 ,
                         s.SUBLIMIT58 ,
                         s.SUBLIMIT59 ,
                         s.SUBLIMIT60 ,
                         s.SUBLIMIT61 ,
                         s.SUBLIMIT62 ,
                         s.SUBLIMIT63 ,
                         s.SUBLIMIT64 ,
                         s.SUBLIMIT65 ,
                         s.SUBLIMIT66 ,
                         s.SUBLIMIT67 ,
                         s.SUBLIMIT68 ,
                         s.SUBLIMIT69 ,
                         s.SUBLIMIT70 ,
                         s.SUBLIMIT71 ,
                         s.SUBLIMIT72 ,
                         s.SUBLIMIT73 ,
                         s.SUBLIMIT74 ,
                         s.SUBLIMIT75 ,
                         s.SUBLIMIT76 ,
                         s.SUBLIMIT77 ,
                         s.SUBLIMIT78 ,
                         s.SUBLIMIT79 ,
                         s.SUBLIMIT80 ,
                         s.SUBLIMIT81 ,
                         s.SUBLIMIT82 ,
                         s.SUBLIMIT83 ,
                         s.SUBLIMIT84 ,
                         s.SUBLIMIT85 ,
                         s.SUBLIMIT86 ,
                         s.SUBLIMIT87 ,
                         s.SUBLIMIT88 ,
                         s.SUBLIMIT89 ,
                         s.SUBDED21 ,
                         s.SUBDED22 ,
                         s.SUBDED23 ,
                         s.SUBDED24 ,
                         s.SUBDED25 ,
                         s.SUBDED26 ,
                         s.SUBDED27 ,
                         s.SUBDED28 ,
                         s.SUBDED29 ,
                         s.SUBDED30 ,
                         s.SUBDED31 ,
                         s.SUBDED32 ,
                         s.SUBDED33 ,
                         s.SUBDED34 ,
                         s.SUBDED35 ,
                         s.SUBDED36 ,
                         s.SUBDED37 ,
                         s.SUBDED38 ,
                         s.SUBDED39 ,
                         s.SUBDED40 ,
                         s.SUBDED41 ,
                         s.SUBDED42 ,
                         s.SUBDED43 ,
                         s.SUBDED44 ,
                         s.SUBDED45 ,
                         s.SUBDED46 ,
                         s.SUBDED47 ,
                         s.SUBDED48 ,
                         s.NON_RENEWABLE_INDICATOR ,
                         s.IPO_INDICATOR ,
                         s.STOP_LOSS_INDICATOR ,
                         s.LARGE_DEDUCTIBLE_PROGRAM ,
                         s.GPL_INDICATOR ,
                         s.SIR_DEDUCTIBLE_GUARANTEEDCOST,
                         s.CEDENT_CARRIER,
                         s.SUBCREATEDBY,
                         s.DR_PLCY_NBR,
                         s.IMBR_CONSTRUCTION_TYPE,
                         s.IMCOP_CONSTRUCTION_TYPE,
                         s.IMWLL_CONSTRUCTION_TYPE,
                         s.IMBR_PROTECTION_CLASS,
                         s.IMCOP_PROTECTION_CLASS,
                         s.IMWLL_PROTECTION_CLASS,
                         s.DR_SUBRETRODATE,
                         s.SUBPRIORPOLICYNO,
                         s.CANCELLATION_METHOD,
                         s.WORKPLACE_HOTLINE,
                         s.FULL_SRVC_OR_CONTENT_ONLY,
                         s.ACC_NAME,
                         s.ACC_REGION,
                         s.ACC_BRANCH_OFFICE,
                         s.ACC_UNDERWRITER,
                         s.ACC_STATUS,
                         s.ACC_ULTIMATE_DISPOSITION,
						 s.renewal_count,
 						 s.MaintenancePeriod,
						 s.TestingPeriod,
						 s.WAGE_AND_HOUR_COVERAGE,
						 s.WAGE_AND_HOUR_SUBLIMIT,
						 s.WAGE_AND_HOUR_RETENTION,
						 s.WAGE_AND_HOUR_START_DATE,
						 s.WAGE_AND_HOUR_TRAINING_COMPLETE,
						 s.WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
						 s.SUBDED49,
						 s.SUBDED50,
						 s.SUBDED51,
						 s.SUBDED52,
						 s.SUBDED53,
						 s.SUBDED54,
						 s.SUBDED55,
						 s.SUBDED56,
						 s.SUBDED57,
						 s.SUBDED58,
						 s.SUBDED59,
						 s.SUBDED60,
						 s.TRIA_ACCEPTED,
						 s.SUBSIC, 
						 s.SUBAUDITFREQUENCY,
						 s.SUBPREMAUDITAPPDATE,
						 s.SUBPREMAUDITBROKERDATE,
						 s.NumEmployees,
		                 s.SURPLUS_LINES_HOME_STATE,
		                 s.SURPLUS_LINES_ENTITY,
		                 s.SURPLUS_LINES_NPN,
                         s.IPO_DESPAC_SPAC_REVERSE_MERGER
                       );

        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/
        
		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
