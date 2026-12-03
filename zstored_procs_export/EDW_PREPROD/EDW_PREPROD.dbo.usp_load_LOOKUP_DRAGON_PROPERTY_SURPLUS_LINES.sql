-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES


CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES
AS

 /********************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------	---------------------------------------
	**		01/28/2015	Robert Mc Gonigle	Initial version.
	**										Separated each table load out of
	**										EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**										into individual stored procs in EDW_PREPROD.
	**										AccuRev 1210, INC0187529, CCB #4695.

	**		05/08/2015	Edwin Ignaci		Policy_Property Lookup tables - Insert  code Added
	**		04Ago2017	Carlos G			Added 4 new columns (FUS_CODE, GROSS_RATE_CODE, CRITICAL_FLOOD, CRITICAL_EQ) 
											in the table dbo.LOOKUP_DRAGON_POLICY_PROPERTY 
	**		
	**		02/25/2025	Seva Posviatenko	RPT-1 Property Data Fields Requested for EDW Downstreams 
	**										Added 52 new columns in the [dbo].[LOOKUP_DRAGON_POLICY_PROPERTY]
	*********************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

			-- Property surplus lines lookup from dragon
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES
                ( PLCY_NBR ,
                  SUBID ,
                  ASLOB_FIRE_PREMIUM ,
                  ASLOB_ALLIED_LINES_PREMIUM ,
                  ASLOB_EARTHQUAKE_PREMIUM ,
                  ASLOB_MACHINERY_BREAKDOWN_PREM ,
                  ASLOB_INLAND_MARINE_PREMIUM ,
                  ASLOB_AUTO_PHYSICAL_DAM_PREM ,
                  STATE_CODE ,
                  STATE_NAME ,
                  SURPLUS_LINES_ADDRESS_CITY ,
                  SURPLUS_LINES_ADDRESS_LINE1 ,
                  SURPLUS_LINES_ADDRESS_LINE2 ,
                  SURPLUS_LINES_ADDRESS_STATE ,
                  SURPLUS_LINES_ADDRESS_ZIP_CODE ,
                  SURPLUS_LINES_AGENCY_NAME ,
                  SURPLUS_LINES_BROKER_NAME ,
                  SURPLUS_LINES_LICENSE_NUMBER ,
                  SURPLUS_LINES_NH_EMP_ID_NUMBER ,
                  SURPLUS_LINES_NJ_TRANS_NUMBER ,
                  ACCOUNT_COORDINATOR ,
                  ISSUANCE_DATE ,
                  INCEPTION_DATE ,
                  ASSRD_NAME ,
                  PLCY_ADMITTED_FLAG ,
                  INSURER_NAME
                )
                SELECT  att_plcy.PLCY_NBR ,
                        sl.PROPERTY_SUBID ,
                        sl.ASLOB_FIRE_PREMIUM ,
                        sl.ASLOB_ALLIED_LINES_PREMIUM ,
                        sl.ASLOB_EARTHQUAKE_PREMIUM ,
                        sl.ASLOB_MACHINERY_BREAKDOWN_PREM ,
                        sl.ASLOB_INLAND_MARINE_PREMIUM ,
                        sl.ASLOB_AUTO_PHYSICAL_DAM_PREM ,
                        sl.STATE_CODE ,
                        sl.STATE_NAME ,
                        sl.SURPLUS_LINES_ADDRESS_CITY ,
                        sl.SURPLUS_LINES_ADDRESS_LINE1 ,
                        sl.SURPLUS_LINES_ADDRESS_LINE2 ,
                        sl.SURPLUS_LINES_ADDRESS_STATE ,
                        sl.SURPLUS_LINES_ADDRESS_ZIP_CODE ,
                        sl.SURPLUS_LINES_AGENCY_NAME ,
                        sl.SURPLUS_LINES_BROKER_NAME ,
                        sl.SURPLUS_LINES_LICENSE_NUMBER ,
                        sl.SURPLUS_LINES_NH_EMP_ID_NUMBER ,
                        sl.SURPLUS_LINES_NJ_TRANS_NUMBER ,
                        att_plcy.ACCOUNTCOORDINATOR ,
                        att_plcy.ISSUANCE_DATE ,
                        att_plcy.INCEPT__1 ,
                        pol.ASSRD_NAME ,
                        pol.PLCY_ADMITTED_FLAG ,
                        pol.insrd_name
                FROM    AW_SRC.darwin.DW_POLICY_PROPERTY_LAYER_PREM sl
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy ON att_plcy.DR_SUBMISSIONID = sl.PROPERTY_SUBID
                                                              AND att_plcy.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD
                WHERE   sl.transaction_id = ( SELECT    MAX(y.transaction_id)
                                              FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_LAYER_PREM y
                                              WHERE     sl.PROPERTY_SUBID = y.PROPERTY_SUBID
                                            )
                        AND att_plcy.PLCY_NBR IS NOT NULL

		-- POLICY_PROPERTY lookup from DRAGON

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY]

        INSERT  INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY]
           (
				[PLCY_NBR]
				,[SUBID]
				,[DRAGON_OBJECT_ID]
				,[TRANSACTION_ID]
				,[USER_SESSION_ID]
				,[TIMESTAMP]
				,[PROPERTY_DAMAGE]
				,[PROPERTY_CONTENTS]
				,[BUSINESS_INTERRUPTION]
				,[TOTAL_INSURABLE_VALUE]
				,[CA_EQ]
				,[FL_TX_WIND]
				,[PROPERTY_MODELING]
				,[PERIL_FLOOD]
				,[PERIL_QUAKE]
				,[PERIL_TERRORISM]
				,[PERIL_MB]
				,[PERIL_FLOOD_ZONES_AV]
				,[PERIL_FLOOD_SFHA]
				,[PERIL_FLOOD_100_YEAR]
				,[PERIL_FLOOD_NAMED_STORM]
				,[PERIL_FLOOD_ZONE_A]
				,[PERIL_FLOOD_ZONE_V]
				,[PERIL_QUAKE_ALASKA]
				,[PERIL_QUAKE_CALIFORNIA]
				,[PERIL_QUAKE_GREECE]
				,[PERIL_QUAKE_HAWAII]
				,[PERIL_QUAKE_ITALY]
				,[PERIL_QUAKE_JAPAN]
				,[PERIL_QUAKE_MEXICO]
				,[PERIL_QUAKE_NEW_MADRID]
				,[PERIL_QUAKE_OREGON]
				,[PERIL_QUAKE_PUERTO_RICO]
				,[PERIL_QUAKE_TURKEY]
				,[PERIL_QUAKE_TAIWAN]
				,[PERIL_QUAKE_NEW_ZEALAND]
				,[PERIL_QUAKE_WASHINGTON]
				,[PERIL_QUAKE_FREE_FORM_OPT]
				,[PERIL_TERROR_FREE_FORM_OPT]
				,[PERIL_MB_SPOILAGE]
				,[PERIL_MB_FREE_FORM_OPT]
				,[PROPERTY_BROKER_FORM_OPT]
				,[TOTAL_AW_PREMIUM]
				,[TOTAL_AW_GROSS_LIMIT_PREM]
				,[TOTAL_AW_TERROR_PREM]
				,[REINSURANCE_MACHINE_BOILER]
				,[TOTAL_ALLIED_LINES_PREMIUM]
				,[TOTAL_EARTHQUAKE_PREMIUM]
				,[TOTAL_MB_PREMIUM]
				,[TOTAL_FIRE_PREMIUM]
				,[TOTAL_INLAND_MARINE_PREM]
				,[TOTAL_AUTO_PHY_DAM_PREM]
				,[SUBLIMITS_OPTIONS]
				,[DEDUCTIBLES_OPTIONS]
				,[SUBLIMITS_ES_VA_INC_EXC]
				,[SUBLIMITS_FLOOD_INC_EXC]
				,[SUBLIMITS_FF_PERIL]
				,[TOTAL_COV_PREM_ALLOCATED]
				,[SUBLIMITS_FF_PERIL_INC_EXC]
				,[SUBLIMITS_ES_VA_LIMIT]
				,[SUBLIMITS_FLOOD_LIMIT]
				,[SUBLIMITS_FF_PERIL_LIMIT]
				,[SUBLIMITS_ES_VA_AGG_OCC]
				,[SUBLIMITS_FLOOD_AGG_OCC]
				,[SUBLIMITS_FF_PERIL_AGG_OCC]
				,[EXCLUSIONS_TO_POLICY]
				,[PRIMARY_OTHER_PERILS_DED]
				,[NO_INC_PREM_ALLOCAT_STATES]
				,[NO_INC_LAYERS_LIMIT]
				,[ANY_OTHER_PERIL_EXCLUSIONS]
				,[PERIL_FREE_FORM_OPTION]
				,[REPLACE_TIV_VALUE]
				,[ALLOCATIONS_PERFORMED]
				,[PUC_CODE]
				,[PUC_DESC]
				,[FUS_CODE]
				,[GROSS_RATE_CODE]
				,[CRITICAL_FLOOD]
				,[CRITICAL_EQ]
				,[PC_REAL_PERSONAL_PROP]
				,[PC_EXTRA_EXPENSE]
				,[PC_RENTAL_VALUES]
				,[PC_CONTINGENT_BI]
				,[PC_OTHER]
				,[SUB_LIMITS_OPTION]
				,[SUB_LIMIT_OCC_BI]
				,[SUBLIMIT_OCC_CONTING_BI]
				,[SUB_LIMIT_AGG_EM_EQ]
				,[SUB_LIMIT_AGG_FLOOD]
				,[PAYMENT_DUE_DATE]
				,[DED_OPTIONS]
				,[EQ_ALL_STATE_EXCPT_BELOW]
				,[DED_EQ_CA]
				,[DED_EQ_AK]
				,[DED_EQ_HI]
				,[DED_EQ_PR]
				,[DED_EQ_PNW]
				,[DED_EQ_NEW_MADRID]
				,[DED_SFHA]
				,[DED_NAMED_STORM_FL]
				,[DED_NAMED_STORM_ALL_OTH]
				,[DED_FLOOD]
				,[DED_WINDSTORM_HAIL_TIER_1]
				,[DED_WAITING_PERIOD]
				,[SUB_LIMIT_RENTAL_VALUE_CAN]
				,[DED_EM_EXCPT_BC_QC]
				,[DED_EM_PRO_BC]
				,[DED_EM_PRO_QC]
				,[DED_WINDSTOM_HAIL]
				,[DED_ALL_OTHER_PERILS]
				,[DED_EQ_ALL_STATES_EXCEPT_MIN]
				,[DED_EQ_CA_MIN]
				,[DED_EQ_AK_MIN]
				,[DED_EQ_HI_MIN]
				,[DED_EQ_PR_MIN]
				,[DED_EQ_PNW_MIN]
				,[DED_EQ_NEW_MADRID_MIN]
				,[DED_SFHA_MIN]
				,[DED_NAMED_STORM_FL_MIN]
				,[DED_NAMED_STORM_OTH_MIN]
				,[DED_FLOOD_ALL_MIN]
				,[DED_WINDSTORM_HAIL_TIER_1_MIN]
				,[DED_WINDSTORM_HAIL_OTH_MIN]
				,[DED_EM_BC_QC_MIN]
				,[DED_EM_PRO_BC_MIN]
				,[DED_EM_PRO_QC_MIN]
				,[DED_SEWER_BACKUP]
				,[DED_WINDSTOM_HAIL_MIN]
				,[DED_WATER_DAMAGE]
				,[PROP_CVG_BI]
				,[DED_WINDSTORM_TIER_ALL_OTH]
              )
              SELECT 			
				att_plcy.PLCY_NBR as PLCY_NBR
				, st.[PROPERTY_SUBID] as SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[TRANSACTION_ID]
				, st.[USER_SESSION_ID]
				, st.[TIMESTAMP]
				, st.[PROPERTY_DAMAGE]
				, st.[PROPERTY_CONTENTS]
				, st.[BUSINESS_INTERRUPTION]
				, st.[TOTAL_INSURABLE_VALUE]
				, st.[CA_EQ]
				, st.[FL_TX_WIND]
				, st.[PROPERTY_MODELING]
				, st.[PERIL_FLOOD]
				, st.[PERIL_QUAKE]
				, st.[PERIL_TERRORISM]
				, st.[PERIL_MB]
				, st.[PERIL_FLOOD_ZONES_AV]
				, st.[PERIL_FLOOD_SFHA]
				, st.[PERIL_FLOOD_100_YEAR]
				, st.[PERIL_FLOOD_NAMED_STORM]
				, st.[PERIL_FLOOD_ZONE_A]
				, st.[PERIL_FLOOD_ZONE_V]
				, st.[PERIL_QUAKE_ALASKA]
				, st.[PERIL_QUAKE_CALIFORNIA]
				, st.[PERIL_QUAKE_GREECE]
				, st.[PERIL_QUAKE_HAWAII]
				, st.[PERIL_QUAKE_ITALY]
				, st.[PERIL_QUAKE_JAPAN]
				, st.[PERIL_QUAKE_MEXICO]
				, st.[PERIL_QUAKE_NEW_MADRID]
				, st.[PERIL_QUAKE_OREGON]
				, st.[PERIL_QUAKE_PUERTO_RICO]
				, st.[PERIL_QUAKE_TURKEY]
				, st.[PERIL_QUAKE_TAIWAN]
				, st.[PERIL_QUAKE_NEW_ZEALAND]
				, st.[PERIL_QUAKE_WASHINGTON]
				, st.[PERIL_QUAKE_FREE_FORM_OPT]
				, st.[PERIL_TERROR_FREE_FORM_OPT]
				, st.[PERIL_MB_SPOILAGE]
				, st.[PERIL_MB_FREE_FORM_OPT]
				, st.[PROPERTY_BROKER_FORM_OPT]
				, st.[TOTAL_AW_PREMIUM]
				, st.[TOTAL_AW_GROSS_LIMIT_PREM]
				, st.[TOTAL_AW_TERROR_PREM]
				, st.[REINSURANCE_MACHINE_BOILER]
				, st.[TOTAL_ALLIED_LINES_PREMIUM]
				, st.[TOTAL_EARTHQUAKE_PREMIUM]
				, st.[TOTAL_MB_PREMIUM]
				, st.[TOTAL_FIRE_PREMIUM]
				, st.[TOTAL_INLAND_MARINE_PREM]
				, st.[TOTAL_AUTO_PHY_DAM_PREM]
				, st.[SUBLIMITS_OPTIONS]
				, st.[DEDUCTIBLES_OPTIONS]
				, st.[SUBLIMITS_ES_VA_INC_EXC]
				, st.[SUBLIMITS_FLOOD_INC_EXC]
				, st.[SUBLIMITS_FF_PERIL]
				, st.[TOTAL_COV_PREM_ALLOCATED]
				, st.[SUBLIMITS_FF_PERIL_INC_EXC]
				, st.[SUBLIMITS_ES_VA_LIMIT]
				, st.[SUBLIMITS_FLOOD_LIMIT]
				, st.[SUBLIMITS_FF_PERIL_LIMIT]
				, st.[SUBLIMITS_ES_VA_AGG_OCC]
				, st.[SUBLIMITS_FLOOD_AGG_OCC]
				, st.[SUBLIMITS_FF_PERIL_AGG_OCC]
				, st.[EXCLUSIONS_TO_POLICY]
				, st.[PRIMARY_OTHER_PERILS_DED]
				, st.[NO_INC_PREM_ALLOCAT_STATES]
				, st.[NO_INC_LAYERS_LIMIT]
				, st.[ANY_OTHER_PERIL_EXCLUSIONS]
				, st.[PERIL_FREE_FORM_OPTION]
				, st.[REPLACE_TIV_VALUE]
				, st.[ALLOCATIONS_PERFORMED]
				, st.[PUC_CODE]
				, st.[PUC_DESC]
				, st.[FUS_CODE]
				, st.[GROSS_RATE_CODE]
				, st.[CRITICAL_FLOOD]
				, st.[CRITICAL_EQ]
				, st.[PC_REAL_PERSONAL_PROP]
				, st.[PC_EXTRA_EXPENSE]
				, st.[PC_RENTAL_VALUES]
				, st.[PC_CONTINGENT_BI]
				, st.[PC_OTHER]
				, st.[SUB_LIMITS_OPTION]
				, st.[SUB_LIMIT_OCC_BI]
				, st.[SUBLIMIT_OCC_CONTING_BI]
				, st.[SUB_LIMIT_AGG_EM_EQ]
				, st.[SUB_LIMIT_AGG_FLOOD]
				, st.[PAYMENT_DUE_DATE]
				, st.[DED_OPTIONS]
				, st.[EQ_ALL_STATE_EXCPT_BELOW]
				, st.[DED_EQ_CA]
				, st.[DED_EQ_AK]
				, st.[DED_EQ_HI]
				, st.[DED_EQ_PR]
				, st.[DED_EQ_PNW]
				, st.[DED_EQ_NEW_MADRID]
				, st.[DED_SFHA]
				, st.[DED_NAMED_STORM_FL]
				, st.[DED_NAMED_STORM_ALL_OTH]
				, st.[DED_FLOOD]
				, st.[DED_WINDSTORM_HAIL_TIER_1]
				, st.[DED_WAITING_PERIOD]
				, st.[SUB_LIMIT_RENTAL_VALUE_CAN]
				, st.[DED_EM_EXCPT_BC_QC]
				, st.[DED_EM_PRO_BC]
				, st.[DED_EM_PRO_QC]
				, st.[DED_WINDSTOM_HAIL]
				, st.[DED_ALL_OTHER_PERILS]
				, st.[DED_EQ_ALL_STATES_EXCEPT_MIN]
				, st.[DED_EQ_CA_MIN]
				, st.[DED_EQ_AK_MIN]
				, st.[DED_EQ_HI_MIN]
				, st.[DED_EQ_PR_MIN]
				, st.[DED_EQ_PNW_MIN]
				, st.[DED_EQ_NEW_MADRID_MIN]
				, st.[DED_SFHA_MIN]
				, st.[DED_NAMED_STORM_FL_MIN]
				, st.[DED_NAMED_STORM_OTH_MIN]
				, st.[DED_FLOOD_ALL_MIN]
				, st.[DED_WINDSTORM_HAIL_TIER_1_MIN]
				, st.[DED_WINDSTORM_HAIL_OTH_MIN]
				, st.[DED_EM_BC_QC_MIN]
				, st.[DED_EM_PRO_BC_MIN]
				, st.[DED_EM_PRO_QC_MIN]
				, st.[DED_SEWER_BACKUP]
				, st.[DED_WINDSTOM_HAIL_MIN]
				, st.[DED_WATER_DAMAGE]
				, st.[PROP_CVG_BI]
				, st.[DED_WINDSTORM_TIER_ALL_OTH] 		
		FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY] as st
              LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
                AND att_plcy.END_DATE = '12/31/9999'

       WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
                                              FROM      AW_SRC.darwin.DW_POLICY_PROPERTY y
                                              WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
                                            )
                        AND att_plcy.PLCY_NBR IS NOT NULL

-- POLICY_PROPERTY_AWDEDS lookup from DRAGON

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_AWDEDS]

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_AWDEDS]
				(
				[PLCY_NBR]
				,[SUBID]
				,[DRAGON_OBJECT_ID]
				,[TRANSACTION_ID]
				,[USER_SESSION_ID]
				,[TIMESTAMP]
				,[DEDUCTIBLES]
				,[LIMITS]
				,[DEDUCTIBLE_PERCENTAGES]
				,[NUMBERS]
				)
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR
				, st.[PROPERTY_SUBID] as SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[TRANSACTION_ID]
				, st.[USER_SESSION_ID]
				, st.[TIMESTAMP]
				, st.[DEDUCTIBLES]
				, st.[LIMITS]
				, st.[DEDUCTIBLE_PERCENTAGES]
				, st.[NUMBERS]
      
			FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY_AWDEDS] st
						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
						AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
								FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_AWDEDS y
								WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
							)
							AND att_plcy.PLCY_NBR IS NOT NULL
                        

-- POLICY_PROPERTY_AWSUBLIMITS lookup from DRAGON

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_AWSUBLIMITS]

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_AWSUBLIMITS]
				   (
					[PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[TRANSACTION_ID]
				   ,[USER_SESSION_ID]
				   ,[TIMESTAMP]
				   ,[SUBLIMITS]
				   ,[SUBLIMITS_FREE_FORM]
				   ,[INCLUDE_EXCLUDE]
				   ,[LIMIT]
				   ,[NUMBER_OF_DAYS]
				   ,[AGGREGATE_OCCURRENCE]
				   ,[RECOMMENDED_ENDORSEMENT]
				   ,[RECOMMENDED_ENDORSEMENT2]
				   )
				   SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
					  , st.[PROPERTY_SUBID] as SUBID
					  , st.[DRAGON_OBJECT_ID]
					  , st.[TRANSACTION_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TIMESTAMP]
					  , st.[SUBLIMITS]
					  , st.[SUBLIMITS_FREE_FORM]
					  , st.[INCLUDE_EXCLUDE]
					  , st.[LIMIT]
					  , st.[NUMBER_OF_DAYS]
					  , st.[AGGREGATE_OCCURRENCE]
					  , st.[RECOMMENDED_ENDORSEMENT]
					  , st.[RECOMMENDED_ENDORSEMENT2]
	        
			FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY_AWSUBLIMITS] st
					 LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
						AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
								FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_AWSUBLIMITS y
								WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
							)
							AND att_plcy.PLCY_NBR IS NOT NULL
                        
-- POLICY_PROPERTY_EXCLUSIONS lookup from DRAGON


			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_EXCLUSIONS]

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_EXCLUSIONS]
					 (
					   [PLCY_NBR]
					   ,[SUBID]
					   ,[DRAGON_OBJECT_ID]
					   ,[TRANSACTION_ID]
					   ,[USER_SESSION_ID]
					   ,[TIMESTAMP]
					   ,[EXCLUSIONS]
					   ,[EXCLUSIONS_FREE_FORM]
					   )
					   SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[PROPERTY_SUBID] as SUBID
						, st.[DRAGON_OBJECT_ID]
						, st.[TRANSACTION_ID]
						, st.[USER_SESSION_ID]
						, st.[TIMESTAMP]
						, st.[EXCLUSIONS]
						, st.[EXCLUSIONS_FREE_FORM]

			FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY_EXCLUSIONS] st
						 LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
							AND att_plcy.END_DATE = '12/31/9999'

						WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
										FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_EXCLUSIONS y
										WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
									)
									AND att_plcy.PLCY_NBR IS NOT NULL
                        
-- POLICY_PROPERTY_LAYER lookup from DRAGON  

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_LAYER]

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_LAYER]
					(
					[PLCY_NBR]
					,[SUBID]
					,[DRAGON_OBJECT_ID]
					,[TRANSACTION_ID]
					,[USER_SESSION_ID]
					,[TIMESTAMP]
					,[FREE_FORM_LAYER_LIMIT_100]
					,[LAYER_LIMIT_100]
					,[LAYER_LIMIT_CALCULATED_100]
					,[LAYER_LIMIT_PREMIUM_100]
					,[PREMIUM_100]
					,[TERRORISM_PREMIUM_100]
					,[ALL_OTHER_PERILS_DEDUCTIBLES]
					,[ATTACHMENT]
					,[AW_PERCENT_OF_LAYER]
					,[AW_FREE_FORM_GROSS_LIMIT]
					,[AW_GROSS_LIMIT]
					,[AW_GROSS_LIMIT_CALCULATED]
					,[AW_GROSS_LIMIT_PREMIUM]
					,[AW_PREMIUM]
					,[AW_TERRORISM_PREMIUM]
					,[LAYER_TYPE]
					,[TOTAL_ALLIED_LINES_PREM_LAYER]
					,[TOTAL_AUTO_PHY_DAM_PREM_LAYER]
					,[TOTAL_EARTHQUAKE_PREMIUM_LAYER]
					,[TOTAL_FIRE_PREMIUM_LAYER]
					,[TOTAL_INLAND_MARINE_PREM_LAYER]
					,[TOTAL_MB_PREMIUM_LAYER]
					)
				SELECT 
					att_plcy.PLCY_NBR as PLCY_NBR
					, st.[PROPERTY_SUBID] as SUBID
					, st.[DRAGON_OBJECT_ID]
					, st.[TRANSACTION_ID]
					, st.[USER_SESSION_ID]
					, st.[TIMESTAMP]
					, st.[FREE_FORM_LAYER_LIMIT_100]
					, st.[LAYER_LIMIT_100]
					, st.[LAYER_LIMIT_CALCULATED_100]
					, st.[LAYER_LIMIT_PREMIUM_100]
					, st.[PREMIUM_100]
					, st.[TERRORISM_PREMIUM_100]
					, st.[ALL_OTHER_PERILS_DEDUCTIBLES]
					, st.[ATTACHMENT]
					, st.[AW_PERCENT_OF_LAYER]
					, st.[AW_FREE_FORM_GROSS_LIMIT]
					, st.[AW_GROSS_LIMIT]
					, st.[AW_GROSS_LIMIT_CALCULATED]
					, st.[AW_GROSS_LIMIT_PREMIUM]
					, st.[AW_PREMIUM]
					, st.[AW_TERRORISM_PREMIUM]
					, st.[LAYER_TYPE]
					, st.[TOTAL_ALLIED_LINES_PREM_LAYER]
					, st.[TOTAL_AUTO_PHY_DAM_PREM_LAYER]
					, st.[TOTAL_EARTHQUAKE_PREMIUM_LAYER]
					, st.[TOTAL_FIRE_PREMIUM_LAYER]
					, st.[TOTAL_INLAND_MARINE_PREM_LAYER]
					, st.[TOTAL_MB_PREMIUM_LAYER]

			FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY_LAYER] st
							LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
							AND att_plcy.END_DATE = '12/31/9999'

						WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
										FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_LAYER y
										WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
									)
									AND att_plcy.PLCY_NBR IS NOT NULL
                        
-- POLICY_PROPERTY_SUBLIMITS lookup from DRAGON  

		    TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_SUBLIMITS]

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PROPERTY_SUBLIMITS]
					   (
						   [PLCY_NBR]
						   ,[SUBID]
						   ,[DRAGON_OBJECT_ID]
						   ,[TRANSACTION_ID]
						   ,[USER_SESSION_ID]
						   ,[TIMESTAMP]
						   ,[NUMBER_DAYS]
						   ,[NUMBER_HOURS]
						   ,[PERCENT_DED]
						   ,[APPLICATION]
						   ,[BI]
						   ,[DEDUCTIBLE]
						   ,[FREE_FROM_ZONE]
						   ,[MAX_DED]
						   ,[MIN_DED]
						   ,[NFIP]
						   ,[PD]
						   ,[PERILS]
						   ,[SUB_LIMIT_AGGREGATE]
						   ,[SUB_LIMIT_PER_OCCURRENCE]
						   ,[ZONES]
					   )
				SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[PROPERTY_SUBID] as SUBID
						, st.[DRAGON_OBJECT_ID]
						, st.[TRANSACTION_ID]
						, st.[USER_SESSION_ID]
						, st.[TIMESTAMP]
						, st.[NUMBER_DAYS]
						, st.[NUMBER_HOURS]
						, st.[PERCENT_DED]
						, st.[APPLICATION]
						, st.[BI]
						, st.[DEDUCTIBLE]
						, st.[FREE_FROM_ZONE]
						, st.[MAX_DED]
						, st.[MIN_DED]
						, st.[NFIP]
						, st.[PD]
						, st.[PERILS]
						, st.[SUB_LIMIT_AGGREGATE]
						, st.[SUB_LIMIT_PER_OCCURRENCE]
						, st.[ZONES]

			FROM [AW_SRC].[darwin].[DW_POLICY_PROPERTY_SUBLIMITS] st
						 LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[PROPERTY_SUBID]
							AND att_plcy.END_DATE = '12/31/9999'

						WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
										FROM      AW_SRC.darwin.DW_POLICY_PROPERTY_SUBLIMITS y
										WHERE     st.PROPERTY_SUBID = y.PROPERTY_SUBID
									)
									AND att_plcy.PLCY_NBR IS NOT NULL
 

-- END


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


