-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMBR


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMBR
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMBR
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMBR.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		09/22/2015	Edwin I.	 TOTAL_LAYER_LMT column added to table: AW_SRC.darwin.DW_POLICY_IMBR & [dbo].[LOOKUP_DRAGON_POLICY_IMBR]
	**		05/27/2016	Edwin I.	New columns added
 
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


-- LOOKUP_DRAGON_POLICY_IMBR

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMBR];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMBR]
           (
			[PLCY_NBR]
           ,[SUBID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TRANSACTION_ID]
           ,[TIMESTAMP]
           ,[CAT_LIMIT]
           ,[THIRTYDAY_LIMIT]
           ,[ADDL_CONST_EXP_LIMIT]
           ,[ADDL_DEBRIS_LIMIT]
           ,[BUILDING_MATERIALS_LIMIT]
           ,[DIC_ADDL_CONST_EXP_LIMIT]
           ,[DIC_ADDL_SOFT_COST_30DAY_LIMIT]
           ,[DIC_ADDL_SOFT_COST_OCC_LIMIT]
           ,[DIC_EARTH_ADDL_CONST_EXP_LIMIT]
           ,[DIC_EARTH_ADDL_SOFT_COST_LIMIT]
           ,[DIC_EARTH_INCOME_COV_LIMIT]
           ,[DIC_EARTH_RENTAL_INCOME_LIMIT]
           ,[DIC_FLOOD_ADDL_CONST_EXP_LIMIT]
           ,[DIC_FLOOD_ADDL_SOFT_COST_LIMIT]
           ,[DIC_FLOOD_INCOME_COV_LIMIT]
           ,[DIC_FLOOD_RENTAL_INCOME_LIMIT]
           ,[DIC_INCOME_COVERAGE_LIMIT]
           ,[DIC_RENTAL_INCOME_LIMIT]
           ,[EARTHQUAKE_BUILDING_LIMIT]
           ,[EARTHQUAKE_CAT_LIMIT]
           ,[EARTHQUAKE_OCC_LIMIT]
           ,[EMERGENCY_REMOVAL_EXP_LIMIT]
           ,[EXISTING_BUILDING_LIMIT]
           ,[EXPEDITING_EXPENSES_LIMIT]
           ,[EXPENSES_REERECT_SCAF_LIMIT]
           ,[FLOOD_BUILDING_LIMIT]
           ,[FLOOD_CAT_LIMIT]
           ,[FLOOD_OCC_LIMIT]
           ,[FIRE_DEP_SERVICE_CHARGES_LIMIT]
           ,[FRAUD_DECEIT_LIMIT]
           ,[GENERAL_ADMIN_EXPENSES_LIMIT]
           ,[INCOME_COV_30DAY_LIMIT]
           ,[INCOME_COV_OCC_LIMIT]
           ,[OCC_LIMIT]
           ,[ORDINANCE_LAW_REPAIR_LIMIT]
           ,[PERSONAL_PROPERTY_LIMIT]
           ,[RENTAL_INCOME_30DAY_LIMIT]
           ,[RENTAL_INCOME_OCC_LIMIT]
           ,[REWARDS_LIMIT]
           ,[SEWER_BACKUP_LIMIT]
           ,[SEWER_BACKUP_COV_LIMIT]
           ,[TEMP_STORAGE_LOC_LIMIT]
           ,[TRANSIT_LIMIT]
           ,[TREES_SHRUBS_PLANTS_LIMIT]
           ,[WATERBORNE_PROPERTY_LIMIT]
           ,[PHYSICAL_DAMAGE_LIMIT]
           ,[JOBSITE_LIMIT]
           ,[AOP_DED_PCT]
           ,[EARTH_A_DED_PCT]
           ,[EARTH_B_DED_PCT]
           ,[FLOOD_A_DED_PCT]
           ,[FLOOD_B_DED_PCT]
           ,[FLOOD_C_DED_PCT]
           ,[WIND_A_DED_PCT]
           ,[WIND_B_DED_PCT]
           ,[AOP_DED]
           ,[WIND_DED]
           ,[EARTH_A_DED]
           ,[EARTH_B_DED]
           ,[FLOOD_A_DED]
           ,[FLOOD_B_DED]
           ,[FLOOD_C_DED]
           ,[WIND_A_DED]
           ,[WIND_B_DED]
           ,[EQUIP_BREAK_TESTING_DED]
           ,[QUOTA_SHARE_LIMIT]
           ,[IM7055]
           ,[IM7059]
           ,[IM7062]
           ,[IM7080]
           ,[IM7086]
           ,[IM7095]
           ,[AOP_PREMIUM]
           ,[GREEN_BUILDING_PREMIUM]
           ,[FLOOD_PREMIUM]
           ,[EARTHQUAKE_PREMIUM]
           ,[WIND_PREMIUM]
           ,[DIC_PREMIUM]
           ,[TERRORISM_PREMIUM]
           ,[POLLUTANT_CLEANUP_LIMIT]
           ,[POLLUTANTS_LIMIT]
           ,[PROPERTY_DAMAGE_LIMIT]
           ,[DIC_WAITING_PERIOD_DAYS]
           ,[EMERGENCY_REMOVAL_DAYS]
           ,[INTER_CIVIL_AUTH_WEEKS]
           ,[LIMITED_FUNGS_COV_DAYS]
           ,[WAITING_PERIOD_DAYS]
           ,[RATE_FACTOR_BASIC_LOAD]
           ,[RATE_FACTOR_DIC]
           ,[RATE_FACTOR_EARTH_LOAD]
           ,[RATE_FACTOR_FLOOD_LOAD]
           ,[RATE_FACTOR_GREEN_BUILD]
           ,[RATE_FACTOR_HIST_PRES]
           ,[LIMIT_OF_INSURANCE]
           ,[DIC_DED_DAYS]
           ,[RATE_FACTOR_CRANE]
           ,[RATE_FACTOR_ASPHALT]
           ,[RATE_FACTOR_TOOLS]
           ,[RATE_FACTOR_WATERBORNE]
           ,[RATE_FACTOR_TRAILER]
           ,[RATE_FACTOR_EQUIPMENT]
           ,[RATE_FACTOR_RENTAL]
           ,[RATE_FACTOR_COMPOSITE]
           ,[RATE_FACTOR_LEASED]
           ,[RATE_FACTOR_INCOME]
           ,[RATE_FACTOR_LOSS_COST]
           ,[RATE_FACTOR_IRPM]
           ,[EQUIP_LIMIT]
           ,[EQUIP_LEASED_OTHERS_LIMIT]
           ,[EQUIP_LOANED_OTHERS_LIMIT]
           ,[TRAILER_ONE_TRAILER_LIMIT]
           ,[TRAILER_ONE_LOSS_LIMIT]
           ,[EMPLOYEE_TOOLS_LIMIT]
           ,[FIRE_EXTINGUISHER_LIMIT]
           ,[RENTAL_REIMBURSE_LIMIT]
           ,[SPARE_PARTS_LIMIT]
           ,[CE_REP_RATE_LIMIT]
           ,[CE_DEP_PREM_LIMIT]
           ,[CE_MIN_PREM_LIMIT]
           ,[LEASED_FROM_REP_RATE_LIMIT]
           ,[LEASED_FROM_DEP_PREM_LIMIT]
           ,[LEASED_FROM_MIN_PREM_LIMIT]
           ,[LEASED_TO_REP_RATE_LIMIT]
           ,[LEASED_TO_DEP_PREM_LIMIT]
           ,[LEASED_TO_MIN_PREM_LIMIT]
           ,[FLAT_DED]
           ,[DED_PCT]
           ,[MAX_DED]
           ,[MIN_DED]
           ,[IM7007]
           ,[IM7032]
           ,[IM7033]
           ,[CO1072]
           ,[IM7032_INCOME_COV_LIMIT]
           ,[CLASSIFICATION]
           ,[AAIS_FREEFORM]
           ,[FF_PARTICIPATION_LIMIT]
           ,[FF_LIMITS_OF_INSURANCE]
           ,[FF_EQ_PARTICIPATION_LIMIT]
           ,[FF_EQ_LIMITS_OF_INSURANCE]
           ,[FF_EQ_EXCESS_OF_LIMIT]
           ,[FF_FLOOD_PARTICIPATION_LIMIT]
           ,[FF_FLOOD_LIMITS_OF_INSURANCE]
           ,[FF_FLOOD_EXCESS_OF_LIMIT]
           ,[FF_WIND_PARTICIPATION_LIMIT]
           ,[FF_WIND_LIMITS_OF_INSURANCE]
           ,[FF_WIND_EXCESS_OF_LIMIT]
           ,[FF_OTHER_PARTICIPATION_LIMIT]
           ,[FF_OTHER_LIMITS_OF_INSURANCE]
           ,[FF_OTHER_EXCESS_OF_LIMIT]
	   ,TOTAL_LAYER_LMT 
	   , CONSTRUCTION_TYPE
	   , PROTECTION_CLASS
	  )
	SELECT 	   att_plcy.PLCY_NBR as PLCY_NBR
				  , st.[SUBID]
				  , st.[DRAGON_OBJECT_ID]
				  , st.[USER_SESSION_ID]
				  , st.[TRANSACTION_ID]
				  , st.[TIMESTAMP]
				  , st.[CAT_LIMIT]
				  , st.[THIRTYDAY_LIMIT]
				  , st.[ADDL_CONST_EXP_LIMIT]
				  , st.[ADDL_DEBRIS_LIMIT]
				  , st.[BUILDING_MATERIALS_LIMIT]
				  , st.[DIC_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_ADDL_SOFT_COST_30DAY_LIMIT]
				  , st.[DIC_ADDL_SOFT_COST_OCC_LIMIT]
				  , st.[DIC_EARTH_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_EARTH_ADDL_SOFT_COST_LIMIT]
				  , st.[DIC_EARTH_INCOME_COV_LIMIT]
				  , st.[DIC_EARTH_RENTAL_INCOME_LIMIT]
				  , st.[DIC_FLOOD_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_FLOOD_ADDL_SOFT_COST_LIMIT]
				  , st.[DIC_FLOOD_INCOME_COV_LIMIT]
				  , st.[DIC_FLOOD_RENTAL_INCOME_LIMIT]
				  , st.[DIC_INCOME_COVERAGE_LIMIT]
				  , st.[DIC_RENTAL_INCOME_LIMIT]
				  , st.[EARTHQUAKE_BUILDING_LIMIT]
				  , st.[EARTHQUAKE_CAT_LIMIT]
				  , st.[EARTHQUAKE_OCC_LIMIT]
				  , st.[EMERGENCY_REMOVAL_EXP_LIMIT]
				  , st.[EXISTING_BUILDING_LIMIT]
				  , st.[EXPEDITING_EXPENSES_LIMIT]
				  , st.[EXPENSES_REERECT_SCAF_LIMIT]
				  , st.[FLOOD_BUILDING_LIMIT]
				  , st.[FLOOD_CAT_LIMIT]
				  , st.[FLOOD_OCC_LIMIT]
				  , st.[FIRE_DEP_SERVICE_CHARGES_LIMIT]
				  , st.[FRAUD_DECEIT_LIMIT]
				  , st.[GENERAL_ADMIN_EXPENSES_LIMIT]
				  , st.[INCOME_COV_30DAY_LIMIT]
				  , st.[INCOME_COV_OCC_LIMIT]
				  , st.[OCC_LIMIT]
				  , st.[ORDINANCE_LAW_REPAIR_LIMIT]
				  , st.[PERSONAL_PROPERTY_LIMIT]
				  , st.[RENTAL_INCOME_30DAY_LIMIT]
				  , st.[RENTAL_INCOME_OCC_LIMIT]
				  , st.[REWARDS_LIMIT]
				  , st.[SEWER_BACKUP_LIMIT]
				  , st.[SEWER_BACKUP_COV_LIMIT]
				  , st.[TEMP_STORAGE_LOC_LIMIT]
				  , st.[TRANSIT_LIMIT]
				  , st.[TREES_SHRUBS_PLANTS_LIMIT]
				  , st.[WATERBORNE_PROPERTY_LIMIT]
				  , st.[PHYSICAL_DAMAGE_LIMIT]
				  , st.[JOBSITE_LIMIT]
				  , st.[AOP_DED_PCT]
				  , st.[EARTH_A_DED_PCT]
				  , st.[EARTH_B_DED_PCT]
				  , st.[FLOOD_A_DED_PCT]
				  , st.[FLOOD_B_DED_PCT]
				  , st.[FLOOD_C_DED_PCT]
				  , st.[WIND_A_DED_PCT]
				  , st.[WIND_B_DED_PCT]
				  , st.[AOP_DED]
				  , st.[WIND_DED]
				  , st.[EARTH_A_DED]
				  , st.[EARTH_B_DED]
				  , st.[FLOOD_A_DED]
				  , st.[FLOOD_B_DED]
				  , st.[FLOOD_C_DED]
				  , st.[WIND_A_DED]
				  , st.[WIND_B_DED]
				  , st.[EQUIP_BREAK_TESTING_DED]
				  , st.[QUOTA_SHARE_LIMIT]
				  , st.[IM7055]
				  , st.[IM7059]
				  , st.[IM7062]
				  , st.[IM7080]
				  , st.[IM7086]
				  , st.[IM7095]
				  , st.[AOP_PREMIUM]
				  , st.[GREEN_BUILDING_PREMIUM]
				  , st.[FLOOD_PREMIUM]
				  , st.[EARTHQUAKE_PREMIUM]
				  , st.[WIND_PREMIUM]
				  , st.[DIC_PREMIUM]
				  , st.[TERRORISM_PREMIUM]
				  , st.[POLLUTANT_CLEANUP_LIMIT]
				  , st.[POLLUTANTS_LIMIT]
				  , st.[PROPERTY_DAMAGE_LIMIT]
				  , st.[DIC_WAITING_PERIOD_DAYS]
				  , st.[EMERGENCY_REMOVAL_DAYS]
				  , st.[INTER_CIVIL_AUTH_WEEKS]
				  , st.[LIMITED_FUNGS_COV_DAYS]
				  , st.[WAITING_PERIOD_DAYS]
				  , st.[RATE_FACTOR_BASIC_LOAD]
				  , st.[RATE_FACTOR_DIC]
				  , st.[RATE_FACTOR_EARTH_LOAD]
				  , st.[RATE_FACTOR_FLOOD_LOAD]
				  , st.[RATE_FACTOR_GREEN_BUILD]
				  , st.[RATE_FACTOR_HIST_PRES]
				  , st.[LIMIT_OF_INSURANCE]
				  , st.[DIC_DED_DAYS]
				  , st.[RATE_FACTOR_CRANE]
				  , st.[RATE_FACTOR_ASPHALT]
				  , st.[RATE_FACTOR_TOOLS]
				  , st.[RATE_FACTOR_WATERBORNE]
				  , st.[RATE_FACTOR_TRAILER]
				  , st.[RATE_FACTOR_EQUIPMENT]
				  , st.[RATE_FACTOR_RENTAL]
				  , st.[RATE_FACTOR_COMPOSITE]
				  , st.[RATE_FACTOR_LEASED]
				  , st.[RATE_FACTOR_INCOME]
				  , st.[RATE_FACTOR_LOSS_COST]
				  , st.[RATE_FACTOR_IRPM]
				  , st.[EQUIP_LIMIT]
				  , st.[EQUIP_LEASED_OTHERS_LIMIT]
				  , st.[EQUIP_LOANED_OTHERS_LIMIT]
				  , st.[TRAILER_ONE_TRAILER_LIMIT]
				  , st.[TRAILER_ONE_LOSS_LIMIT]
				  , st.[EMPLOYEE_TOOLS_LIMIT]
				  , st.[FIRE_EXTINGUISHER_LIMIT]
				  , st.[RENTAL_REIMBURSE_LIMIT]
				  , st.[SPARE_PARTS_LIMIT]
				  , st.[CE_REP_RATE_LIMIT]
				  , st.[CE_DEP_PREM_LIMIT]
				  , st.[CE_MIN_PREM_LIMIT]
				  , st.[LEASED_FROM_REP_RATE_LIMIT]
				  , st.[LEASED_FROM_DEP_PREM_LIMIT]
				  , st.[LEASED_FROM_MIN_PREM_LIMIT]
				  , st.[LEASED_TO_REP_RATE_LIMIT]
				  , st.[LEASED_TO_DEP_PREM_LIMIT]
				  , st.[LEASED_TO_MIN_PREM_LIMIT]
				  , st.[FLAT_DED]
				  , st.[DED_PCT]
				  , st.[MAX_DED]
				  , st.[MIN_DED]
				  , st.[IM7007]
				  , st.[IM7032]
				  , st.[IM7033]
				  , st.[CO1072]
				  , st.[IM7032_INCOME_COV_LIMIT]
				  , st.[CLASSIFICATION]
				  , st.[AAIS_FREEFORM]
				  , st.[FF_PARTICIPATION_LIMIT]
				  , st.[FF_LIMITS_OF_INSURANCE]
				  , st.[FF_EQ_PARTICIPATION_LIMIT]
				  , st.[FF_EQ_LIMITS_OF_INSURANCE]
				  , st.[FF_EQ_EXCESS_OF_LIMIT]
				  , st.[FF_FLOOD_PARTICIPATION_LIMIT]
				  , st.[FF_FLOOD_LIMITS_OF_INSURANCE]
				  , st.[FF_FLOOD_EXCESS_OF_LIMIT]
				  , st.[FF_WIND_PARTICIPATION_LIMIT]
				  , st.[FF_WIND_LIMITS_OF_INSURANCE]
				  , st.[FF_WIND_EXCESS_OF_LIMIT]
				  , st.[FF_OTHER_PARTICIPATION_LIMIT]
				  , st.[FF_OTHER_LIMITS_OF_INSURANCE]
				  , st.[FF_OTHER_EXCESS_OF_LIMIT]
				  , st.TOTAL_LAYER_LMT 
				  , st.CONSTRUCTION_TYPE
				  , st.PROTECTION_CLASS

			  FROM [AW_SRC].[darwin].[DW_POLICY_IMBR] as st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
						AND att_plcy.END_DATE = '12/31/9999'
				WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
								FROM  [AW_SRC].[darwin].[DW_POLICY_IMBR] y
								WHERE st.SUBID = y.SUBID
							)
						AND att_plcy.PLCY_NBR IS NOT NULL ;


                        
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

