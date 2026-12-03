-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_VENTURE_COUNTRYCLUB


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_VENTURE_COUNTRYCLUB
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_VENTURE_COUNTRYCLUB
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_VENTURE_COUNTRYCLUB.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
 
	**		08/31/2016	Edwin I.	New Columns added to Lookup Insert and Source Table Selects list.

*************************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION


	-- LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB
		
	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB]
	   (
		   [PLCY_NBR]
		   , [SUBID]
		   , [TIMESTAMP]
		   , [RECORD_TYPE]
		   , [EXTERNAL_SUBID]
		   , [ISSUING_COMPANY]
		   , [PROGRAM_IDENTIFIER]
		   , [PROGRAM_MANAGER]
		   , [BRANCH]
		   , [DEPARTMENT]
		   , [PRODUCT]
		   , [POLICY_NO]
		   , [EXPIRING_POLICY_NO]
		   , [INSURED_ID]
		   , [NAMED_INSURED]
		   , [INSURED_ADDRESS_1]
		   , [INSURED_ADDRESS_2]
		   , [INSURED_ADDRESS_3]
		   , [INSURED_CITY]
		   , [INSURED_STATE]
		   , [INSURED_ZIP_CODE]
		   , [INSURED_COUNTY]
		   , [EFFECTIVE_DATE]
		   , [EXPIRATION_DATE]
		   , [TRANSACTION_EFF_DATE]
		   , [TRANSACTION_PROC_DATE]
		   , [SUBMISSION_ENTERED_DATE]
		   , [RETRODATE]
		   , [TRANSACTION_CODE]
		   , [TRANSACTION_ID]
		   , [VOID_INDICATOR]
		   , [CANCELATION_TYPE]
		   , [CANCELATION_DATE]
		   , [ENDORSEMENT_NO]
		   , [ENDORSEMENT_DATE]
		   , [ENDORSEMENT_REASON]
		   , [COVERAGE_LAYER]
		   , [STACKED_OVER_POLICY_NO]
		   , [STACKED_OVER_POLICY_ID]
		   , [PENDING_LITIGATION_IND]
		   , [ATTACHMENT_POINT]
		   , [PRIOR_PENDING_LITIGATON_DATE]
		   , [GROSS_WRITTEN_PREMIUM]
		   , [PA_COMMISSION_PCT]
		   , [PA_COMMISSION_AMT]
		   , [SURCHARGES]
		   , [MISC_TAXES]
		   , [TRANS_PREMIUM]
		   , [PRODUCER_TYPE]
		   , [NAICS_CODE]
		   , [DEFENSE_TYPE]
		   , [OCCURANCE_CLAIMS_MADE_FLAG]
		   , [PREMIUM_FINANCE]
		   , [AUDITABLE_POLICY]
		   , [SL_TAX_AGENT_NAME]
		   , [SL_TAX_AGENCY]
		   , [ST_TAX_ADDRESS]
		   , [SL_TAX_CITY]
		   , [SL_TAX_STATE]
		   , [SL_TAX_ZIP_CODE]
		   , [SL_LICENSE_NO]
		   , [SL_NJ_TRX_NO]
		   , [SL_NH_EMP_NO]
		   , [UNDERWRITER_FIRST_NAME]
		   , [UNDERWRITER_LAST_NAME]
		   , [BROKER_NAME]
		   , [BROKER_PHONE]
		   , [BROKER_EMAIL]
		   , [GL_PREMIUM]
		   , [POLLUTION_PREMIUM]
		   , [LIQUOR_PREMIUM]
		   , [EBL_PREMIUM]
		   , [GL_LIMIT_OCC]
		   , [GL_LIMIT_AGG]
		   , [GL_DEDUCTIBLE]
		   , [FIRE_LEGAL_LIABILITY_LIMIT]
		   , [MEDICAL_PAYMENTS_LIMIT]
		   , [INCREASED_MED_PYMTS_LIMIT]
		   , [INCREASED_MED_PYMTS_PREM]
		   , [POLL_LIMIT_OCC]
		   , [POLL_LIMIT_AGG]
		   , [LIQUOR_LIMIT_OCC]
		   , [LIQUOR_LIMIT_AGG]
		   , [TERRORISM_GL]
		   , [TERRORISM_GL_PREM]
		   , [GL_PROD_COMPL_OPS_LIMIT]
		   , [PERS_AD_INJURY_LIMIT]
		   , [DAMAGE_PREM_RENT_LIMIT]
		   , [EBL_RETRO_DATE]
		   , [EBL_EACH_EMPLOYEE_LIMIT]
		   , [EBL_AGG_LIMIT]
		   , [HIRED_NON_OWNED_LIMIT]
		   , [CRIME_PREM]
		   , [CRIME_LIMIT_OCC]
		   , [CRIME_LIMIT_AGG]
		   , [UMBRELLA_PREM]
		   , [UMBRELLA_LIMIT_OCC]
		   , [UMBRELLA_LIMIT_AGG]
		   , [TERRORISM_UMB]
		   , [TERRORISM_UMB_UMB]
		   , [UNDERLYING_AUTO_POL]
		   , [ISO_AUTO_CODE]
		   , [AUTO_LIMIT]
		   , [AUTO_LIAB_PREM]
		   , [AUTO_PIP_PREM]
		   , [AUTO_APIP_PREM]
		   , [AUTO_MED_PAY_PREM]
		   , [AUTO_MEDEXP_INCLOSS]
		   , [AUTO_UM_PREM]
		   , [AUTO_UIM_PREM]
		   , [AUTO_PD_COMP_PREM]
		   , [AUTO_PD_SCOL_PREM]
		   , [AUTO_PD_COLL_PREM]
		   , [AUTO_PD_TOW_PREM]
		   , [AUTO_PREM]
		   , [AUTO_PIP_DED]
		   , [AUTO_PPI_PREM]
		   , [AUTO_PPI_DED]
		   , [AUTO_MED_PAY_LIMIT]
		   , [AUTO_UM_LIMIT]
		   , [AUTO_UIM_LIMIT]
		   , [AUTO_PD_COMP_LIMIT]
		   , [AUTO_PD_COMP_DED]
		   , [AUTO_PD_SCOL_LIMIT]
		   , [AUTO_PD_SCOL_DED]
		   , [AUTO_PD_COLL_LIMIT]
		   , [AUTO_PD_COLL_DED]
		   , [AUTO_PD_TOW_LIMIT]
		   , [PROP_PREM]
		   , [PROP_LIMIT]
		   , [PROP_DED]
		   , [FLOOD_PREM]
		   , [TOTAL_PROP_TIV]
		   , [BOILER_MACH_PREM]
		   , [BOILER_MACH_LIMIT]
		   , [WIND]
		   , [WIND_LIMIT]
		   , [WIND_DED_PERCENT]
		   , [WIND_MIN_DOL_DED]
		   , [EARTHQUAKE_PREM]
		   , [EARTHQUAKE_DED]
		   , [FLOOD_LIMIT]
		   , [FLOOD_DEDUCTIBLE]
		   , [TERRORISM_PROP]
		   , [TERRORISM_PREM_PROP]
		   , [DEBRIS_REM_PREM]
		   , [RETENTION]
		   , [REINS_LIMIT]
		   , [PRO_RATA_CEDED_PREMIUM]
		   , [BUILDING_LIMIT]
		   , [CONTENTS_LIMIT]
		   , [TEE_GREEN_PREM]
		   , [OUTDOOR_FIXTURES_PREM]
		   , [ACCT_REC_ONPREM_LMT]
		   , [ACCT_REC_OFFPREM_LMT]
		   , [BRANDS_LMT]
		   , [CIVIL_AUTH_LMT]
		   , [PROF_FEES_LMT]
		   , [CONSEQ_LOSS_LMT]
		   , [DEB_RMV_COV_PROP_LMT]
		   , [DEB_RMV_OTH_THAN_COV_PROP_LMT]
		   , [ELEC_DATA_LMT]
		   , [ERRANT_BALL_LMT]
		   , [EO_LMT]
		   , [EXHB_FAIR_SHOW_LMT]
		   , [EXPEDITING_EXP_LMT]
		   , [EXTORION_LMT]
		   , [FINE_ART_LMT]
		   , [FD_SVC_CHG_LMT]
		   , [FIRE_EXT_SYS_LMT]
		   , [FOUNDATIONS_PIPES_LMT]
		   , [FUR_JEWELRY_LMT]
		   , [INGRESS_EGRESS_LMT]
		   , [LEASEHOLD_INT_LMT]
		   , [LOST_KEY_LMT]
		   , [MISC_UNNAMED_LOC_LMT]
		   , [NEW_ACQ_CONST_BUILDINGS_LMT]
		   , [NEW_ACQ_CONST_BUS_PERSPROP_LMT]
		   , [NEW_ACQ_CONST_FINE_ART_LMT]
		   , [ORD_OR_LAW_MACHINERY_LMT]
		   , [ORD_OR_LAW_DEMO_COST_LMT]
		   , [ORD_OR_LAW_INC_CONST_COST_LMT]
		   , [ORD_OR_LAW_UNDAM_PART_LMT]
		   , [PRECIOUS_STONES_LMT]
		   , [PERS_EFFECTS_LMT]
		   , [POLLUTANT_CLEANUP_LMT]
		   , [PROP_PRESERV_LMT]
		   , [PROP_IN_TRANSIT_LMT]
		   , [PROP_OFFPREM_LMT]
		   , [RENTAL_VAL_LMT]
		   , [TREES_PERTREE_LMT]
		   , [TREES_PEROCC_LMT]
		   , [WATER_BACKUP_LMT]
		   , [WATER_BACKUP_FZ_ADV_LMT]
		   , [UTIL_SVCS_DIR_DAM_LMT]
		   , [VAL_PAPERS_OFFPREM_LMT]
		   , [VAL_PAPERS_LMT]
		   , [BUS_INTERR_LIMIT]
		   , [BUS_INTERR_DED]
		   , [BI_DEP_PROP_LMT]
		   , [BI_INT_COMP_OPS_LMT]
		   , [BI_TRANSIT_LIMIT]
		   , [BI_UTIL_SVCS_TE_LMT]
		   , [ML_TOTAL_PREM]
		   , [ML_AGG_LIMIT]
		   , [DO_PREM]
		   , [DO_LIMIT]
		   , [EPL_PREM]
		   , [EPL_LIMIT]
		   , [FIDUC_PREM]
		   , [FIDUC_LIMIT]
		   , [LRRO_USED]
		   , [CLUB_SALES]
		   , [REST_SALES]
		   , [LIQUOR_SALES]
		   , [NUM_SWIMMING_POOLS]
		   , [NUM_VEHICLES]
		   , [TOTAL_ASSETS]
		   , [TOTAL_REVENUE]
		   , [NUM_FTE]
		   , [NUM_PTE]
		   , [NUM_CA_FTE]
		   , [FID_PLAN_ASSETS]
		   , [AID_PLAN_PARTICIPANTS]
		   , [NUM_UNDERGROUND_TANKS]
		   , [UNDERGROUND_TANKS_LIMIT]
		   , [UNDERGROUND_TANKS_DED]
		   , [COINS_PERCENT]
		   , [PROP_IRPM]
		   , [CRIME_IRPM]
		   , [LIAB_SCH_RATE_FACTOR]
		   , [AUTO_SCH_RATE_FACTOR]
		   , [UMB_SCH_RATE_FACTOR]
		   , [DO_SCH_RATE_FACTOR]
		   , [EPL_SCH_RATE_FACTOR]
		   , [FID_SCH_RATE_FACTOR]
		   , [BLNKT_MOBILE_EQUIP_LIMIT]
		   , [GOLF_HOLES_LIMIT]
		   , [GOLF_COURSE_PROP_LIMIT]
		   , [EARTHQUAKE_LIMIT]
		   , [PROSHOP_SALES]
		   , [PROP_STOP_LOSS_IND],
		   -- New Columns added 31/08/2016

		    ASSUMED_INDICATOR,	
			CEDENT_CARRIER,		
			DEREG_INDICATOR,		
			ADMITTED_INDICATOR,	
			AFFILIATE_POL_EFF_DT,	
			AFFILIATE_POL_EXP_DT,	
			NYFTZ_CLASS,		
			NYFTZ_STAT_CODE,		
			PREMIUM_LOC_STATE,	
			PREMIUM_LOC_ZIP	
	)
	SELECT 
		att_plcy.PLCY_NBR as PLCY_NBR
		  , st.[VENTURE_SUBID] as SUBID
		  , st.[TIMESTAMP]
		  , st.[RECORD_TYPE]
		  , st.[EXTERNAL_SUBID]
		  , st.[ISSUING_COMPANY]
		  , st.[PROGRAM_IDENTIFIER]
		  , st.[PROGRAM_MANAGER]
		  , st.[BRANCH]
		  , st.[DEPARTMENT]
		  , st.[PRODUCT]
		  , st.[POLICY_NO]
		  , st.[EXPIRING_POLICY_NO]
		  , st.[INSURED_ID]
		  , st.[NAMED_INSURED]
		  , st.[INSURED_ADDRESS_1]
		  , st.[INSURED_ADDRESS_2]
		  , st.[INSURED_ADDRESS_3]
		  , st.[INSURED_CITY]
		  , st.[INSURED_STATE]
		  , st.[INSURED_ZIP_CODE]
		  , st.[INSURED_COUNTY]
		  , st.[EFFECTIVE_DATE]
		  , st.[EXPIRATION_DATE]
		  , st.[TRANSACTION_EFF_DATE]
		  , st.[TRANSACTION_PROC_DATE]
		  , st.[SUBMISSION_ENTERED_DATE]
		  , st.[RETRODATE]
		  , st.[TRANSACTION_CODE]
		  , st.[TRANSACTION_ID]
		  , st.[VOID_INDICATOR]
		  , st.[CANCELATION_TYPE]
		  , st.[CANCELATION_DATE]
		  , st.[ENDORSEMENT_NO]
		  , st.[ENDORSEMENT_DATE]
		  , st.[ENDORSEMENT_REASON]
		  , st.[COVERAGE_LAYER]
		  , st.[STACKED_OVER_POLICY_NO]
		  , st.[STACKED_OVER_POLICY_ID]
		  , st.[PENDING_LITIGATION_IND]
		  , st.[ATTACHMENT_POINT]
		  , st.[PRIOR_PENDING_LITIGATON_DATE]
		  , st.[GROSS_WRITTEN_PREMIUM]
		  , st.[PA_COMMISSION_PCT]
		  , st.[PA_COMMISSION_AMT]
		  , st.[SURCHARGES]
		  , st.[MISC_TAXES]
		  , st.[TRANS_PREMIUM]
		  , st.[PRODUCER_TYPE]
		  , st.[NAICS_CODE]
		  , st.[DEFENSE_TYPE]
		  , st.[OCCURANCE_CLAIMS_MADE_FLAG]
		  , st.[PREMIUM_FINANCE]
		  , st.[AUDITABLE_POLICY]
		  , st.[SL_TAX_AGENT_NAME]
		  , st.[SL_TAX_AGENCY]
		  , st.[ST_TAX_ADDRESS]
		  , st.[SL_TAX_CITY]
		  , st.[SL_TAX_STATE]
		  , st.[SL_TAX_ZIP_CODE]
		  , st.[SL_LICENSE_NO]
		  , st.[SL_NJ_TRX_NO]
		  , st.[SL_NH_EMP_NO]
		  , st.[UNDERWRITER_FIRST_NAME]
		  , st.[UNDERWRITER_LAST_NAME]
		  , st.[BROKER_NAME]
		  , st.[BROKER_PHONE]
		  , st.[BROKER_EMAIL]
		  , st.[GL_PREMIUM]
		  , st.[POLLUTION_PREMIUM]
		  , st.[LIQUOR_PREMIUM]
		  , st.[EBL_PREMIUM]
		  , st.[GL_LIMIT_OCC]
		  , st.[GL_LIMIT_AGG]
		  , st.[GL_DEDUCTIBLE]
		  , st.[FIRE_LEGAL_LIABILITY_LIMIT]
		  , st.[MEDICAL_PAYMENTS_LIMIT]
		  , st.[INCREASED_MED_PYMTS_LIMIT]
		  , st.[INCREASED_MED_PYMTS_PREM]
		  , st.[POLL_LIMIT_OCC]
		  , st.[POLL_LIMIT_AGG]
		  , st.[LIQUOR_LIMIT_OCC]
		  , st.[LIQUOR_LIMIT_AGG]
		  , st.[TERRORISM_GL]
		  , st.[TERRORISM_GL_PREM]
		  , st.[GL_PROD_COMPL_OPS_LIMIT]
		  , st.[PERS_AD_INJURY_LIMIT]
		  , st.[DAMAGE_PREM_RENT_LIMIT]
		  , st.[EBL_RETRO_DATE]
		  , st.[EBL_EACH_EMPLOYEE_LIMIT]
		  , st.[EBL_AGG_LIMIT]
		  , st.[HIRED_NON_OWNED_LIMIT]
		  , st.[CRIME_PREM]
		  , st.[CRIME_LIMIT_OCC]
		  , st.[CRIME_LIMIT_AGG]
		  , st.[UMBRELLA_PREM]
		  , st.[UMBRELLA_LIMIT_OCC]
		  , st.[UMBRELLA_LIMIT_AGG]
		  , st.[TERRORISM_UMB]
		  , st.[TERRORISM_UMB_UMB]
		  , st.[UNDERLYING_AUTO_POL]
		  , st.[ISO_AUTO_CODE]
		  , st.[AUTO_LIMIT]
		  , st.[AUTO_LIAB_PREM]
		  , st.[AUTO_PIP_PREM]
		  , st.[AUTO_APIP_PREM]
		  , st.[AUTO_MED_PAY_PREM]
		  , st.[AUTO_MEDEXP_INCLOSS]
		  , st.[AUTO_UM_PREM]
		  , st.[AUTO_UIM_PREM]
		  , st.[AUTO_PD_COMP_PREM]
		  , st.[AUTO_PD_SCOL_PREM]
		  , st.[AUTO_PD_COLL_PREM]
		  , st.[AUTO_PD_TOW_PREM]
		  , st.[AUTO_PREM]
		  , st.[AUTO_PIP_DED]
		  , st.[AUTO_PPI_PREM]
		  , st.[AUTO_PPI_DED]
		  , st.[AUTO_MED_PAY_LIMIT]
		  , st.[AUTO_UM_LIMIT]
		  , st.[AUTO_UIM_LIMIT]
		  , st.[AUTO_PD_COMP_LIMIT]
		  , st.[AUTO_PD_COMP_DED]
		  , st.[AUTO_PD_SCOL_LIMIT]
		  , st.[AUTO_PD_SCOL_DED]
		  , st.[AUTO_PD_COLL_LIMIT]
		  , st.[AUTO_PD_COLL_DED]
		  , st.[AUTO_PD_TOW_LIMIT]
		  , st.[PROP_PREM]
		  , st.[PROP_LIMIT]
		  , st.[PROP_DED]
		  , st.[FLOOD_PREM]
		  , st.[TOTAL_PROP_TIV]
		  , st.[BOILER_MACH_PREM]
		  , st.[BOILER_MACH_LIMIT]
		  , st.[WIND]
		  , st.[WIND_LIMIT]
		  , st.[WIND_DED_PERCENT]
		  , st.[WIND_MIN_DOL_DED]
		  , st.[EARTHQUAKE_PREM]
		  , st.[EARTHQUAKE_DED]
		  , st.[FLOOD_LIMIT]
		  , st.[FLOOD_DEDUCTIBLE]
		  , st.[TERRORISM_PROP]
		  , st.[TERRORISM_PREM_PROP]
		  , st.[DEBRIS_REM_PREM]
		  , st.[RETENTION]
		  , st.[REINS_LIMIT]
		  , st.[PRO_RATA_CEDED_PREMIUM]
		  , st.[BUILDING_LIMIT]
		  , st.[CONTENTS_LIMIT]
		  , st.[TEE_GREEN_PREM]
		  , st.[OUTDOOR_FIXTURES_PREM]
		  , st.[ACCT_REC_ONPREM_LMT]
		  , st.[ACCT_REC_OFFPREM_LMT]
		  , st.[BRANDS_LMT]
		  , st.[CIVIL_AUTH_LMT]
		  , st.[PROF_FEES_LMT]
		  , st.[CONSEQ_LOSS_LMT]
		  , st.[DEB_RMV_COV_PROP_LMT]
		  , st.[DEB_RMV_OTH_THAN_COV_PROP_LMT]
		  , st.[ELEC_DATA_LMT]
		  , st.[ERRANT_BALL_LMT]
		  , st.[EO_LMT]
		  , st.[EXHB_FAIR_SHOW_LMT]
		  , st.[EXPEDITING_EXP_LMT]
		  , st.[EXTORION_LMT]
		  , st.[FINE_ART_LMT]
		  , st.[FD_SVC_CHG_LMT]
		  , st.[FIRE_EXT_SYS_LMT]
		  , st.[FOUNDATIONS_PIPES_LMT]
		  , st.[FUR_JEWELRY_LMT]
		  , st.[INGRESS_EGRESS_LMT]
		  , st.[LEASEHOLD_INT_LMT]
		  , st.[LOST_KEY_LMT]
		  , st.[MISC_UNNAMED_LOC_LMT]
		  , st.[NEW_ACQ_CONST_BUILDINGS_LMT]
		  , st.[NEW_ACQ_CONST_BUS_PERSPROP_LMT]
		  , st.[NEW_ACQ_CONST_FINE_ART_LMT]
		  , st.[ORD_OR_LAW_MACHINERY_LMT]
		  , st.[ORD_OR_LAW_DEMO_COST_LMT]
		  , st.[ORD_OR_LAW_INC_CONST_COST_LMT]
		  , st.[ORD_OR_LAW_UNDAM_PART_LMT]
		  , st.[PRECIOUS_STONES_LMT]
		  , st.[PERS_EFFECTS_LMT]
		  , st.[POLLUTANT_CLEANUP_LMT]
		  , st.[PROP_PRESERV_LMT]
		  , st.[PROP_IN_TRANSIT_LMT]
		  , st.[PROP_OFFPREM_LMT]
		  , st.[RENTAL_VAL_LMT]
		  , st.[TREES_PERTREE_LMT]
		  , st.[TREES_PEROCC_LMT]
		  , st.[WATER_BACKUP_LMT]
		  , st.[WATER_BACKUP_FZ_ADV_LMT]
		  , st.[UTIL_SVCS_DIR_DAM_LMT]
		  , st.[VAL_PAPERS_OFFPREM_LMT]
		  , st.[VAL_PAPERS_LMT]
		  , st.[BUS_INTERR_LIMIT]
		  , st.[BUS_INTERR_DED]
		  , st.[BI_DEP_PROP_LMT]
		  , st.[BI_INT_COMP_OPS_LMT]
		  , st.[BI_TRANSIT_LIMIT]
		  , st.[BI_UTIL_SVCS_TE_LMT]
		  , st.[ML_TOTAL_PREM]
		  , st.[ML_AGG_LIMIT]
		  , st.[DO_PREM]
		  , st.[DO_LIMIT]
		  , st.[EPL_PREM]
		  , st.[EPL_LIMIT]
		  , st.[FIDUC_PREM]
		  , st.[FIDUC_LIMIT]
		  , st.[LRRO_USED]
		  , st.[CLUB_SALES]
		  , st.[REST_SALES]
		  , st.[LIQUOR_SALES]
		  , st.[NUM_SWIMMING_POOLS]
		  , st.[NUM_VEHICLES]
		  , st.[TOTAL_ASSETS]
		  , st.[TOTAL_REVENUE]
		  , st.[NUM_FTE]
		  , st.[NUM_PTE]
		  , st.[NUM_CA_FTE]
		  , st.[FID_PLAN_ASSETS]
		  , st.[AID_PLAN_PARTICIPANTS]
		  , st.[NUM_UNDERGROUND_TANKS]
		  , st.[UNDERGROUND_TANKS_LIMIT]
		  , st.[UNDERGROUND_TANKS_DED]
		  , st.[COINS_PERCENT]
		  , st.[PROP_IRPM]
		  , st.[CRIME_IRPM]
		  , st.[LIAB_SCH_RATE_FACTOR]
		  , st.[AUTO_SCH_RATE_FACTOR]
		  , st.[UMB_SCH_RATE_FACTOR]
		  , st.[DO_SCH_RATE_FACTOR]
		  , st.[EPL_SCH_RATE_FACTOR]
		  , st.[FID_SCH_RATE_FACTOR]
		  , st.[BLNKT_MOBILE_EQUIP_LIMIT]
		  , st.[GOLF_HOLES_LIMIT]
		  , st.[GOLF_COURSE_PROP_LIMIT]
		  , st.[EARTHQUAKE_LIMIT]
		  , st.[PROSHOP_SALES]
		  , st.[PROP_STOP_LOSS_IND]
		 	

		  -- New Columns added 31/08/2016
		    , st.ASSUMED_INDICATOR
			, st.CEDENT_CARRIER		
			, st.DEREG_INDICATOR		
			, st.ADMITTED_INDICATOR	
			, st.AFFILIATE_POL_EFF_DT	
			, st.AFFILIATE_POL_EXP_DT	
			, st.NYFTZ_CLASS		
			, st.NYFTZ_STAT_CODE		
			, st.PREMIUM_LOC_STATE
			, st.PREMIUM_LOC_ZIP	

	  FROM  [AW_SRC].[darwin].[DW_POLICY_VENTURE_COUNTRYCLUB] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.[VENTURE_SUBID]
					AND att_plcy.END_DATE = '12/31/9999'
			WHERE   st.transaction_id = ( SELECT     MAX(ISNULL(y.transaction_id, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_VENTURE_COUNTRYCLUB] y
							WHERE st.VENTURE_SUBID = y.VENTURE_SUBID
						)
				AND att_plcy.PLCY_NBR IS NOT NULL; 

                        
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

