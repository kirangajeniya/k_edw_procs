-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SME_PROFLIAB


    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SME_PROFLIAB]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SME_PROFLIAB

**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SME_PROFLIAB Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		12/23/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
**		03/15/2018	Tom Pickrell Add new fields from dragon 


***************************************************************************************************************************************/

     	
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SME_PROFLIAB];           	
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SME_PROFLIAB]
           ([PLCY_NBR]
           ,[SUBID]
           ,[POLICY_QUOTE_ID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TRANSACTION_ID]
           ,[TIMESTAMP]
           ,[PROFESSIONAL_BUSINESS]
           ,[TOT_FEES_LAST_COMPL_YR]
           ,[ENTER_FEES_AS]
           ,[TOT_PROF_ACTVTY_FEES]
           ,[ACCT_AUD_COMPTAX_FIN_INST]
           ,[ACCT_AUD_COMPTAX_QTD_COMP]
           ,[ACCT_AUD_COMPTAX_UNQ_COMP]
           ,[ACCT_COMPUTER_CONSULTANCY]
           ,[ACCT_DIRECTORSHIPS]
           ,[ACCT_EXECUTORSHIPS_TRUSTEES]
           ,[ACCT_GEN_ACCTCY_BOOKKEEPING]
           ,[ACCT_GEN_INS_COMMISS]
           ,[ACCT_INSOLVENCY_LIQ_RECVRSHP]
           ,[ACCT_MGMT_CONSULTANCY]
           ,[ACCT_MERG_ACQ]
           ,[ACCT_OTH_CONSULTANCY]
           ,[ACCT_OTH_INVEST_COMMISS]
           ,[ACCT_OTH_PURE_TAX]
           ,[ACCT_OTH_WORK]
           ,[ACCT_ACCT_PERSONAL_TAX]
           ,[ACCT_SECRETARIAL_SHARE_REG]
           ,[ACCT_STOCK_SHARE_COMMISS]
           ,[ACTRY_ANNUITIES_PERS]
           ,[ACTRY_INS_GEN_PERS]
           ,[ACTRY_INS_LIFE_PERS]
           ,[ACTRY_PENSION_FUND_MGMT_PERS]
           ,[ACTRY_COMP_CONTRACT_COMM]
           ,[ACTRY_EXPERT_WITNESS_COMM]
           ,[ACTRY_INS_GEN_COMM]
           ,[ACTRY_INS_LIFE_COMM]
           ,[ACTRY_PENSION_FUND_MGMT_COMM]
           ,[ARCH_CTOL_NEW_BUILD]
           ,[ARCH_CTOL_NONSTR_REFURB]
           ,[ARCH_CONSULTANCY]
           ,[ARCH_ABORTED_WORK]
           ,[ARCH_ACOUSTIC]
           ,[ARCH_BLDG_SURVEYING]
           ,[ARCH_CDM_PLNG_SUPERVISION]
           ,[ARCH_EXPERT_WITNESS]
           ,[ARCH_FEASIBILITY_STUDIES]
           ,[ARCH_FEES_PAID_CONS]
           ,[ARCH_INTERIOR_DESIGN]
           ,[ARCH_LANDSCAPE_ARCH]
           ,[ARCH_MECH_ENG_CONS]
           ,[ARCH_OTH_SURVEYS]
           ,[ARCH_PROJ_COORD]
           ,[ARCH_PROJ_MGMT]
           ,[ARCH_QUANT_SURVEYING]
           ,[ARCH_STRUCT_ENG_CONS]
           ,[ARCH_TOWN_PLANNING]
           ,[ARCH_VALUATIONS_PURCH_LEND]
           ,[ARCH_OTH_WORK]
           ,[DC_ARCHITECTURAL]
           ,[DC_ENG_BLDG_SVCS]
           ,[DC_ENG_CIVIL]
           ,[DC_ENG_ELECTRICAL]
           ,[DC_ENG_MECHANICAL]
           ,[DC_ENG_STRUCTURAL]
           ,[DC_ENVIRONMENTAL]
           ,[DC_HVAC]
           ,[DC_INTERIOR_DESIGN]
           ,[DC_SOIL_FOUNDTN_UNDERPINNING]
           ,[DC_OTHER]
           ,[NFEE_DUTY_TO_WARN_EXT]
           ,[NFEE_TURNOVER]
           ,[NFEE_FEES_DES_TECH_SVCS]
           ,[NFEE_FEES_PM_SVCS]
           ,[NFEE_TO_CONTING_DES_LIAB]
           ,[NFEE_TO_CONST_ONLY]
           ,[NFEE_OTH_TURNOVER]
           ,[ENG_ABORTED_WORK]
           ,[ENG_ARCHL_CONSULTANCY]
           ,[ENG_BLDG_SVCS]
           ,[ENG_BLDG_SURVEYING]
           ,[ENG_CIVIL]
           ,[ENG_ELECTRICAL]
           ,[ENG_ENVIRONMENTAL]
           ,[ENG_EXPERT_WITNESS]
           ,[ENG_FEASIBILITY_STUDIES]
           ,[ENG_HVAC]
           ,[ENG_LAB_ANALYSIS]
           ,[ENG_LAND_SURVEY]
           ,[ENG_MECHANICAL]
           ,[ENG_PROCESS_ENG]
           ,[ENG_PROJ_COORD]
           ,[ENG_PROJ_MGMT]
           ,[ENG_QUANT_SURVEYING]
           ,[ENG_SETTING_OUT]
           ,[ENG_SOIL_TESTING]
           ,[ENG_STRUCTURAL]
           ,[ENG_STRUCTURAL_SURVEYS]
           ,[ENG_TOWN_PLANNING]
           ,[ENG_VALUATIONS_EXISTING_PROP]
           ,[ENG_OTH_WORK]
           ,[CTYP_CHURCHES_ECCLES]
           ,[CTYP_ROADS_MOTORWAYS]
           ,[CTYP_SECURITY]
           ,[CTYP_FIRE_PROTECTION]
           ,[CTYP_LOW_RISE_HOUSING]
           ,[CTYP_HIGH_RISE_HOUSING]
           ,[CTYP_INDUSTR_FACT_WH]
           ,[CTYP_WATER_SEWAGE]
           ,[CTYP_FLOORING]
           ,[CTYP_HOSPITALS]
           ,[CTYP_LEISURE]
           ,[CTYP_DEMOLITION]
           ,[CTYP_FOUNDTNS_UNDERPINNINGS]
           ,[CTYP_CHEM_PETROCHEM]
           ,[CTYP_CLADDING_FENESTRATION]
           ,[CTYP_GLAZING]
           ,[CTYP_PILING]
           ,[CTYP_NUCLEAR]
           ,[CTYP_OTHER]
           ,[ENVC_ACCOUSTIC_ENG]
           ,[ENVC_AIR_POLL_ASSESS]
           ,[ENVC_ASBESTOS_PM_REMED]
           ,[ENVC_CHEM_ENG]
           ,[ENVC_CONTAM_LAND_ID]
           ,[ENVC_CONTAM_LAND_ASSESS]
           ,[ENVC_CONTAM_LAND_REMED_DES]
           ,[ENVC_CONTAM_LAND_REMED_PM]
           ,[ENVC_ECOLOGICAL_CONS]
           ,[ENVC_EMC_COMPATIB_TEST]
           ,[ENVC_ENERGY_CONSERV]
           ,[ENVC_ENG_PROCESS]
           ,[ENVC_ENVIRON_ASSESS]
           ,[ENVC_ENVIRON_MGMT_SYS_ADV]
           ,[ENVC_ENVIRON_POL_ADV]
           ,[ENVC_FLOOD_RISK__ASSESS]
           ,[ENVC_FLOOD_RISK_MIT_PREV]
           ,[ENVC_FORENSIC_SVCS]
           ,[ENVC_GEOLOGY]
           ,[ENVC_GEOTECH_ENG]
           ,[ENVC_HEALTH_SAFETY_CONS]
           ,[ENVC_HYDRAULIC_ENG]
           ,[ENVC_HYDROGEOLOGY]
           ,[ENVC_LAB_TEST_INTERPRETIVE]
           ,[ENVC_LAB_TEST_FACTUAL]
           ,[ENVC_LANDFILL_SITE_MGMT_DES]
           ,[ENVC_MARINE_SURVEY_NONVES]
           ,[ENVC_MICROBIOLOGICAL]
           ,[ENVC_OCEANOGRAPHY]
           ,[ENVC_PHARM_CLIN_TRIAL_MGMT]
           ,[ENVC_PHARM_PROD_DEV]
           ,[ENVC_PHARM_REG_COMPL]
           ,[ENVC_PLANNING_SUPERVISOR]
           ,[ENVC_PROD_DEV]
           ,[ENVC_PROD_MGMT]
           ,[ENVC_QUAL_ASSUR_SYS_DEV]
           ,[ENVC_REG_COMPLIANCE_ADV]
           ,[ENVC_RESEARCH_SVCS]
           ,[ENVC_SURV_LAND_SETTING_OUT]
           ,[ENVC_SURV_UNDERGROUND]
           ,[ENVC_TOXICOLOGY]
           ,[ENVC_WASTEDISP_TREAT_ADV]
           ,[ENVC_WASTEDISP_TREAT_ENG_SOL]
           ,[ENVC_ZOOLOGY]
           ,[ENVC_OTHER]
           ,[ASBS_AIR_TEST_MONITOR]
           ,[ASBS_ASBESTOS_MGMT_PLANS]
           ,[ASBS_ASBESTOS_TEST_ONLY]
           ,[ASBS_CONSULT_INTERPRTV_INCL]
           ,[ASBS_PROJ_MGMT]
           ,[ASBS_TECH_SUPERVSN_HSE_LIC]
           ,[ASBS_TYPE_ONE_MDHS100]
           ,[ASBS_TYPE_TWO_MDHS100]
           ,[ASBS_TYPE_THREE_MDHS100]
           ,[ASBS_OTHER]
           ,[LAB_ACOUSTICS]
           ,[LAB_ASBESTOS_ANALYSIS]
           ,[LAB_ASBESTOS_SAMPLING]
           ,[LAB_BALLISTICS_EXPLOSIVES]
           ,[LAB_CHEMICAL]
           ,[LAB_CONSTRUCT_BLDG_MAT]
           ,[LAB_ELECTRICAL_EMC]
           ,[LAB_ENG_MATERIALS_MACHINARY]
           ,[LAB_ENVIRONMENTAL]
           ,[LAB_FOOD_PRODUCTION]
           ,[LAB_FORENSIC_MED_VET]
           ,[LAB_FUELS_OILS_LUBE]
           ,[LAB_HEALTH_OCCUP_HYGIENE]
           ,[LAB_PERS_PROTECTV_EQUIP]
           ,[LAB_PHARMACEUTICAL]
           ,[LAB_PRODUCTS]
           ,[LAB_RADIATION_RADIOCHEM]
           ,[LAB_TEXTILES_OTH_MATERIALS]
           ,[LAB_TOYS_CHILDCARE_PROD]
           ,[LAB_OTHER]
           ,[BROK_ACCIDENT_INCL_PL_COMM]
           ,[BROK_ACCIDENT_INCL_PL_PERS]
           ,[BROK_AVIATION_MARINE_COMM]
           ,[BROK_AVIATION_MARINE_PERS]
           ,[BROK_BLOODSTOCK_COMM]
           ,[BROK_BLDG_SOC_AGENCY_COMM]
           ,[BROK_BLDG_SOC_AGENCY_PERS]
           ,[BROK_COMPUTER_CONSULT_PERS]
           ,[BROK_COMPUTER_CONSTUL_COMM]
           ,[BROK_HOUSEHOLD_PERS]
           ,[BROK_INVESTMENTS_COMM]
           ,[BROK_INVESTMENTS_PERS]
           ,[BROK_LOSSASSESS_CLMS_ADJ_COMM]
           ,[BROK_MORT_BROKING_COMM]
           ,[BROK_MORT_BROKING_PERS]
           ,[BROK_MOTOR_COMM]
           ,[BROK_MOTOR_PERS]
           ,[BROK_OTH_COMMERCIAL_COMM]
           ,[BROK_OTH_CONSULT_COMM]
           ,[BROK_OTH_CONSULT_PERS]
           ,[BROK_OTH_LIFE_COMM]
           ,[BROK_OTH_LIFE_PERS]
           ,[BROK_OTH_PERSONAL_PERS]
           ,[BROK_OTH_WORK_COMM]
           ,[BROK_OTH_WORK_PERS]
           ,[BROK_PENSIONS_COMM]
           ,[BROK_PENSIONS_PERS]
           ,[BROK_REINSURANCE_COMM]
           ,[BROK_RISK_MGMT_COMM]
           ,[IT_ASP_APP_SVC_PROV]
           ,[IT_BESPOKE_SW]
           ,[IT_CUSTOMISABLE_SW]
           ,[IT_DATA_PROCESSING]
           ,[IT_FACILITIES_MGMT]
           ,[IT_GEN_COMPUTER_ADV]
           ,[IT_HW_MAINT_INSTALL]
           ,[IT_ISP]
           ,[IT_PKGD_SW_TP]
           ,[IT_PKGD_SW_OWN]
           ,[IT_PROCUREMENT_CONSULT]
           ,[IT_PROJ_MGMT]
           ,[IT_SALE_SUPPLY_HW]
           ,[IT_SW_INSTALL]
           ,[IT_SW_MAINT]
           ,[IT_STRATEGIC_PLANNING]
           ,[IT_SYSTEMS_ANALYSIS]
           ,[IT_SYSTEMS_AUDIT]
           ,[IT_TRAINING]
           ,[IT_TROUBLE_SHOOTING]
           ,[IT_WEB_DESIGN]
           ,[IT_OTHER]
           ,[MGMT_FINANCIAL_MGMT]
           ,[MGMT_HEALTH_SAFETY]
           ,[MGMT_HEALTHCARE]
           ,[MGMT_HUMAN_RESOURCES]
           ,[MGMT_INFO_TECH]
           ,[MGMT_INTERIM_MGMT]
           ,[MGMT_MNFTG_PROD_PROCESS]
           ,[MGMT_MARKETING]
           ,[MGMT_PROJ_MGMT]
           ,[MGMT_PUBLIC_RELATIONS]
           ,[MGMT_QUAL_ASSURANCE]
           ,[MGMT_STRATEGIC_CONSULT]
           ,[MGMT_TRAINING]
           ,[MGMT_OTH_WORK]
           ,[MGMTCT_ENGINEERING]
           ,[MGMTCT_FINANCIAL_INST]
           ,[MGMTCT_GOVERNMENT]
           ,[MGMTCT_MANUFACTURE_DIST]
           ,[MGMTCT_PHARMACEUTICAL]
           ,[MGMTCT_PROFESSIONS]
           ,[MGMTCT_OTHER]
           ,[MED_DIRECT_MAIL_MKTG]
           ,[MED_DISTRIBUTION_T_O]
           ,[MED_FILM_PROD_T_O]
           ,[MED_GAMES_COMPT_FEES]
           ,[MED_GRAPHIC_DESIGN_FEES]
           ,[MED_MKT_RESEARCH_PR_FEES]
           ,[MED_MEDIA_BUYER_NON_TV_T_O]
           ,[MED_MEDIA_BUYER_TV_T_O]
           ,[MED_NON_TV_ADVERTISING_T_O]
           ,[MED_POST_FILM_PROD_T_O]
           ,[MED_PRINTING_SVCS_T_O]
           ,[MED_PROMO_MATERIALS_T_O]
           ,[MED_PUBLISHING_T_O]
           ,[MED_RADIO_BROADCAST_T_O]
           ,[MED_SATELLITE_BROADCAST_T_O]
           ,[MED_SUBSIDIARY_RIGHTS_T_O]
           ,[MED_TV_BROADCAST_T_O]
           ,[MED_TV_ADVERTISING_T_O]
           ,[MED_OTHER]
           ,[FIN_ACTUARIAL_SVCS]
           ,[FIN_CORPORATE_FINANCE]
           ,[FIN_GEN_CORP_SVC_PROV_SVCS]
           ,[FIN_INVESTMENT_FUND]
           ,[FIN_PROP_MGMT_SVCS]
           ,[FIN_TRUST_ADMIN]
           ,[GEN_ACCIDENT_INVESTIGATORS]
           ,[GEN_AGRONOMISTS]
           ,[GEN_AQUATIC_ENG]
           ,[GEN_ARBITRATORS]
           ,[GEN_ARBORISTS]
           ,[GEN_BAILIFFS]
           ,[GEN_CAREER_GUIDANCE_SVCS]
           ,[GEN_CATTLE_EMBRYO_XFER]
           ,[GEN_CEREAL_GROWING_ADVISORS]
           ,[GEN_CHAMBER_OF_COMMERCE]
           ,[GEN_CHARITIES_GROSS_REV]
           ,[GEN_CLUBS_OTH]
           ,[GEN_CLUBS_SPORTS]
           ,[GEN_COMMUNICATION_CONSULT]
           ,[GEN_COMPANY_FORMATION]
           ,[GEN_CREDIT_REF_SVCS]
           ,[GEN_DOCUMENT_STORAGE]
           ,[GEN_ENERGY_CONSERVATION]
           ,[GEN_EU_CONSULT]
           ,[GEN_EXHIBITION_DESIGNERS]
           ,[GEN_FACILITIES_MGMT]
           ,[GEN_FIELD_TESTING_AGRO_CHEM]
           ,[GEN_FISH_FARM_CONSULT]
           ,[GEN_FORENSIC_INVESTIGATORS]
           ,[GEN_FORESTRY_CONSULT]
           ,[GEN_FUND_MGRS]
           ,[GEN_HEALTH_SAFETY_CONSULT]
           ,[GEN_IMPORT_EXPORT_CONSULT]
           ,[GEN_INTRO_AGENCIES]
           ,[GEN_IRRIGATION_CONSULT]
           ,[GEN_LANDSCAPE_ARCHITECTS]
           ,[GEN_LAW_COSTS_DRAFTSMEN]
           ,[GEN_LECTURERS]
           ,[GEN_LETTING_AGENTS_COMM]
           ,[GEN_LETTING_AGENTS_RES]
           ,[GEN_LIGHTING_CONSULT]
           ,[GEN_LOSS_ADJUSTERS]
           ,[GEN_NON_DESTRUCTIVE_TEST_HIGH]
           ,[GEN_NON_DESTRUCTIVE_TEST_LOW]
           ,[GEN_NVH_CONSULT]
           ,[GEN_PATENT_AGENTS]
           ,[GEN_PHOTOGRAPHERS_FASHION]
           ,[GEN_PHOTOGRAPHERS_OTH]
           ,[GEN_PRINTERS]
           ,[GEN_PRIVATE_INVESTIGATIONS]
           ,[GEN_PROF_BODY]
           ,[GEN_RECRUITMENT_CONSULT_PERM]
           ,[GEN_RECRUITMENT_CONSULT_TEMP]
           ,[GEN_RESEARCHERS]
           ,[GEN_RISK_MGMT_CONSULT]
           ,[GEN_SECURITY_CONSULT]
           ,[GEN_SHIP_BROKERS]
           ,[GEN_TEACHERS]
           ,[GEN_PHONE_ANSW_SVCS]
           ,[GEN_THEATRICAL_CONSULT]
           ,[GEN_TRADE_ASSOC]
           ,[GEN_TRAINING_ORG]
           ,[GEN_TRANSLATORS]
           ,[GEN_TREE_SURGEONS]
           ,[GEN_WELFARE_COUNSEL]
           ,[GEN_ZOOLOGISTS]
           ,[GEN_OTH_WORK]
           ,[SURV_ARCHITECTURAL]
           ,[SURV_AUCTIONEERING]
           ,[SURV_BLDG_SOC_AGENCY]
           ,[SURV_BLDG_SURVEYING]
           ,[SURV_DEV_CONSULT]
           ,[SURV_EMPLOYERS_AGENT]
           ,[SURV_ENVIRONMENTAL]
           ,[SURV_ESTATE_AGENCY_COMM]
           ,[SURV_ESTATE_AGENCY_RES]
           ,[SURV_EXPERT_WITNESS]
           ,[SURV_FACILITIES_MGMT]
           ,[SURV_FINANCIAL_SVCS]
           ,[SURV_GEN_INS_BUS]
           ,[SURV_GEN_PRACTICES]
           ,[SURV_INVESTMENT_AGENCY]
           ,[SURV_LAND_MGMT]
           ,[SURV_LAND_SETTING_OUT]
           ,[SURV_MIN_HYDROGRAPH_SURVEYING]
           ,[SURV_PLANNING_SUPERVISOR]
           ,[SURV_PROJ_COORDINATION]
           ,[SURV_PROJ_MGMT]
           ,[SURV_PROP_MGMT_COMM]
           ,[SURV_PROP_MGMT_RES]
           ,[SURV_QUANTITY_SURVEYING]
           ,[SURV_RENT_REVIEWS_LEASE_RENEW]
           ,[SURV_SURVEYS_LENDING_COMM]
           ,[SURV_SURVEYS_LENDING_RES]
           ,[SURV_SURVEYS_OTH_COMM]
           ,[SURV_SURVEYS_OTH_RES]
           ,[SURV_TOWN_PLANNING]
           ,[SURV_VALUATIONS_LENDING_COMM]
           ,[SURV_VALUATIONS_LENDING_RES]
           ,[SURV_VALUATIONS_OTH_COMM]
           ,[SURV_VALUATIONS_OTH_RES]
           ,[SURV_OTH_WORK]
           ,[DC_CLAD_GLAZ_CW]
           ,[DC_GEN_BUILD_CONTRACTOR]
           ,[DC_MACHINERY_PRODUCT]
           ,[DC_PROCESS_ENGINEERING]
           ,[DC_PROPERTY_DEVELOPERS]
           ,[DC_RAILWAYS]
           ,[DC_SOLAR_PANNELS]
           ,[SURV_LAND_SURVEYING])

		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR 
			, st.[SMEPROFLIAB_SUBID] AS SUBID
			, st.[POLICY_QUOTE_ID]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[PROFESSIONAL_BUSINESS]
			, st.[TOT_FEES_LAST_COMPL_YR]
			, st.[ENTER_FEES_AS]
			, st.[TOT_PROF_ACTVTY_FEES]
			, st.[ACCT_AUD_COMPTAX_FIN_INST]
			, st.[ACCT_AUD_COMPTAX_QTD_COMP]
			, st.[ACCT_AUD_COMPTAX_UNQ_COMP]
			, st.[ACCT_COMPUTER_CONSULTANCY]
			, st.[ACCT_DIRECTORSHIPS]
			, st.[ACCT_EXECUTORSHIPS_TRUSTEES]
			, st.[ACCT_GEN_ACCTCY_BOOKKEEPING]
			, st.[ACCT_GEN_INS_COMMISS]
			, st.[ACCT_INSOLVENCY_LIQ_RECVRSHP]
			, st.[ACCT_MGMT_CONSULTANCY]
			, st.[ACCT_MERG_ACQ]
			, st.[ACCT_OTH_CONSULTANCY]
			, st.[ACCT_OTH_INVEST_COMMISS]
			, st.[ACCT_OTH_PURE_TAX]
			, st.[ACCT_OTH_WORK]
			, st.[ACCT_ACCT_PERSONAL_TAX]
			, st.[ACCT_SECRETARIAL_SHARE_REG]
			, st.[ACCT_STOCK_SHARE_COMMISS]
			, st.[ACTRY_ANNUITIES_PERS]
			, st.[ACTRY_INS_GEN_PERS]
			, st.[ACTRY_INS_LIFE_PERS]
			, st.[ACTRY_PENSION_FUND_MGMT_PERS]
			, st.[ACTRY_COMP_CONTRACT_COMM]
			, st.[ACTRY_EXPERT_WITNESS_COMM]
			, st.[ACTRY_INS_GEN_COMM]
			, st.[ACTRY_INS_LIFE_COMM]
			, st.[ACTRY_PENSION_FUND_MGMT_COMM]
			, st.[ARCH_CTOL_NEW_BUILD]
			, st.[ARCH_CTOL_NONSTR_REFURB]
			, st.[ARCH_CONSULTANCY]
			, st.[ARCH_ABORTED_WORK]
			, st.[ARCH_ACOUSTIC]
			, st.[ARCH_BLDG_SURVEYING]
			, st.[ARCH_CDM_PLNG_SUPERVISION]
			, st.[ARCH_EXPERT_WITNESS]
			, st.[ARCH_FEASIBILITY_STUDIES]
			, st.[ARCH_FEES_PAID_CONS]
			, st.[ARCH_INTERIOR_DESIGN]
			, st.[ARCH_LANDSCAPE_ARCH]
			, st.[ARCH_MECH_ENG_CONS]
			, st.[ARCH_OTH_SURVEYS]
			, st.[ARCH_PROJ_COORD]
			, st.[ARCH_PROJ_MGMT]
			, st.[ARCH_QUANT_SURVEYING]
			, st.[ARCH_STRUCT_ENG_CONS]
			, st.[ARCH_TOWN_PLANNING]
			, st.[ARCH_VALUATIONS_PURCH_LEND]
			, st.[ARCH_OTH_WORK]
			, st.[DC_ARCHITECTURAL]
			, st.[DC_ENG_BLDG_SVCS]
			, st.[DC_ENG_CIVIL]
			, st.[DC_ENG_ELECTRICAL]
			, st.[DC_ENG_MECHANICAL]
			, st.[DC_ENG_STRUCTURAL]
			, st.[DC_ENVIRONMENTAL]
			, st.[DC_HVAC]
			, st.[DC_INTERIOR_DESIGN]
			, st.[DC_SOIL_FOUNDTN_UNDERPINNING]
			, st.[DC_OTHER]
			, st.[NFEE_DUTY_TO_WARN_EXT]
			, st.[NFEE_TURNOVER]
			, st.[NFEE_FEES_DES_TECH_SVCS]
			, st.[NFEE_FEES_PM_SVCS]
			, st.[NFEE_TO_CONTING_DES_LIAB]
			, st.[NFEE_TO_CONST_ONLY]
			, st.[NFEE_OTH_TURNOVER]
			, st.[ENG_ABORTED_WORK]
			, st.[ENG_ARCHL_CONSULTANCY]
			, st.[ENG_BLDG_SVCS]
			, st.[ENG_BLDG_SURVEYING]
			, st.[ENG_CIVIL]
			, st.[ENG_ELECTRICAL]
			, st.[ENG_ENVIRONMENTAL]
			, st.[ENG_EXPERT_WITNESS]
			, st.[ENG_FEASIBILITY_STUDIES]
			, st.[ENG_HVAC]
			, st.[ENG_LAB_ANALYSIS]
			, st.[ENG_LAND_SURVEY]
			, st.[ENG_MECHANICAL]
			, st.[ENG_PROCESS_ENG]
			, st.[ENG_PROJ_COORD]
			, st.[ENG_PROJ_MGMT]
			, st.[ENG_QUANT_SURVEYING]
			, st.[ENG_SETTING_OUT]
			, st.[ENG_SOIL_TESTING]
			, st.[ENG_STRUCTURAL]
			, st.[ENG_STRUCTURAL_SURVEYS]
			, st.[ENG_TOWN_PLANNING]
			, st.[ENG_VALUATIONS_EXISTING_PROP]
			, st.[ENG_OTH_WORK]
			, st.[CTYP_CHURCHES_ECCLES]
			, st.[CTYP_ROADS_MOTORWAYS]
			, st.[CTYP_SECURITY]
			, st.[CTYP_FIRE_PROTECTION]
			, st.[CTYP_LOW_RISE_HOUSING]
			, st.[CTYP_HIGH_RISE_HOUSING]
			, st.[CTYP_INDUSTR_FACT_WH]
			, st.[CTYP_WATER_SEWAGE]
			, st.[CTYP_FLOORING]
			, st.[CTYP_HOSPITALS]
			, st.[CTYP_LEISURE]
			, st.[CTYP_DEMOLITION]
			, st.[CTYP_FOUNDTNS_UNDERPINNINGS]
			, st.[CTYP_CHEM_PETROCHEM]
			, st.[CTYP_CLADDING_FENESTRATION]
			, st.[CTYP_GLAZING]
			, st.[CTYP_PILING]
			, st.[CTYP_NUCLEAR]
			, st.[CTYP_OTHER]
			, st.[ENVC_ACCOUSTIC_ENG]
			, st.[ENVC_AIR_POLL_ASSESS]
			, st.[ENVC_ASBESTOS_PM_REMED]
			, st.[ENVC_CHEM_ENG]
			, st.[ENVC_CONTAM_LAND_ID]
			, st.[ENVC_CONTAM_LAND_ASSESS]
			, st.[ENVC_CONTAM_LAND_REMED_DES]
			, st.[ENVC_CONTAM_LAND_REMED_PM]
			, st.[ENVC_ECOLOGICAL_CONS]
			, st.[ENVC_EMC_COMPATIB_TEST]
			, st.[ENVC_ENERGY_CONSERV]
			, st.[ENVC_ENG_PROCESS]
			, st.[ENVC_ENVIRON_ASSESS]
			, st.[ENVC_ENVIRON_MGMT_SYS_ADV]
			, st.[ENVC_ENVIRON_POL_ADV]
			, st.[ENVC_FLOOD_RISK__ASSESS]
			, st.[ENVC_FLOOD_RISK_MIT_PREV]
			, st.[ENVC_FORENSIC_SVCS]
			, st.[ENVC_GEOLOGY]
			, st.[ENVC_GEOTECH_ENG]
			, st.[ENVC_HEALTH_SAFETY_CONS]
			, st.[ENVC_HYDRAULIC_ENG]
			, st.[ENVC_HYDROGEOLOGY]
			, st.[ENVC_LAB_TEST_INTERPRETIVE]
			, st.[ENVC_LAB_TEST_FACTUAL]
			, st.[ENVC_LANDFILL_SITE_MGMT_DES]
			, st.[ENVC_MARINE_SURVEY_NONVES]
			, st.[ENVC_MICROBIOLOGICAL]
			, st.[ENVC_OCEANOGRAPHY]
			, st.[ENVC_PHARM_CLIN_TRIAL_MGMT]
			, st.[ENVC_PHARM_PROD_DEV]
			, st.[ENVC_PHARM_REG_COMPL]
			, st.[ENVC_PLANNING_SUPERVISOR]
			, st.[ENVC_PROD_DEV]
			, st.[ENVC_PROD_MGMT]
			, st.[ENVC_QUAL_ASSUR_SYS_DEV]
			, st.[ENVC_REG_COMPLIANCE_ADV]
			, st.[ENVC_RESEARCH_SVCS]
			, st.[ENVC_SURV_LAND_SETTING_OUT]
			, st.[ENVC_SURV_UNDERGROUND]
			, st.[ENVC_TOXICOLOGY]
			, st.[ENVC_WASTEDISP_TREAT_ADV]
			, st.[ENVC_WASTEDISP_TREAT_ENG_SOL]
			, st.[ENVC_ZOOLOGY]
			, st.[ENVC_OTHER]
			, st.[ASBS_AIR_TEST_MONITOR]
			, st.[ASBS_ASBESTOS_MGMT_PLANS]
			, st.[ASBS_ASBESTOS_TEST_ONLY]
			, st.[ASBS_CONSULT_INTERPRTV_INCL]
			, st.[ASBS_PROJ_MGMT]
			, st.[ASBS_TECH_SUPERVSN_HSE_LIC]
			, st.[ASBS_TYPE_ONE_MDHS100]
			, st.[ASBS_TYPE_TWO_MDHS100]
			, st.[ASBS_TYPE_THREE_MDHS100]
			, st.[ASBS_OTHER]
			, st.[LAB_ACOUSTICS]
			, st.[LAB_ASBESTOS_ANALYSIS]
			, st.[LAB_ASBESTOS_SAMPLING]
			, st.[LAB_BALLISTICS_EXPLOSIVES]
			, st.[LAB_CHEMICAL]
			, st.[LAB_CONSTRUCT_BLDG_MAT]
			, st.[LAB_ELECTRICAL_EMC]
			, st.[LAB_ENG_MATERIALS_MACHINARY]
			, st.[LAB_ENVIRONMENTAL]
			, st.[LAB_FOOD_PRODUCTION]
			, st.[LAB_FORENSIC_MED_VET]
			, st.[LAB_FUELS_OILS_LUBE]
			, st.[LAB_HEALTH_OCCUP_HYGIENE]
			, st.[LAB_PERS_PROTECTV_EQUIP]
			, st.[LAB_PHARMACEUTICAL]
			, st.[LAB_PRODUCTS]
			, st.[LAB_RADIATION_RADIOCHEM]
			, st.[LAB_TEXTILES_OTH_MATERIALS]
			, st.[LAB_TOYS_CHILDCARE_PROD]
			, st.[LAB_OTHER]
			, st.[BROK_ACCIDENT_INCL_PL_COMM]
			, st.[BROK_ACCIDENT_INCL_PL_PERS]
			, st.[BROK_AVIATION_MARINE_COMM]
			, st.[BROK_AVIATION_MARINE_PERS]
			, st.[BROK_BLOODSTOCK_COMM]
			, st.[BROK_BLDG_SOC_AGENCY_COMM]
			, st.[BROK_BLDG_SOC_AGENCY_PERS]
			, st.[BROK_COMPUTER_CONSULT_PERS]
			, st.[BROK_COMPUTER_CONSTUL_COMM]
			, st.[BROK_HOUSEHOLD_PERS]
			, st.[BROK_INVESTMENTS_COMM]
			, st.[BROK_INVESTMENTS_PERS]
			, st.[BROK_LOSSASSESS_CLMS_ADJ_COMM]
			, st.[BROK_MORT_BROKING_COMM]
			, st.[BROK_MORT_BROKING_PERS]
			, st.[BROK_MOTOR_COMM]
			, st.[BROK_MOTOR_PERS]
			, st.[BROK_OTH_COMMERCIAL_COMM]
			, st.[BROK_OTH_CONSULT_COMM]
			, st.[BROK_OTH_CONSULT_PERS]
			, st.[BROK_OTH_LIFE_COMM]
			, st.[BROK_OTH_LIFE_PERS]
			, st.[BROK_OTH_PERSONAL_PERS]
			, st.[BROK_OTH_WORK_COMM]
			, st.[BROK_OTH_WORK_PERS]
			, st.[BROK_PENSIONS_COMM]
			, st.[BROK_PENSIONS_PERS]
			, st.[BROK_REINSURANCE_COMM]
			, st.[BROK_RISK_MGMT_COMM]
			, st.[IT_ASP_APP_SVC_PROV]
			, st.[IT_BESPOKE_SW]
			, st.[IT_CUSTOMISABLE_SW]
			, st.[IT_DATA_PROCESSING]
			, st.[IT_FACILITIES_MGMT]
			, st.[IT_GEN_COMPUTER_ADV]
			, st.[IT_HW_MAINT_INSTALL]
			, st.[IT_ISP]
			, st.[IT_PKGD_SW_TP]
			, st.[IT_PKGD_SW_OWN]
			, st.[IT_PROCUREMENT_CONSULT]
			, st.[IT_PROJ_MGMT]
			, st.[IT_SALE_SUPPLY_HW]
			, st.[IT_SW_INSTALL]
			, st.[IT_SW_MAINT]
			, st.[IT_STRATEGIC_PLANNING]
			, st.[IT_SYSTEMS_ANALYSIS]
			, st.[IT_SYSTEMS_AUDIT]
			, st.[IT_TRAINING]
			, st.[IT_TROUBLE_SHOOTING]
			, st.[IT_WEB_DESIGN]
			, st.[IT_OTHER]
			, st.[MGMT_FINANCIAL_MGMT]
			, st.[MGMT_HEALTH_SAFETY]
			, st.[MGMT_HEALTHCARE]
			, st.[MGMT_HUMAN_RESOURCES]
			, st.[MGMT_INFO_TECH]
			, st.[MGMT_INTERIM_MGMT]
			, st.[MGMT_MNFTG_PROD_PROCESS]
			, st.[MGMT_MARKETING]
			, st.[MGMT_PROJ_MGMT]
			, st.[MGMT_PUBLIC_RELATIONS]
			, st.[MGMT_QUAL_ASSURANCE]
			, st.[MGMT_STRATEGIC_CONSULT]
			, st.[MGMT_TRAINING]
			, st.[MGMT_OTH_WORK]
			, st.[MGMTCT_ENGINEERING]
			, st.[MGMTCT_FINANCIAL_INST]
			, st.[MGMTCT_GOVERNMENT]
			, st.[MGMTCT_MANUFACTURE_DIST]
			, st.[MGMTCT_PHARMACEUTICAL]
			, st.[MGMTCT_PROFESSIONS]
			, st.[MGMTCT_OTHER]
			, st.[MED_DIRECT_MAIL_MKTG]
			, st.[MED_DISTRIBUTION_T_O]
			, st.[MED_FILM_PROD_T_O]
			, st.[MED_GAMES_COMPT_FEES]
			, st.[MED_GRAPHIC_DESIGN_FEES]
			, st.[MED_MKT_RESEARCH_PR_FEES]
			, st.[MED_MEDIA_BUYER_NON_TV_T_O]
			, st.[MED_MEDIA_BUYER_TV_T_O]
			, st.[MED_NON_TV_ADVERTISING_T_O]
			, st.[MED_POST_FILM_PROD_T_O]
			, st.[MED_PRINTING_SVCS_T_O]
			, st.[MED_PROMO_MATERIALS_T_O]
			, st.[MED_PUBLISHING_T_O]
			, st.[MED_RADIO_BROADCAST_T_O]
			, st.[MED_SATELLITE_BROADCAST_T_O]
			, st.[MED_SUBSIDIARY_RIGHTS_T_O]
			, st.[MED_TV_BROADCAST_T_O]
			, st.[MED_TV_ADVERTISING_T_O]
			, st.[MED_OTHER]
			, st.[FIN_ACTUARIAL_SVCS]
			, st.[FIN_CORPORATE_FINANCE]
			, st.[FIN_GEN_CORP_SVC_PROV_SVCS]
			, st.[FIN_INVESTMENT_FUND]
			, st.[FIN_PROP_MGMT_SVCS]
			, st.[FIN_TRUST_ADMIN]
			, st.[GEN_ACCIDENT_INVESTIGATORS]
			, st.[GEN_AGRONOMISTS]
			, st.[GEN_AQUATIC_ENG]
			, st.[GEN_ARBITRATORS]
			, st.[GEN_ARBORISTS]
			, st.[GEN_BAILIFFS]
			, st.[GEN_CAREER_GUIDANCE_SVCS]
			, st.[GEN_CATTLE_EMBRYO_XFER]
			, st.[GEN_CEREAL_GROWING_ADVISORS]
			, st.[GEN_CHAMBER_OF_COMMERCE]
			, st.[GEN_CHARITIES_GROSS_REV]
			, st.[GEN_CLUBS_OTH]
			, st.[GEN_CLUBS_SPORTS]
			, st.[GEN_COMMUNICATION_CONSULT]
			, st.[GEN_COMPANY_FORMATION]
			, st.[GEN_CREDIT_REF_SVCS]
			, st.[GEN_DOCUMENT_STORAGE]
			, st.[GEN_ENERGY_CONSERVATION]
			, st.[GEN_EU_CONSULT]
			, st.[GEN_EXHIBITION_DESIGNERS]
			, st.[GEN_FACILITIES_MGMT]
			, st.[GEN_FIELD_TESTING_AGRO_CHEM]
			, st.[GEN_FISH_FARM_CONSULT]
			, st.[GEN_FORENSIC_INVESTIGATORS]
			, st.[GEN_FORESTRY_CONSULT]
			, st.[GEN_FUND_MGRS]
			, st.[GEN_HEALTH_SAFETY_CONSULT]
			, st.[GEN_IMPORT_EXPORT_CONSULT]
			, st.[GEN_INTRO_AGENCIES]
			, st.[GEN_IRRIGATION_CONSULT]
			, st.[GEN_LANDSCAPE_ARCHITECTS]
			, st.[GEN_LAW_COSTS_DRAFTSMEN]
			, st.[GEN_LECTURERS]
			, st.[GEN_LETTING_AGENTS_COMM]
			, st.[GEN_LETTING_AGENTS_RES]
			, st.[GEN_LIGHTING_CONSULT]
			, st.[GEN_LOSS_ADJUSTERS]
			, st.[GEN_NON_DESTRUCTIVE_TEST_HIGH]
			, st.[GEN_NON_DESTRUCTIVE_TEST_LOW]
			, st.[GEN_NVH_CONSULT]
			, st.[GEN_PATENT_AGENTS]
			, st.[GEN_PHOTOGRAPHERS_FASHION]
			, st.[GEN_PHOTOGRAPHERS_OTH]
			, st.[GEN_PRINTERS]
			, st.[GEN_PRIVATE_INVESTIGATIONS]
			, st.[GEN_PROF_BODY]
			, st.[GEN_RECRUITMENT_CONSULT_PERM]
			, st.[GEN_RECRUITMENT_CONSULT_TEMP]
			, st.[GEN_RESEARCHERS]
			, st.[GEN_RISK_MGMT_CONSULT]
			, st.[GEN_SECURITY_CONSULT]
			, st.[GEN_SHIP_BROKERS]
			, st.[GEN_TEACHERS]
			, st.[GEN_PHONE_ANSW_SVCS]
			, st.[GEN_THEATRICAL_CONSULT]
			, st.[GEN_TRADE_ASSOC]
			, st.[GEN_TRAINING_ORG]
			, st.[GEN_TRANSLATORS]
			, st.[GEN_TREE_SURGEONS]
			, st.[GEN_WELFARE_COUNSEL]
			, st.[GEN_ZOOLOGISTS]
			, st.[GEN_OTH_WORK]
			, st.[SURV_ARCHITECTURAL]
			, st.[SURV_AUCTIONEERING]
			, st.[SURV_BLDG_SOC_AGENCY]
			, st.[SURV_BLDG_SURVEYING]
			, st.[SURV_DEV_CONSULT]
			, st.[SURV_EMPLOYERS_AGENT]
			, st.[SURV_ENVIRONMENTAL]
			, st.[SURV_ESTATE_AGENCY_COMM]
			, st.[SURV_ESTATE_AGENCY_RES]
			, st.[SURV_EXPERT_WITNESS]
			, st.[SURV_FACILITIES_MGMT]
			, st.[SURV_FINANCIAL_SVCS]
			, st.[SURV_GEN_INS_BUS]
			, st.[SURV_GEN_PRACTICES]
			, st.[SURV_INVESTMENT_AGENCY]
			, st.[SURV_LAND_MGMT]
			, st.[SURV_LAND_SETTING_OUT]
			, st.[SURV_MIN_HYDROGRAPH_SURVEYING]
			, st.[SURV_PLANNING_SUPERVISOR]
			, st.[SURV_PROJ_COORDINATION]
			, st.[SURV_PROJ_MGMT]
			, st.[SURV_PROP_MGMT_COMM]
			, st.[SURV_PROP_MGMT_RES]
			, st.[SURV_QUANTITY_SURVEYING]
			, st.[SURV_RENT_REVIEWS_LEASE_RENEW]
			, st.[SURV_SURVEYS_LENDING_COMM]
			, st.[SURV_SURVEYS_LENDING_RES]
			, st.[SURV_SURVEYS_OTH_COMM]
			, st.[SURV_SURVEYS_OTH_RES]
			, st.[SURV_TOWN_PLANNING]
			, st.[SURV_VALUATIONS_LENDING_COMM]
			, st.[SURV_VALUATIONS_LENDING_RES]
			, st.[SURV_VALUATIONS_OTH_COMM]
			, st.[SURV_VALUATIONS_OTH_RES]
			, st.[SURV_OTH_WORK]
			, st.[DC_CLAD_GLAZ_CW]
			, st.[DC_GEN_BUILD_CONTRACTOR]
			, st.[DC_MACHINERY_PRODUCT]
			, st.[DC_PROCESS_ENGINEERING]
			, st.[DC_PROPERTY_DEVELOPERS]
			, st.[DC_RAILWAYS]
			, st.[DC_SOLAR_PANNELS]
			, st.[SURV_LAND_SURVEYING]

 
		FROM	AW_SRC.darwin.DW_RATING_SME_PROFLIAB   as st
			  LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SMEPROFLIAB_SUBID
					AND att_plcy.END_DATE = '12/31/9999'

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

