-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_plcy_from_dbo


CREATE PROCEDURE rekey.usp_load_cognos_att_plcy_from_dbo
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

    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

  /* DELETE SAME RECORDS FROM edw_preprod.cognos.att_mstr_plcy */
	DELETE plcy--SELECT count(1) 
	FROM  edw_preprod.cognos.att_mstr_plcy plcy
	INNER JOIN rekey.cognos_att_plcy_Genius rekey
		ON plcy.BE_ID = rekey.BE_ID
	WHERE plcy.source_key = 2
		AND rekey.END_DATE = '9999-12-31 00:00:00.000'	
  
  /* EXPIRE OLD GENIUS DATA */
	UPDATE plcy
  SET END_DATE = @v_process_start_datetime
  --SELECT count(1) 
	FROM  edw_preprod.cognos.att_plcy plcy
	INNER JOIN rekey.cognos_att_plcy_Genius rekey
		ON plcy.att_plcy_key =rekey.att_plcy_key
	WHERE plcy.source_key = 2
		AND plcy.END_DATE = '9999-12-31 00:00:00.000'

	DECLARE @RowNumberSeed int
	SELECT @RowNumberSeed = MAX(be_id) FROM edw_preprod.cognos.att_plcy
	/* INSERT NEW GENIUS DATA */
	INSERT INTO [cognos].[att_plcy](
	[be_id]
			   ,[plcy_cd]
			   ,[be_name]
			   ,[mstr_plcy_cd]
			   ,[plcy_endrsmnt_num]
			   ,[plcy_nbr]
			   ,[plcy_renew_of]
			   ,[last_updt_dt]
			   ,[awac_pct_share]
			   ,[comm_p_1]
			   ,[incept__1]
			   ,[exp__1]
			   ,[wrttn_dt]
			   ,[plcy_admitted_flag]
			   ,[recvd_dt]
			   ,[bound_dt]
			   ,[quote_dt]
			   ,[pendlit_dt]
			   ,[icp]
			   ,[icp_flag]
			   ,[us_business_type]
			   ,[us_business_type_flag]
			   ,[uw__1]
			   ,[adr_level]
			   ,[pgm_pol_revenue]
			   ,[pgm_]
			   ,[pgm_secondary_code]
			   ,[pol_count_type]
			   ,[pol_count_number]
			   ,[policy_source]
			   ,[policy_subproduct]
			   ,[pgm_program_manager]
			   ,[dr]
			   ,[dr_publicflag]
			   ,[dr_reinsuranceonly]
			   ,[dr_subdefenseivo]
			   ,[dr_source]
			   ,[dr_subprogram]
			   ,[dr_typeoforg]
			   ,[dr_typeoforgid]
			   ,[dr_sideadic]
			   ,[dr_aspn]
			   ,[dr_corecraft]
			   ,[dr_goalgroup]
			   ,[dr_plangroup]
			   ,[dr_lineofbusiness]
			   ,[dr_leadgroup]
			   ,[dr_statuscomments]
			   ,[dr_submissionid]
			   ,[SIF_OIF]
			   ,[start_date]
			   ,[end_date]
			   ,[insert_batch_key]
			   ,[modify_batch_key]
			   ,[update_mpd]
			   ,[source_key]
			   ,[hash_value]
			   ,[old_be_id]
			   ,[MaintenancePeriod]
			   ,[TestingPeriod]
			   ,[renewal_count]
			   ,[ACTUARIAL_LOB]
			   ,[DRSubAWProductLine]
			   ,[GENIUSEXPIRINGPOLICYNUM]
			   ,[POLICY_HAS_SUBJECTIVITIES]
			   ,[SUBMARKETCAP]
			   ,[SUBTOTALASSETS]
			   ,[SUBTOTALREVENUE]
			   ,[SUBNYFTZCLASS]
			   ,[SUBNYFTZCODE]
			   ,[SURPLUS_LINES_CONTACT_NAME]
			   ,[SURPLUS_LINES_AGENCY_NAME]
			   ,[SURPLUS_LINES_ADDRESS_1]
			   ,[SURPLUS_LINES_ADDRESS_2]
			   ,[SURPLUS_LINES_CITY]
			   ,[SURPLUS_LINES_STATE]
			   ,[SURPLUS_LINES_ZIP_CODE]
			   ,[SURPLUS_LINES_LICENSE_NUMBER]
			   ,[SURPLUS_LINES_NJ_TRX_NUMBER]
			   ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
			   ,[CONSTRUCTION]
			   ,[SUBTREATYALLOC]
			   ,[SUBLIMIT37]
			   ,[SUBLIMIT38]
			   ,[SUBLIMIT39]
			   ,[SUBLIMIT40]
			   ,[SUBLIMIT41]
			   ,[SUBLIMIT42]
			   ,[SUBLIMIT43]
			   ,[SUBLIMIT44]
			   ,[SUBDED18]
			   ,[SUBDED19]
			   ,[SUBDED20]
			   ,[FACULTATIVE_REINSURANCE]
			   ,[FACULTATIVE_REINSURANCE2]
			   ,[SUBPRODUCTIONSEGMENTID]
			   ,[SUBPRODUCTIONSEGMENTDESC]
			   ,[REINSDESIGNATIONCODE1]
			   ,[REINSDESIGNATIONCODE2]
			   ,[SUBLIMIT1]
			   ,[SUBLIMIT2]
			   ,[SUBLIMIT3]
			   ,[SUBLIMIT4]
			   ,[SUBLIMIT5]
			   ,[SUBLIMIT6]
			   ,[SUBLIMIT7]
			   ,[SUBLIMIT8]
			   ,[SUBLIMIT9]
			   ,[SUBLIMIT10]
			   ,[SUBLIMIT11]
			   ,[SUBLIMIT12]
			   ,[SUBLIMIT13]
			   ,[SUBLIMIT14]
			   ,[SUBLIMIT15]
			   ,[SUBLIMIT16]
			   ,[SUBLIMIT17]
			   ,[SUBLIMIT18]
			   ,[SUBLIMIT19]
			   ,[SUBLIMIT20]
			   ,[SUBLIMIT21]
			   ,[SUBLIMIT22]
			   ,[SUBLIMIT23]
			   ,[SUBLIMIT24]
			   ,[SUBLIMIT25]
			   ,[SUBLIMIT26]
			   ,[SUBLIMIT27]
			   ,[SUBLIMIT28]
			   ,[SUBLIMIT29]
			   ,[SUBLIMIT30]
			   ,[SUBLIMIT31]
			   ,[SUBLIMIT32]
			   ,[SUBLIMIT33]
			   ,[SUBLIMIT34]
			   ,[SUBLIMIT35]
			   ,[SUBLIMIT36]
			   ,[SUBDED1]
			   ,[SUBDED2]
			   ,[SUBDED3]
			   ,[SUBDED4]
			   ,[SUBDED5]
			   ,[SUBDED6]
			   ,[SUBDED7]
			   ,[SUBDED8]
			   ,[SUBDED9]
			   ,[SUBDED10]
			   ,[SUBDED11]
			   ,[SUBDED12]
			   ,[SUBDED13]
			   ,[SUBDED14]
			   ,[SUBDED15]
			   ,[SUBDED16]
			   ,[SUBDED17]
			   ,[MIN_QUOTED_PREMIUM]
			   ,[PROOF_ISSUANCE_DATE]
			   ,[ISSUANCE_DATE]
			   ,[MIDTERM_ISSUANCE_DATE]
			   ,[ISSUE_COMMENT]
			   ,[SUBJECTIVITY_ALL_COMPLETE]
			   ,[EMAIL_DATE_BROKER]
			   ,[NOTES_DUE_DATE]
			   ,[NOTES_COMPLETED_SENT_DATE]
			   ,[ACCOUNTCOORDINATOR]
			   ,[SUBJECTIVITIES_FOLLOWUP_DATE]
			   ,[SUBENROLLEESNO]
			   ,[EXP_DATE_GEN_WARRANTIES]
			   ,[SHARP_ACCOUNT]
			   ,[SUBQUOTASHARE]
			   ,[SUBLAYERPCT]
			   ,[AUDITABLE_POLICY]
			   ,[RPG_ACCOUNT]
			   ,[NEW_BUSINESS_RUNOFF]
			   ,[SUBCANCELLATIONDATE]
			   ,[CATEGORY_ONTARIO]
			   ,[INDUSTRY_CLASS_ONTARIO]
			   ,[INDUSTRY_CLASS_CODE_ONTARIO]
			   ,[INDUSTRY_STD_EXP_TYPE_ONTARIO]
			   ,[EXPOSURE_UNITS_ONTARIO]
			   ,[STACKED]
			   ,[STACKED_OVER_SUBID]
			   ,[MIN_EARN]
			   ,[MIN_EARN_PCT]
			   ,[HAZARDGROUP]
			   ,[INDUSTRYCLASS]
			   ,[EARN_FULLY_AT_INCEPTION]
			   ,[SUBLIMIT45]
			   ,[SUBLIMIT46]
			   ,[SUBLIMIT47]
			   ,[SUBLIMIT48]
			   ,[SUBLIMIT49]
			   ,[SUBLIMIT50]
			   ,[SUBLIMIT51]
			   ,[SUBLIMIT52]
			   ,[SUBLIMIT53]
			   ,[SUBLIMIT54]
			   ,[SUBLIMIT55]
			   ,[SUBLIMIT56]
			   ,[SUBLIMIT57]
			   ,[SUBLIMIT58]
			   ,[SUBLIMIT59]
			   ,[SUBLIMIT60]
			   ,[SUBLIMIT61]
			   ,[SUBLIMIT62]
			   ,[SUBLIMIT63]
			   ,[SUBLIMIT64]
			   ,[SUBLIMIT65]
			   ,[SUBLIMIT66]
			   ,[SUBLIMIT67]
			   ,[SUBLIMIT68]
			   ,[SUBLIMIT69]
			   ,[SUBLIMIT70]
			   ,[SUBLIMIT71]
			   ,[SUBLIMIT72]
			   ,[SUBLIMIT73]
			   ,[SUBLIMIT74]
			   ,[SUBLIMIT75]
			   ,[SUBLIMIT76]
			   ,[SUBLIMIT77]
			   ,[SUBLIMIT78]
			   ,[SUBLIMIT79]
			   ,[SUBLIMIT80]
			   ,[SUBLIMIT81]
			   ,[SUBLIMIT82]
			   ,[SUBLIMIT83]
			   ,[SUBLIMIT84]
			   ,[SUBLIMIT85]
			   ,[SUBLIMIT86]
			   ,[SUBLIMIT87]
			   ,[SUBLIMIT88]
			   ,[SUBLIMIT89]
			   ,[SUBDED21]
			   ,[SUBDED22]
			   ,[SUBDED23]
			   ,[SUBDED24]
			   ,[SUBDED25]
			   ,[SUBDED26]
			   ,[SUBDED27]
			   ,[SUBDED28]
			   ,[SUBDED29]
			   ,[SUBDED30]
			   ,[SUBDED31]
			   ,[SUBDED32]
			   ,[SUBDED33]
			   ,[SUBDED34]
			   ,[SUBDED35]
			   ,[SUBDED36]
			   ,[SUBDED37]
			   ,[SUBDED38]
			   ,[SUBDED39]
			   ,[SUBDED40]
			   ,[SUBDED41]
			   ,[SUBDED42]
			   ,[SUBDED43]
			   ,[SUBDED44]
			   ,[SUBDED45]
			   ,[SUBDED46]
			   ,[SUBDED47]
			   ,[SUBDED48]
			   ,[NON_RENEWABLE_INDICATOR]
			   ,[STOP_LOSS_INDICATOR]
			   ,[CEDENT_CARRIER]
			   ,[SUBCREATEDBY]
			   ,[DR_PLCY_NBR]
			   ,[DR_SUBRETRODATE]
			   ,[SUBPRIORPOLICYNO]
			   ,[CANCELLATION_METHOD]
			   ,[WORKPLACE_HOTLINE]
			   ,[FULL_SRVC_OR_CONTENT_ONLY]
			   ,[ACC_NAME]
			   ,[ACC_REGION]
			   ,[ACC_BRANCH_OFFICE]
			   ,[ACC_UNDERWRITER]
			   ,[ACC_STATUS]
			   ,[ACC_ULTIMATE_DISPOSITION]
			   ,[SUBDED49]
			   ,[SUBDED50]
			   ,[SUBDED51]
			   ,[SUBDED52]
			   ,[SUBDED53]
			   ,[SUBDED54]
			   ,[SUBDED55]
			   ,[SUBDED56]
			   ,[SUBDED57]
			   ,[SUBDED58]
			   ,[SUBDED59]
			   ,[SUBDED60]
			   ,[TRIA_ACCEPTED]
			   ,[ISO_CLASS_CODE]
			   ,[ISO_EXPOSURE_BASE_TYPE]
			   ,[EXPOSURE_UNITS_GENERAL_LIABILITY]
			   ,[EXPOSURE_UNITS_AUTO_LOCAL_LIGHT]
			   ,[EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM]
			   ,[EXPOSURE_UNITS_AUTO_LOCAL_HEAVY]
			   ,[EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY]
			   ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT]
			   ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM]
			   ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY]
			   ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY]
			   ,[EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT]
			   ,[EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM]
			   ,[EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY]
			   ,[EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY]
			   ,[EXPOSURE_UNITS_PRIVATE_PASS]
			   ,[EXPOSURE_UNITS_BUS]
			   ,[EXPOSURE_UNITS_AMBULANCE]
			   ,[EXPOSURE_UNITS_POLICE]
			   ,[EXPOSURE_UNITS_TOTAL_UNITS]
			   ,[WAGE_AND_HOUR_COVERAGE]
			   ,[WAGE_AND_HOUR_SUBLIMIT]
			   ,[WAGE_AND_HOUR_RETENTION]
			   ,[WAGE_AND_HOUR_START_DATE]
			   ,[WAGE_AND_HOUR_TRAINING_COMPLETE]
			   ,[WAGE_AND_HOUR_TRAINING_COMPLETION_DATE]
			   ,[STACKED_OVER_PLCY_NBR]
			   ,[DEREG_Flag]
			   ,[DatePolicyDocsIssued]
			   ,[DatePolicyDocsReceivedFromBroker]
			   ,[IPO_INDICATOR]
			   ,[GPL_INDICATOR]
			   ,[LARGE_DEDUCTIBLE_PROGRAM]
			   ,[SIR_DEDUCTIBLE_GUARANTEEDCOST]
			   ,[NumLawyers]
			   ,[IMBR_CONSTRUCTION_TYPE]
			   ,[IMCOP_CONSTRUCTION_TYPE]
			   ,[IMWLL_CONSTRUCTION_TYPE]
			   ,[IMBR_PROTECTION_CLASS]
			   ,[IMCOP_PROTECTION_CLASS]
			   ,[IMWLL_PROTECTION_CLASS]
			   ,[SUBSIC]
			   ,[SUBAUDITFREQUENCY]
			   ,[SUBPREMAUDITAPPDATE]
			   ,[SUBPREMAUDITBROKERDATE]
			   )
           
    SELECT  
		--ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
    (@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
--		BE_CD,
--		BE_NAME,
[plcy_cd]
           ,[be_name]
           ,[mstr_plcy_cd]
           ,[plcy_endrsmnt_num]
           ,[plcy_nbr]
           ,[plcy_renew_of]
           ,[last_updt_dt]
           ,[awac_pct_share]
           ,[comm_p_1]
           ,[incept__1]
           ,[exp__1]
           ,[wrttn_dt]
           ,[plcy_admitted_flag]
           ,[recvd_dt]
           ,[bound_dt]
           ,[quote_dt]
           ,[pendlit_dt]
           ,[icp]
           ,[icp_flag]
           ,[us_business_type]
           ,[us_business_type_flag]
           ,[uw__1]
           ,[adr_level]
           ,[pgm_pol_revenue]
           ,[pgm_]
           ,[pgm_secondary_code]
           ,[pol_count_type]
           ,[pol_count_number]
           ,[policy_source]
           ,[policy_subproduct]
           ,[pgm_program_manager]
           ,[dr]
           ,[dr_publicflag]
           ,[dr_reinsuranceonly]
           ,[dr_subdefenseivo]
           ,[dr_source]
           ,[dr_subprogram]
           ,[dr_typeoforg]
           ,[dr_typeoforgid]
           ,[dr_sideadic]
           ,[dr_aspn]
           ,[dr_corecraft]
           ,[dr_goalgroup]
           ,[dr_plangroup]
           ,[dr_lineofbusiness]
           ,[dr_leadgroup]
           ,[dr_statuscomments]
           ,[dr_submissionid]
           ,[SIF_OIF]
           ,[start_date]
           ,[end_date]
           ,[insert_batch_key]
           ,[modify_batch_key]
           ,[update_mpd]
           ,[source_key],
        SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1', 
								( be_name 
                                + CAST(ISNULL(MSTR_PLCY_CD, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PLCY_ENDRSMNT_NUM, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(MasterEndorsementStartDate, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(MasterEndorsementEndDate, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Kalido_TransactionDateTime, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PLCY_NBR, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PLCY_RENEW_OF, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(LAST_UPDT_DT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(AWAC_PCT_SHARE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(COMM_P_1, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(ReasonCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(CancellationTermsCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(ProductCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyTermCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyFormCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(BranchCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyCoverageTypeCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(InwardOutwardCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyTypeCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(NewRenewalCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(InstallmentFrequencyCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyStatusCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyRecordTypeCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(CountryOfOriginCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(NoOfInstallmentsCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Employee_UnderwriterCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Employee_UACode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(BrokerContact_BrokerCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(BrokerContact_OrigBrokerCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_BrokerCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_InsuredCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_AssuredCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_ReAssuredCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_RSCBrokerCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Company_OriginatingBrokerCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(CompanyCaptiveCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(LOBCode, 0) AS VARCHAR(255))
								+ CAST(ISNULL(INCEPT__1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(EXP__1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(WRTTN_DT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(UW__1, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PolicyInternalStatusCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PLCY_RENEW_BUS_CD, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PLCY_ASSMD_DIRECT_CD, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(DEPT_CD, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SKELETON_CD, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(AUTH_CD, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(RECVD_DT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(BOUND_DT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(QUOTE_DT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PENDLIT_DT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(LineOfBusinessCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(PUCCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SectionCode, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(FET_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Other_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Tax_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(Comm_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(RSC_Comm_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(RI_Override_Percent, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(IPT_Tax_Flat_Amount, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(HQ_State, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(HQ_Country, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(HQ_Region, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(LossAdjusterCode, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PLCY_ADMITTED_FLAG, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ICP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ICP_FLAG, 0) AS VARCHAR(255))
								+ CAST(ISNULL(US_BUSINESS_TYPE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(US_BUSINESS_TYPE_FLAG, 0) AS VARCHAR(255))
								+ CAST(ISNULL(POL_COUNT_TYPE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(POL_COUNT_NUMBER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ADR_LEVEL, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PGM_POL_REVENUE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PGM_, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PGM_SECONDARY_CODE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(POLICY_SOURCE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(POLICY_SUBPRODUCT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_PUBLICFLAG, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_REINSURANCEONLY, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_SUBDEFENSEIVO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_SOURCE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_SUBPROGRAM, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_TYPEOFORG, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_TYPEOFORGID, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_SIDEADIC, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_ASPN, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_CORECRAFT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_GOALGROUP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_PLANGROUP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_LINEOFBUSINESS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_LEADGROUP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_STATUSCOMMENTS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DR_SUBMISSIONID, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PGM_PROGRAM_MANAGER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ACTUARIAL_LOB, 0) AS VARCHAR(255))
								+ CAST(ISNULL(DRSubAWProductLine, 0) AS VARCHAR(255))
								+ CAST(ISNULL(GENIUSEXPIRINGPOLICYNUM, 0) AS VARCHAR(255))
								+ CAST(ISNULL(POLICY_HAS_SUBJECTIVITIES, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBMARKETCAP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBTOTALASSETS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBTOTALREVENUE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBNYFTZCLASS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBNYFTZCODE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_CONTACT_NAME, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_AGENCY_NAME, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_ADDRESS_1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_ADDRESS_2, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_CITY, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_STATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_ZIP_CODE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_LICENSE_NUMBER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_NJ_TRX_NUMBER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SURPLUS_LINES_NH_EMP_ID_NUMBER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(CONSTRUCTION, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPREMOPSATTACH, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPREMOPSPRIMARYLIMIT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPRODUCTSATTACH, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPRODUCTSPRIMARYLIMIT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBAUTOATTACH, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBAUTOPRIMARYLIMIT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBTREATYALLOC, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPOLLUTIONATTACH, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(SUBPOLLUTIONPRIMARYLIMIT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT37, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT38, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT39, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT40, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT41, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT42, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT43, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT44, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED18, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED19, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED20, 0) AS VARCHAR(255))
								+ CAST(ISNULL(FACULTATIVE_REINSURANCE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(FACULTATIVE_REINSURANCE2, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBPRODUCTIONSEGMENTID, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBPRODUCTIONSEGMENTDESC, 0) AS VARCHAR(255))
								+ CAST(ISNULL(REINSDESIGNATIONCODE1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(REINSDESIGNATIONCODE2, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT2, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT3, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT4, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT5, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT6, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT7, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT8, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT9, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT10, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT11, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT12, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT13, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT14, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT15, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT16, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT17, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT18, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT19, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT20, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT21, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT22, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT23, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT24, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT25, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT26, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT27, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT28, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT29, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT30, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT31, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT32, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT33, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT34, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT35, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT36, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED2, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED3, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED4, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED5, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED6, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED7, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED8, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED9, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED10, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED11, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED12, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED13, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED14, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED15, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED16, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED17, 0) AS VARCHAR(255))
								+ CAST(ISNULL(MIN_QUOTED_PREMIUM, 0) AS VARCHAR(255))
								+ CAST(ISNULL(PROOF_ISSUANCE_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ISSUANCE_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(MIDTERM_ISSUANCE_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ISSUE_COMMENT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBJECTIVITY_ALL_COMPLETE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(EMAIL_DATE_BROKER, 0) AS VARCHAR(255))
								+ CAST(ISNULL(NOTES_DUE_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(NOTES_COMPLETED_SENT_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(ACCOUNTCOORDINATOR, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBJECTIVITIES_FOLLOWUP_DATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBENROLLEESNO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(EXP_DATE_GEN_WARRANTIES, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SHARP_ACCOUNT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBQUOTASHARE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLAYERPCT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(AUDITABLE_POLICY, 0) AS VARCHAR(255))
								+ CAST(ISNULL(RPG_ACCOUNT, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(ORIGINAL_CURRENCY_CODE, 0) AS VARCHAR(255))
								--+ CAST(ISNULL(EXCHANGE_RATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(NEW_BUSINESS_RUNOFF, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBCANCELLATIONDATE, 0) AS VARCHAR(255))
								+ CAST(ISNULL(CATEGORY_ONTARIO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(INDUSTRY_CLASS_ONTARIO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(INDUSTRY_CLASS_CODE_ONTARIO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(INDUSTRY_STD_EXP_TYPE_ONTARIO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(EXPOSURE_UNITS_ONTARIO, 0) AS VARCHAR(255))
								+ CAST(ISNULL(STACKED, 0) AS VARCHAR(255))
								+ CAST(ISNULL(STACKED_OVER_SUBID, 0) AS VARCHAR(255))
								+ CAST(ISNULL(MIN_EARN, 0) AS VARCHAR(255))
								+ CAST(ISNULL(MIN_EARN_PCT, 0) AS VARCHAR(255))
								+ CAST(ISNULL(HAZARDGROUP, 0) AS VARCHAR(255))
								+ CAST(ISNULL(INDUSTRYCLASS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(EARN_FULLY_AT_INCEPTION, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT45, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT46, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT47, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT48, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT49, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT50, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT51, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT52, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT53, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT54, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT55, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT56, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT57, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT58, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT59, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT60, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT61, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT62, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT63, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT64, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT65, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT66, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT67, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT68, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT69, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT70, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT71, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT72, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT73, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT74, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT75, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT76, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT77, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT78, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT79, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT80, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT81, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT82, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT83, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT84, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT85, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT86, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT87, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT88, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBLIMIT89, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED21, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED22, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED23, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED24, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED25, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED26, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED27, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED28, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED29, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED30, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED31, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED32, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED33, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED34, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED35, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED36, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED37, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED38, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED39, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED40, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED41, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED42, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED43, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED44, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED45, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED46, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED47, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBDED48, 0) AS VARCHAR(255))
								+ CAST(ISNULL(NON_RENEWABLE_INDICATOR, 0) AS VARCHAR(255))
								+ CAST(ISNULL(STOP_LOSS_INDICATOR, 0) AS VARCHAR(255)) 
								+ CAST(ISNULL(SIF_OIF, 0) AS VARCHAR(255))
								+ CAST(ISNULL(MaintenancePeriod, 0) AS VARCHAR(255))
								+ CAST(ISNULL(TestingPeriod, 0) AS VARCHAR(255)) 
								+ CAST(ISNULL(renewal_count, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(CEDENT_CARRIER, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBCREATEDBY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(DR_PLCY_NBR, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(DR_SUBRETRODATE, '1/1/1800') AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBPRIORPOLICYNO, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(CANCELLATION_METHOD, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WORKPLACE_HOTLINE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(FULL_SRVC_OR_CONTENT_ONLY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_NAME, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_REGION, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_BRANCH_OFFICE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_UNDERWRITER, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_STATUS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ACC_ULTIMATE_DISPOSITION, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED49, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED50, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED51, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED52, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED53, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED54, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED55, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED56, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED57, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED58, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED59, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SUBDED60, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(TRIA_ACCEPTED, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ISO_CLASS_CODE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(ISO_EXPOSURE_BASE_TYPE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_GENERAL_LIABILITY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LOCAL_LIGHT, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LOCAL_HEAVY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY, 0) AS VARCHAR(255))							
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_PRIVATE_PASS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_BUS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_AMBULANCE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_POLICE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(EXPOSURE_UNITS_TOTAL_UNITS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_COVERAGE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_SUBLIMIT, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_RETENTION, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_START_DATE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_TRAINING_COMPLETE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(WAGE_AND_HOUR_TRAINING_COMPLETION_DATE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(STACKED_OVER_PLCY_NBR, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(DEREG_Flag, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(DatePolicyDocsIssued, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(DatePolicyDocsReceivedFromBroker, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IPO_INDICATOR, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(GPL_INDICATOR, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(LARGE_DEDUCTIBLE_PROGRAM, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(SIR_DEDUCTIBLE_GUARANTEEDCOST, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(NumLawyers, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMBR_CONSTRUCTION_TYPE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMCOP_CONSTRUCTION_TYPE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMWLL_CONSTRUCTION_TYPE, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMBR_PROTECTION_CLASS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMCOP_PROTECTION_CLASS, 0) AS VARCHAR(255)) 								
								+ CAST(ISNULL(IMWLL_PROTECTION_CLASS, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBSIC, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBAUDITFREQUENCY, 0) AS VARCHAR(255))
								+ CAST(ISNULL(SUBPREMAUDITAPPDATE, '1/1/1800') AS VARCHAR(255)) 
								+ CAST(ISNULL(SUBPREMAUDITBROKERDATE, '1/1/1800') AS VARCHAR(255)) 								
								))),
                      		3, 32) AS hash_value
           --,[hash_value]
           ,[old_be_id]
           ,[MaintenancePeriod]
           ,[TestingPeriod]
           ,[renewal_count]
           ,[ACTUARIAL_LOB]
           ,[DRSubAWProductLine]
           ,[GENIUSEXPIRINGPOLICYNUM]
           ,[POLICY_HAS_SUBJECTIVITIES]
           ,[SUBMARKETCAP]
           ,[SUBTOTALASSETS]
           ,[SUBTOTALREVENUE]
           ,[SUBNYFTZCLASS]
           ,[SUBNYFTZCODE]
           ,[SURPLUS_LINES_CONTACT_NAME]
           ,[SURPLUS_LINES_AGENCY_NAME]
           ,[SURPLUS_LINES_ADDRESS_1]
           ,[SURPLUS_LINES_ADDRESS_2]
           ,[SURPLUS_LINES_CITY]
           ,[SURPLUS_LINES_STATE]
           ,[SURPLUS_LINES_ZIP_CODE]
           ,[SURPLUS_LINES_LICENSE_NUMBER]
           ,[SURPLUS_LINES_NJ_TRX_NUMBER]
           ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
           ,[CONSTRUCTION]
           ,[SUBTREATYALLOC]
           ,[SUBLIMIT37]
           ,[SUBLIMIT38]
           ,[SUBLIMIT39]
           ,[SUBLIMIT40]
           ,[SUBLIMIT41]
           ,[SUBLIMIT42]
           ,[SUBLIMIT43]
           ,[SUBLIMIT44]
           ,[SUBDED18]
           ,[SUBDED19]
           ,[SUBDED20]
           ,[FACULTATIVE_REINSURANCE]
           ,[FACULTATIVE_REINSURANCE2]
           ,[SUBPRODUCTIONSEGMENTID]
           ,[SUBPRODUCTIONSEGMENTDESC]
           ,[REINSDESIGNATIONCODE1]
           ,[REINSDESIGNATIONCODE2]
           ,[SUBLIMIT1]
           ,[SUBLIMIT2]
           ,[SUBLIMIT3]
           ,[SUBLIMIT4]
           ,[SUBLIMIT5]
           ,[SUBLIMIT6]
           ,[SUBLIMIT7]
           ,[SUBLIMIT8]
           ,[SUBLIMIT9]
           ,[SUBLIMIT10]
           ,[SUBLIMIT11]
           ,[SUBLIMIT12]
           ,[SUBLIMIT13]
           ,[SUBLIMIT14]
           ,[SUBLIMIT15]
           ,[SUBLIMIT16]
           ,[SUBLIMIT17]
           ,[SUBLIMIT18]
           ,[SUBLIMIT19]
           ,[SUBLIMIT20]
           ,[SUBLIMIT21]
           ,[SUBLIMIT22]
           ,[SUBLIMIT23]
           ,[SUBLIMIT24]
           ,[SUBLIMIT25]
           ,[SUBLIMIT26]
           ,[SUBLIMIT27]
           ,[SUBLIMIT28]
           ,[SUBLIMIT29]
           ,[SUBLIMIT30]
           ,[SUBLIMIT31]
           ,[SUBLIMIT32]
           ,[SUBLIMIT33]
           ,[SUBLIMIT34]
           ,[SUBLIMIT35]
           ,[SUBLIMIT36]
           ,[SUBDED1]
           ,[SUBDED2]
           ,[SUBDED3]
           ,[SUBDED4]
           ,[SUBDED5]
           ,[SUBDED6]
           ,[SUBDED7]
           ,[SUBDED8]
           ,[SUBDED9]
           ,[SUBDED10]
           ,[SUBDED11]
           ,[SUBDED12]
           ,[SUBDED13]
           ,[SUBDED14]
           ,[SUBDED15]
           ,[SUBDED16]
           ,[SUBDED17]
           ,[MIN_QUOTED_PREMIUM]
           ,[PROOF_ISSUANCE_DATE]
           ,[ISSUANCE_DATE]
           ,[MIDTERM_ISSUANCE_DATE]
           ,[ISSUE_COMMENT]
           ,[SUBJECTIVITY_ALL_COMPLETE]
           ,[EMAIL_DATE_BROKER]
           ,[NOTES_DUE_DATE]
           ,[NOTES_COMPLETED_SENT_DATE]
           ,[ACCOUNTCOORDINATOR]
           ,[SUBJECTIVITIES_FOLLOWUP_DATE]
           ,[SUBENROLLEESNO]
           ,[EXP_DATE_GEN_WARRANTIES]
           ,[SHARP_ACCOUNT]
           ,[SUBQUOTASHARE]
           ,[SUBLAYERPCT]
           ,[AUDITABLE_POLICY]
           ,[RPG_ACCOUNT]
           ,[NEW_BUSINESS_RUNOFF]
           ,[SUBCANCELLATIONDATE]
           ,[CATEGORY_ONTARIO]
           ,[INDUSTRY_CLASS_ONTARIO]
           ,[INDUSTRY_CLASS_CODE_ONTARIO]
           ,[INDUSTRY_STD_EXP_TYPE_ONTARIO]
           ,[EXPOSURE_UNITS_ONTARIO]
           ,[STACKED]
           ,[STACKED_OVER_SUBID]
           ,[MIN_EARN]
           ,[MIN_EARN_PCT]
           ,[HAZARDGROUP]
           ,[INDUSTRYCLASS]
           ,[EARN_FULLY_AT_INCEPTION]
           ,[SUBLIMIT45]
           ,[SUBLIMIT46]
           ,[SUBLIMIT47]
           ,[SUBLIMIT48]
           ,[SUBLIMIT49]
           ,[SUBLIMIT50]
           ,[SUBLIMIT51]
           ,[SUBLIMIT52]
           ,[SUBLIMIT53]
           ,[SUBLIMIT54]
           ,[SUBLIMIT55]
           ,[SUBLIMIT56]
           ,[SUBLIMIT57]
           ,[SUBLIMIT58]
           ,[SUBLIMIT59]
           ,[SUBLIMIT60]
           ,[SUBLIMIT61]
           ,[SUBLIMIT62]
           ,[SUBLIMIT63]
           ,[SUBLIMIT64]
           ,[SUBLIMIT65]
           ,[SUBLIMIT66]
           ,[SUBLIMIT67]
           ,[SUBLIMIT68]
           ,[SUBLIMIT69]
           ,[SUBLIMIT70]
           ,[SUBLIMIT71]
           ,[SUBLIMIT72]
           ,[SUBLIMIT73]
           ,[SUBLIMIT74]
           ,[SUBLIMIT75]
           ,[SUBLIMIT76]
           ,[SUBLIMIT77]
           ,[SUBLIMIT78]
           ,[SUBLIMIT79]
           ,[SUBLIMIT80]
           ,[SUBLIMIT81]
           ,[SUBLIMIT82]
           ,[SUBLIMIT83]
           ,[SUBLIMIT84]
           ,[SUBLIMIT85]
           ,[SUBLIMIT86]
           ,[SUBLIMIT87]
           ,[SUBLIMIT88]
           ,[SUBLIMIT89]
           ,[SUBDED21]
           ,[SUBDED22]
           ,[SUBDED23]
           ,[SUBDED24]
           ,[SUBDED25]
           ,[SUBDED26]
           ,[SUBDED27]
           ,[SUBDED28]
           ,[SUBDED29]
           ,[SUBDED30]
           ,[SUBDED31]
           ,[SUBDED32]
           ,[SUBDED33]
           ,[SUBDED34]
           ,[SUBDED35]
           ,[SUBDED36]
           ,[SUBDED37]
           ,[SUBDED38]
           ,[SUBDED39]
           ,[SUBDED40]
           ,[SUBDED41]
           ,[SUBDED42]
           ,[SUBDED43]
           ,[SUBDED44]
           ,[SUBDED45]
           ,[SUBDED46]
           ,[SUBDED47]
           ,[SUBDED48]
           ,[NON_RENEWABLE_INDICATOR]
           ,[STOP_LOSS_INDICATOR]
           ,[CEDENT_CARRIER]
           ,[SUBCREATEDBY]
           ,[DR_PLCY_NBR]
           ,[DR_SUBRETRODATE]
           ,[SUBPRIORPOLICYNO]
           ,[CANCELLATION_METHOD]
           ,[WORKPLACE_HOTLINE]
           ,[FULL_SRVC_OR_CONTENT_ONLY]
           ,[ACC_NAME]
           ,[ACC_REGION]
           ,[ACC_BRANCH_OFFICE]
           ,[ACC_UNDERWRITER]
           ,[ACC_STATUS]
           ,[ACC_ULTIMATE_DISPOSITION]
           ,[SUBDED49]
           ,[SUBDED50]
           ,[SUBDED51]
           ,[SUBDED52]
           ,[SUBDED53]
           ,[SUBDED54]
           ,[SUBDED55]
           ,[SUBDED56]
           ,[SUBDED57]
           ,[SUBDED58]
           ,[SUBDED59]
           ,[SUBDED60]
           ,[TRIA_ACCEPTED]
           ,[ISO_CLASS_CODE]
           ,[ISO_EXPOSURE_BASE_TYPE]
           ,[EXPOSURE_UNITS_GENERAL_LIABILITY]
           ,[EXPOSURE_UNITS_AUTO_LOCAL_LIGHT]
           ,[EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM]
           ,[EXPOSURE_UNITS_AUTO_LOCAL_HEAVY]
           ,[EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY]
           ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT]
           ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM]
           ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY]
           ,[EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY]
           ,[EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT]
           ,[EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM]
           ,[EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY]
           ,[EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY]
           ,[EXPOSURE_UNITS_PRIVATE_PASS]
           ,[EXPOSURE_UNITS_BUS]
           ,[EXPOSURE_UNITS_AMBULANCE]
           ,[EXPOSURE_UNITS_POLICE]
           ,[EXPOSURE_UNITS_TOTAL_UNITS]
           ,[WAGE_AND_HOUR_COVERAGE]
           ,[WAGE_AND_HOUR_SUBLIMIT]
           ,[WAGE_AND_HOUR_RETENTION]
           ,[WAGE_AND_HOUR_START_DATE]
           ,[WAGE_AND_HOUR_TRAINING_COMPLETE]
           ,[WAGE_AND_HOUR_TRAINING_COMPLETION_DATE]
           ,[STACKED_OVER_PLCY_NBR]
           ,[DEREG_Flag]
           ,[DatePolicyDocsIssued]
           ,[DatePolicyDocsReceivedFromBroker]
           ,[IPO_INDICATOR]
           ,[GPL_INDICATOR]
           ,[LARGE_DEDUCTIBLE_PROGRAM]
           ,[SIR_DEDUCTIBLE_GUARANTEEDCOST]
           ,[NumLawyers]
           ,[IMBR_CONSTRUCTION_TYPE]
           ,[IMCOP_CONSTRUCTION_TYPE]
           ,[IMWLL_CONSTRUCTION_TYPE]
           ,[IMBR_PROTECTION_CLASS]
           ,[IMCOP_PROTECTION_CLASS]
           ,[IMWLL_PROTECTION_CLASS]
           ,[SUBSIC]
           ,[SUBAUDITFREQUENCY]
           ,[SUBPREMAUDITAPPDATE]
           ,[SUBPREMAUDITBROKERDATE]
		 FROM    ( SELECT    
						DISTINCT s.be_id AS be_id,
                        s.PLCY_cd AS row_key ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
            s.[plcy_cd]
--           ,s.[be_name]
           --,s.[mstr_plcy_cd]
           ,s.[plcy_endrsmnt_num]
           ,s.[plcy_nbr]
           ,s.[plcy_renew_of]
           ,s.[last_updt_dt]
           ,s.[awac_pct_share]
           ,s.[comm_p_1]
           ,s.[incept__1]
           ,s.[exp__1]
           ,s.[wrttn_dt]
           ,s.[plcy_admitted_flag]
           ,s.[recvd_dt]
           ,s.[bound_dt]
           ,s.[quote_dt]
           ,s.[pendlit_dt]
           ,s.[icp]
           ,s.[icp_flag]
           ,s.[us_business_type]
           ,s.[us_business_type_flag]
           ,s.[uw__1]
           ,s.[adr_level]
           ,s.[pgm_pol_revenue]
           ,s.[pgm_]
           ,s.[pgm_secondary_code]
           ,s.[pol_count_type]
           ,s.[pol_count_number]
           ,s.[policy_source]
           ,s.[policy_subproduct]
           ,s.[pgm_program_manager]
           ,s.[dr]
           ,s.[dr_publicflag]
           ,s.[dr_reinsuranceonly]
           ,s.[dr_subdefenseivo]
           ,s.[dr_source]
           ,s.[dr_subprogram]
           ,s.[dr_typeoforg]
           ,s.[dr_typeoforgid]
           ,s.[dr_sideadic]
           ,s.[dr_aspn]
           ,s.[dr_corecraft]
           ,s.[dr_goalgroup]
           ,s.[dr_plangroup]
           ,s.[dr_lineofbusiness]
           ,s.[dr_leadgroup]
           ,s.[dr_statuscomments]
           ,s.[dr_submissionid]
           ,s.[SIF_OIF]
           ,s.[start_date]
           ,s.[end_date]
           , 0 AS [insert_batch_key]
           , NULL AS [modify_batch_key]
           , NULL AS [update_mpd]
           --, 2 AS [source_key]
           , NULL AS [hash_value]
           --,s.be_id AS old_be_id
           ,s.[MaintenancePeriod]
           ,s.[TestingPeriod]
           ,s.[renewal_count]
           ,s.[ACTUARIAL_LOB]
           ,s.[DRSubAWProductLine]
           ,s.[GENIUSEXPIRINGPOLICYNUM]
           ,s.[POLICY_HAS_SUBJECTIVITIES]
           ,s.[SUBMARKETCAP]
           ,s.[SUBTOTALASSETS]
           ,s.[SUBTOTALREVENUE]
           ,s.[SUBNYFTZCLASS]
           ,s.[SUBNYFTZCODE]
           ,s.[SURPLUS_LINES_CONTACT_NAME]
           ,s.[SURPLUS_LINES_AGENCY_NAME]
           ,s.[SURPLUS_LINES_ADDRESS_1]
           ,s.[SURPLUS_LINES_ADDRESS_2]
           ,s.[SURPLUS_LINES_CITY]
           ,s.[SURPLUS_LINES_STATE]
           ,s.[SURPLUS_LINES_ZIP_CODE]
           ,s.[SURPLUS_LINES_LICENSE_NUMBER]
           ,s.[SURPLUS_LINES_NJ_TRX_NUMBER]
           ,s.[SURPLUS_LINES_NH_EMP_ID_NUMBER]
           ,s.[CONSTRUCTION]
           ,s.[SUBTREATYALLOC]
           ,s.[SUBLIMIT37]
           ,s.[SUBLIMIT38]
           ,s.[SUBLIMIT39]
           ,s.[SUBLIMIT40]
           ,s.[SUBLIMIT41]
           ,s.[SUBLIMIT42]
           ,s.[SUBLIMIT43]
           ,s.[SUBLIMIT44]
           ,s.[SUBDED18]
           ,s.[SUBDED19]
           ,s.[SUBDED20]
           ,s.[FACULTATIVE_REINSURANCE]
           ,s.[FACULTATIVE_REINSURANCE2]
           ,s.[SUBPRODUCTIONSEGMENTID]
           ,s.[SUBPRODUCTIONSEGMENTDESC]
           ,s.[REINSDESIGNATIONCODE1]
           ,s.[REINSDESIGNATIONCODE2]
           ,s.[SUBLIMIT1]
           ,s.[SUBLIMIT2]
           ,s.[SUBLIMIT3]
           ,s.[SUBLIMIT4]
           ,s.[SUBLIMIT5]
           ,s.[SUBLIMIT6]
           ,s.[SUBLIMIT7]
           ,s.[SUBLIMIT8]
           ,s.[SUBLIMIT9]
           ,s.[SUBLIMIT10]
           ,s.[SUBLIMIT11]
           ,s.[SUBLIMIT12]
           ,s.[SUBLIMIT13]
           ,s.[SUBLIMIT14]
           ,s.[SUBLIMIT15]
           ,s.[SUBLIMIT16]
           ,s.[SUBLIMIT17]
           ,s.[SUBLIMIT18]
           ,s.[SUBLIMIT19]
           ,s.[SUBLIMIT20]
           ,s.[SUBLIMIT21]
           ,s.[SUBLIMIT22]
           ,s.[SUBLIMIT23]
           ,s.[SUBLIMIT24]
           ,s.[SUBLIMIT25]
           ,s.[SUBLIMIT26]
           ,s.[SUBLIMIT27]
           ,s.[SUBLIMIT28]
           ,s.[SUBLIMIT29]
           ,s.[SUBLIMIT30]
           ,s.[SUBLIMIT31]
           ,s.[SUBLIMIT32]
           ,s.[SUBLIMIT33]
           ,s.[SUBLIMIT34]
           ,s.[SUBLIMIT35]
           ,s.[SUBLIMIT36]
           ,s.[SUBDED1]
           ,s.[SUBDED2]
           ,s.[SUBDED3]
           ,s.[SUBDED4]
           ,s.[SUBDED5]
           ,s.[SUBDED6]
           ,s.[SUBDED7]
           ,s.[SUBDED8]
           ,s.[SUBDED9]
           ,s.[SUBDED10]
           ,s.[SUBDED11]
           ,s.[SUBDED12]
           ,s.[SUBDED13]
           ,s.[SUBDED14]
           ,s.[SUBDED15]
           ,s.[SUBDED16]
           ,s.[SUBDED17]
           ,s.[MIN_QUOTED_PREMIUM]
           ,s.[PROOF_ISSUANCE_DATE]
           ,s.[ISSUANCE_DATE]
           ,s.[MIDTERM_ISSUANCE_DATE]
           ,s.[ISSUE_COMMENT]
           ,s.[SUBJECTIVITY_ALL_COMPLETE]
           ,s.[EMAIL_DATE_BROKER]
           ,s.[NOTES_DUE_DATE]
           ,s.[NOTES_COMPLETED_SENT_DATE]
           ,s.[ACCOUNTCOORDINATOR]
           ,s.[SUBJECTIVITIES_FOLLOWUP_DATE]
           ,s.[SUBENROLLEESNO]
           ,s.[EXP_DATE_GEN_WARRANTIES]
           ,s.[SHARP_ACCOUNT]
           ,s.[SUBQUOTASHARE]
           ,s.[SUBLAYERPCT]
           ,s.[AUDITABLE_POLICY]
           ,s.[RPG_ACCOUNT]
           ,s.[NEW_BUSINESS_RUNOFF]
           ,s.[SUBCANCELLATIONDATE]
           ,s.[CATEGORY_ONTARIO]
           ,s.[INDUSTRY_CLASS_ONTARIO]
           ,s.[INDUSTRY_CLASS_CODE_ONTARIO]
           ,s.[INDUSTRY_STD_EXP_TYPE_ONTARIO]
           ,s.[EXPOSURE_UNITS_ONTARIO]
           ,s.[STACKED]
           ,s.[STACKED_OVER_SUBID]
           ,s.[MIN_EARN]
           ,s.[MIN_EARN_PCT]
           ,s.[HAZARDGROUP]
           ,s.[INDUSTRYCLASS]
           ,s.[EARN_FULLY_AT_INCEPTION]
           ,s.[SUBLIMIT45]
           ,s.[SUBLIMIT46]
           ,s.[SUBLIMIT47]
           ,s.[SUBLIMIT48]
           ,s.[SUBLIMIT49]
           ,s.[SUBLIMIT50]
           ,s.[SUBLIMIT51]
           ,s.[SUBLIMIT52]
           ,s.[SUBLIMIT53]
           ,s.[SUBLIMIT54]
           ,s.[SUBLIMIT55]
           ,s.[SUBLIMIT56]
           ,s.[SUBLIMIT57]
           ,s.[SUBLIMIT58]
           ,s.[SUBLIMIT59]
           ,s.[SUBLIMIT60]
           ,s.[SUBLIMIT61]
           ,s.[SUBLIMIT62]
           ,s.[SUBLIMIT63]
           ,s.[SUBLIMIT64]
           ,s.[SUBLIMIT65]
           ,s.[SUBLIMIT66]
           ,s.[SUBLIMIT67]
           ,s.[SUBLIMIT68]
           ,s.[SUBLIMIT69]
           ,s.[SUBLIMIT70]
           ,s.[SUBLIMIT71]
           ,s.[SUBLIMIT72]
           ,s.[SUBLIMIT73]
           ,s.[SUBLIMIT74]
           ,s.[SUBLIMIT75]
           ,s.[SUBLIMIT76]
           ,s.[SUBLIMIT77]
           ,s.[SUBLIMIT78]
           ,s.[SUBLIMIT79]
           ,s.[SUBLIMIT80]
           ,s.[SUBLIMIT81]
           ,s.[SUBLIMIT82]
           ,s.[SUBLIMIT83]
           ,s.[SUBLIMIT84]
           ,s.[SUBLIMIT85]
           ,s.[SUBLIMIT86]
           ,s.[SUBLIMIT87]
           ,s.[SUBLIMIT88]
           ,s.[SUBLIMIT89]
           ,s.[SUBDED21]
           ,s.[SUBDED22]
           ,s.[SUBDED23]
           ,s.[SUBDED24]
           ,s.[SUBDED25]
           ,s.[SUBDED26]
           ,s.[SUBDED27]
           ,s.[SUBDED28]
           ,s.[SUBDED29]
           ,s.[SUBDED30]
           ,s.[SUBDED31]
           ,s.[SUBDED32]
           ,s.[SUBDED33]
           ,s.[SUBDED34]
           ,s.[SUBDED35]
           ,s.[SUBDED36]
           ,s.[SUBDED37]
           ,s.[SUBDED38]
           ,s.[SUBDED39]
           ,s.[SUBDED40]
           ,s.[SUBDED41]
           ,s.[SUBDED42]
           ,s.[SUBDED43]
           ,s.[SUBDED44]
           ,s.[SUBDED45]
           ,s.[SUBDED46]
           ,s.[SUBDED47]
           ,s.[SUBDED48]
           ,s.[NON_RENEWABLE_INDICATOR]
           ,s.[STOP_LOSS_INDICATOR]
           ,s.[CEDENT_CARRIER]
           ,s.[SUBCREATEDBY]
           ,s.[DR_PLCY_NBR]
           ,s.[DR_SUBRETRODATE]
           ,s.[SUBPRIORPOLICYNO]
           ,s.[CANCELLATION_METHOD]
           ,s.[WORKPLACE_HOTLINE]
           ,s.[FULL_SRVC_OR_CONTENT_ONLY]
           ,s.[ACC_NAME]
           ,s.[ACC_REGION]
           ,s.[ACC_BRANCH_OFFICE]
           ,s.[ACC_UNDERWRITER]
           ,s.[ACC_STATUS]
           ,s.[ACC_ULTIMATE_DISPOSITION]
           ,s.[SUBDED49]
           ,s.[SUBDED50]
           ,s.[SUBDED51]
           ,s.[SUBDED52]
           ,s.[SUBDED53]
           ,s.[SUBDED54]
           ,s.[SUBDED55]
           ,s.[SUBDED56]
           ,s.[SUBDED57]
           ,s.[SUBDED58]
           ,s.[SUBDED59]
           ,s.[SUBDED60]
           ,s.[TRIA_ACCEPTED]
           ,s.[ISO_CLASS_CODE]
           ,s.[ISO_EXPOSURE_BASE_TYPE]
           ,s.[EXPOSURE_UNITS_GENERAL_LIABILITY]
           ,s.[EXPOSURE_UNITS_AUTO_LOCAL_LIGHT]
           ,s.[EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM]
           ,s.[EXPOSURE_UNITS_AUTO_LOCAL_HEAVY]
           ,s.[EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY]
           ,s.[EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT]
           ,s.[EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM]
           ,s.[EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY]
           ,s.[EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY]
           ,s.[EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT]
           ,s.[EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM]
           ,s.[EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY]
           ,s.[EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY]
           ,s.[EXPOSURE_UNITS_PRIVATE_PASS]
           ,s.[EXPOSURE_UNITS_BUS]
           ,s.[EXPOSURE_UNITS_AMBULANCE]
           ,s.[EXPOSURE_UNITS_POLICE]
           ,s.[EXPOSURE_UNITS_TOTAL_UNITS]
           ,s.[WAGE_AND_HOUR_COVERAGE]
           ,s.[WAGE_AND_HOUR_SUBLIMIT]
           ,s.[WAGE_AND_HOUR_RETENTION]
           ,s.[WAGE_AND_HOUR_START_DATE]
           ,s.[WAGE_AND_HOUR_TRAINING_COMPLETE]
           ,s.[WAGE_AND_HOUR_TRAINING_COMPLETION_DATE]
           ,s.[STACKED_OVER_PLCY_NBR]
           ,s.[DEREG_Flag]
           ,s.[DatePolicyDocsIssued]
           ,s.[DatePolicyDocsReceivedFromBroker]
           ,s.[IPO_INDICATOR]
           ,s.[GPL_INDICATOR]
           ,s.[LARGE_DEDUCTIBLE_PROGRAM]
           ,s.[SIR_DEDUCTIBLE_GUARANTEEDCOST]
           ,s.[NumLawyers]
           ,s.[IMBR_CONSTRUCTION_TYPE]
           ,s.[IMCOP_CONSTRUCTION_TYPE]
           ,s.[IMWLL_CONSTRUCTION_TYPE]
           ,s.[IMBR_PROTECTION_CLASS]
           ,s.[IMCOP_PROTECTION_CLASS]
           ,s.[IMWLL_PROTECTION_CLASS]
           ,s.[SUBSIC]
           ,s.[SUBAUDITFREQUENCY]
           ,s.[SUBPREMAUDITAPPDATE]
           ,s.[SUBPREMAUDITBROKERDATE]
            ,s.PLCY_CD AS mstr_plcy_cd,
						2 AS source_key,
            s.be_id AS old_be_id
            FROM edw_preprod.dbo.att_plcy_EDW s
              --FROM      AW_STG.kalido.ATT_PLCY_SECT s
                        --LEFT JOIN EDW_PREPROD.cognos.att_plcy tt ON s.PLCY_CD collate database_default = tt.plcy_cd
                        --                                      AND tt.end_date = '9999-12-31'
															         --                       AND tt.source_key = 2
                                WHERE 1 = 1
                                AND s.END_DATE = '9999-12-31 00:00:00.000'
                                AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_plcy WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
AND ISNUMERIC(s.PLCY_CD) = 1
AND s.policy_source = 'GENIUS'
--AND s.PLCY_SECT_CD NOT LIKE 'D%'
--AND s.plcy_sect_cd NOT LIKE '%L%'
--AND s.plcy_sect_cd NOT LIKE '%/%'
-- AND s.plcy_sect_cd NOT LIKE 'RI%'
 --AND s.plcy_cd = '506987007'
             ) source_data;   
		/*Update etl_controller:*/

				--EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
				--	@pn_rows_processed = @v_rows_processed,
				--	@pdt_data_datetime = @v_data_datetime,
				--	@pdt_process_start_datetime = @v_process_start_datetime,
				--	@pdt_process_end_datetime = @v_process_end_datetime,
				--	@pn_error_number = @v_error,
				--	@ps_comment = NULL,
				--	@pn_max_processed_event_id = @v_max_event_id;


				COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading Rekey cognos.att_clm error msg: ' +ERROR_MESSAGE();

            /*Update etl_controller:*/

            --EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            --    @pn_rows_processed = @v_rows_processed,
            --    @pdt_process_start_datetime = @v_process_start_datetime,
            --    @pdt_data_datetime = @v_data_datetime,
            --    @pdt_process_end_datetime = @v_process_end_datetime,
            --    @pn_error_number = @v_error,
            --    @ps_comment = @v_user_message,
            --    @pn_max_processed_event_id = @v_max_event_id;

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