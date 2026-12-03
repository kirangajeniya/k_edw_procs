-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMCOP


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMCOP
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMCOP
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMCOP.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
 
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


-- LOOKUP_DRAGON_POLICY_IMCOP

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMCOP] ;
			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMCOP]
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[ACCOUNTS_RECEIVABLE_LIMIT]
				   ,[AUTOMATIC_INCREASE_PCT]
				   ,[BLANKET_REFRIDGERATION]
				   ,[BLANKET_SELLING_PRICE_VAL]
				   ,[BRANDS_LABEL_EXPENSE_LIMIT]
				   ,[BREAKDOWN_MALFUNCTION_FAILURE]
				   ,[BUILDING_PROPERTY_LIMIT]
				   ,[BUSINESS_PERSONAL_PROP_LIMIT]
				   ,[COMBINED_BLANKET_LIMIT]
				   ,[CONSEQUENTIAL_LOSS_LIMIT]
				   ,[CONTRACT_PENALTY_12_MON_LIMIT]
				   ,[CONTRACT_PENALTY_ONE_OCC_LIMIT]
				   ,[COVERAGE_OPTIONS]
				   ,[DAMAGE_FROM_THEFT_LIMIT]
				   ,[DEDUCTIBLE]
				   ,[DEPENDENT_LOCATIONS_LIMIT]
				   ,[EARTHQUAKE_AGG_LIMIT]
				   ,[EARTHQUAKE_BLANKET_CAT_LIMIT]
				   ,[EARTHQUAKE_BLANKET_DED]
				   ,[EARTHQUAKE_COVERAGE]
				   ,[EARTHQUAKE_OCC_LIMIT]
				   ,[EARTHQUAKE_SCHEDULED_CAT_LIMIT]
				   ,[EARTHQUAKE_SCHEDULED_DED]
				   ,[EB_EXPEDITING_EXPENSE_LIMIT]
				   ,[EB_INCOME_COVERAGE_OPTIONS]
				   ,[EB_INCOME_COVERAGES_COINS]
				   ,[EB_INCOME_COVERAGES_DED]
				   ,[EB_INCOME_COVERAGES_LIMIT]
				   ,[EB_OFF_PREMISES_UTILITY_LIMIT]
				   ,[EB_ORDINANCE_OR_LAW_INC_LIMIT]
				   ,[EB_ORDINANCE_OR_LAW_UND_LIMIT]
				   ,[EB_PERIOD_LOSS_EXT_DAYS]
				   ,[EB_POLLUTANTS_LIMIT]
				   ,[EB_PROPERTY_COVERAGES_DED]
				   ,[EB_PROPERTY_DAMAGE_COINSURANCE]
				   ,[EB_PROPERTY_DAMAGE_LIMIT]
				   ,[ELECTRICAL_MAGNETIC_LIMIT]
				   ,[EQUIPMENT_BREAKDOWN_COVERAGE]
				   ,[FINE_ARTS_LIMIT]
				   ,[FLOOD_AGG_LIMIT]
				   ,[FLOOD_BLANKET_CAT_LIMIT]
				   ,[FLOOD_BLANKET_DED]
				   ,[FLOOD_COVERAGE]
				   ,[FLOOD_OCC_LIMIT]
				   ,[FLOOD_SCHEDULED_CAT_LIMIT]
				   ,[FLOOD_SCHEDULED_DED]
				   ,[IC_COINSURANCE]
				   ,[IC_COVERAGE_OPTIONS]
				   ,[IC_MONTHLY_LIMITATION]
				   ,[IC_NEWLY_BUILT_LIMIT]
				   ,[IC_OFF_PREMISES_UTILITY_LIMIT]
				   ,[IC_OVERHEAD_TRANS_LINES_EXC]
				   ,[IC_POLLUTANTS_CLEANUP_LIMIT]
				   ,[IC_PROPERTY_IN_TRANSIT_LIMIT]
				   ,[IC_VIRUS_12_MONTH_LIMIT]
				   ,[IC_VIRUS_ONE_OCC_LIMIT]
				   ,[IC_VIRUS_WAITING_PERIOD]
				   ,[IC_WAITING_PERIOD]
				   ,[INCOME_COVERAGE_PART_COVERAGE]
				   ,[INVENTORY_APPRAISAL_EXP_LIMIT]
				   ,[LOCATION_LIMIT]
				   ,[LOCATIONS_ELECT_NOT_DESC_LIMIT]
				   ,[NEWLY_BUILT_LIMIT]
				   ,[OFF_PREMISES_COMPUTERS_LIMIT]
				   ,[OFF_PREMISES_UTILITY_LIMIT]
				   ,[ORDINANCE_OR_LAW_UND_LIMIT]
				   ,[OVERHEAD_TRANS_LINES_EXC]
				   ,[PERIOD_LOSS_EXT_DAYS]
				   ,[PERSONAL_EFFECTS_LIMIT]
				   ,[POWER_DISRUPTION_EB]
				   ,[POWER_DISRUPTION_OTHER]
				   ,[POWER_SUPPLY_DISTURBANCE_LIMIT]
				   ,[PROPERTY_IN_TRANSIT_LIMIT]
				   ,[PROPERTY_ON_EXHIBITION_LIMIT]
				   ,[REFRIGERANT_CONTAMINATION_EB]
				   ,[REFRIGERANT_CONTAMINATION_OT]
				   ,[SALES_REP_SAMPLES_LIMIT]
				   ,[SCHEDULED_REFRIDGE_MAINTENANCE]
				   ,[SCHEDULED_SELLING_PRICE_VAL]
				   ,[SOFTWARE_STORAGE_LIMIT]
				   ,[SPOILAGE_BLANKET_CAT_LIMIT]
				   ,[SPOILAGE_BLANKET_DEDUCTIBLE]
				   ,[SPOILAGE_COVERAGE]
				   ,[SPOILAGE_SCHEDULED_CAT_LIMIT]
				   ,[SPOILAGE_SCHEDULED_DED]
				   ,[UNDERGROUND_PIPES_LIMIT]
				   ,[VALUABLE_PAPERS_LIMIT]
				   ,[VIRUS_12_MONTH_LIMIT]
				   ,[VIRUS_ONE_OCC_LIMIT]
				   ,[RATE_FACTOR_BUILDING_PROPERTY]
				   ,[RATE_FACTOR_BUS_PER_PROPERTY]
				   ,[RATE_FACTOR_IRPM]
				   ,[CLASSIFICATION_GROUP_NUMBER]
				   ,[IC_OFF_PREMISES_WAITING_PERIOD]
				   ,[PERIL_WIND]
				   ,[PERIL_WIND_A]
				   ,[PERIL_WIND_B]
				   ,[PERIL_WIND_FREE_FORM_OPT]
				   ,[PERIL_INCOME]
				   ,[TOTAL_INCOME_PREMIUM]
				   ,[FLOOD_BLANKET_DED_TYPE]
				   ,[FLOOD_SCHEDULED_DED_TYPE]
				   ,[EARTHQUAKE_BLANKET_DED_TYPE]
				   ,[EARTHQUAKE_SCHEDULED_DED_TYPE]
				   ,[FLOOD_BLANKET_DED_MIN]
				   ,[FLOOD_BLANKET_DED_MAX]
				   ,[FLOOD_BLANKET_DED_PCT]
				   ,[FLOOD_SCHEDULED_DED_MIN]
				   ,[FLOOD_SCHEDULED_DED_MAX]
				   ,[FLOOD_SCHEDULED_DED_PCT]
				   ,[EARTHQUAKE_BLANKET_DED_MIN]
				   ,[EARTHQUAKE_BLANKET_DED_MAX]
				   ,[EARTHQUAKE_BLANKET_DED_PCT]
				   ,[EARTHQUAKE_SCHEDULED_DED_MIN]
				   ,[EARTHQUAKE_SCHEDULED_DED_MAX]
				   ,[EARTHQUAKE_SCHEDULED_DED_PCT]
				   , CONSTRUCTION_TYPE
				   , PROTECTION_CLASS
			)
			SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			  , st.[SUBID]
			  , st.[DRAGON_OBJECT_ID]
			  , st.[USER_SESSION_ID]
			  , st.[TRANSACTION_ID]
			  , st.[TIMESTAMP]
			  , st.[ACCOUNTS_RECEIVABLE_LIMIT]
			  , st.[AUTOMATIC_INCREASE_PCT]
			  , st.[BLANKET_REFRIDGERATION]
			  , st.[BLANKET_SELLING_PRICE_VAL]
			  , st.[BRANDS_LABEL_EXPENSE_LIMIT]
			  , st.[BREAKDOWN_MALFUNCTION_FAILURE]
			  , st.[BUILDING_PROPERTY_LIMIT]
			  , st.[BUSINESS_PERSONAL_PROP_LIMIT]
			  , st.[COMBINED_BLANKET_LIMIT]
			  , st.[CONSEQUENTIAL_LOSS_LIMIT]
			  , st.[CONTRACT_PENALTY_12_MON_LIMIT]
			  , st.[CONTRACT_PENALTY_ONE_OCC_LIMIT]
			  , st.[COVERAGE_OPTIONS]
			  , st.[DAMAGE_FROM_THEFT_LIMIT]
			  , st.[DEDUCTIBLE]
			  , st.[DEPENDENT_LOCATIONS_LIMIT]
			  , st.[EARTHQUAKE_AGG_LIMIT]
			  , st.[EARTHQUAKE_BLANKET_CAT_LIMIT]
			  , st.[EARTHQUAKE_BLANKET_DED]
			  , st.[EARTHQUAKE_COVERAGE]
			  , st.[EARTHQUAKE_OCC_LIMIT]
			  , st.[EARTHQUAKE_SCHEDULED_CAT_LIMIT]
			  , st.[EARTHQUAKE_SCHEDULED_DED]
			  , st.[EB_EXPEDITING_EXPENSE_LIMIT]
			  , st.[EB_INCOME_COVERAGE_OPTIONS]
			  , st.[EB_INCOME_COVERAGES_COINS]
			  , st.[EB_INCOME_COVERAGES_DED]
			  , st.[EB_INCOME_COVERAGES_LIMIT]
			  , st.[EB_OFF_PREMISES_UTILITY_LIMIT]
			  , st.[EB_ORDINANCE_OR_LAW_INC_LIMIT]
			  , st.[EB_ORDINANCE_OR_LAW_UND_LIMIT]
			  , st.[EB_PERIOD_LOSS_EXT_DAYS]
			  , st.[EB_POLLUTANTS_LIMIT]
			  , st.[EB_PROPERTY_COVERAGES_DED]
			  , st.[EB_PROPERTY_DAMAGE_COINSURANCE]
			  , st.[EB_PROPERTY_DAMAGE_LIMIT]
			  , st.[ELECTRICAL_MAGNETIC_LIMIT]
			  , st.[EQUIPMENT_BREAKDOWN_COVERAGE]
			  , st.[FINE_ARTS_LIMIT]
			  , st.[FLOOD_AGG_LIMIT]
			  , st.[FLOOD_BLANKET_CAT_LIMIT]
			  , st.[FLOOD_BLANKET_DED]
			  , st.[FLOOD_COVERAGE]
			  , st.[FLOOD_OCC_LIMIT]
			  , st.[FLOOD_SCHEDULED_CAT_LIMIT]
			  , st.[FLOOD_SCHEDULED_DED]
			  , st.[IC_COINSURANCE]
			  , st.[IC_COVERAGE_OPTIONS]
			  , st.[IC_MONTHLY_LIMITATION]
			  , st.[IC_NEWLY_BUILT_LIMIT]
			  , st.[IC_OFF_PREMISES_UTILITY_LIMIT]
			  , st.[IC_OVERHEAD_TRANS_LINES_EXC]
			  , st.[IC_POLLUTANTS_CLEANUP_LIMIT]
			  , st.[IC_PROPERTY_IN_TRANSIT_LIMIT]
			  , st.[IC_VIRUS_12_MONTH_LIMIT]
			  , st.[IC_VIRUS_ONE_OCC_LIMIT]
			  , st.[IC_VIRUS_WAITING_PERIOD]
			  , st.[IC_WAITING_PERIOD]
			  , st.[INCOME_COVERAGE_PART_COVERAGE]
			  , st.[INVENTORY_APPRAISAL_EXP_LIMIT]
			  , st.[LOCATION_LIMIT]
			  , st.[LOCATIONS_ELECT_NOT_DESC_LIMIT]
			  , st.[NEWLY_BUILT_LIMIT]
			  , st.[OFF_PREMISES_COMPUTERS_LIMIT]
			  , st.[OFF_PREMISES_UTILITY_LIMIT]
			  , st.[ORDINANCE_OR_LAW_UND_LIMIT]
			  , st.[OVERHEAD_TRANS_LINES_EXC]
			  , st.[PERIOD_LOSS_EXT_DAYS]
			  , st.[PERSONAL_EFFECTS_LIMIT]
			  , st.[POWER_DISRUPTION_EB]
			  , st.[POWER_DISRUPTION_OTHER]
			  , st.[POWER_SUPPLY_DISTURBANCE_LIMIT]
			  , st.[PROPERTY_IN_TRANSIT_LIMIT]
			  , st.[PROPERTY_ON_EXHIBITION_LIMIT]
			  , st.[REFRIGERANT_CONTAMINATION_EB]
			  , st.[REFRIGERANT_CONTAMINATION_OT]
			  , st.[SALES_REP_SAMPLES_LIMIT]
			  , st.[SCHEDULED_REFRIDGE_MAINTENANCE]
			  , st.[SCHEDULED_SELLING_PRICE_VAL]
			  , st.[SOFTWARE_STORAGE_LIMIT]
			  , st.[SPOILAGE_BLANKET_CAT_LIMIT]
			  , st.[SPOILAGE_BLANKET_DEDUCTIBLE]
			  , st.[SPOILAGE_COVERAGE]
			  , st.[SPOILAGE_SCHEDULED_CAT_LIMIT]
			  , st.[SPOILAGE_SCHEDULED_DED]
			  , st.[UNDERGROUND_PIPES_LIMIT]
			  , st.[VALUABLE_PAPERS_LIMIT]
			  , st.[VIRUS_12_MONTH_LIMIT]
			  , st.[VIRUS_ONE_OCC_LIMIT]
			  , st.[RATE_FACTOR_BUILDING_PROPERTY]
			  , st.[RATE_FACTOR_BUS_PER_PROPERTY]
			  , st.[RATE_FACTOR_IRPM]
			  , st.[CLASSIFICATION_GROUP_NUMBER]
			  , st.[IC_OFF_PREMISES_WAITING_PERIOD]
			  , st.[PERIL_WIND]
			  , st.[PERIL_WIND_A]
			  , st.[PERIL_WIND_B]
			  , st.[PERIL_WIND_FREE_FORM_OPT]
			  , st.[PERIL_INCOME]
			  , st.[TOTAL_INCOME_PREMIUM]
			  , st.[FLOOD_BLANKET_DED_TYPE]
			  , st.[FLOOD_SCHEDULED_DED_TYPE]
			  , st.[EARTHQUAKE_BLANKET_DED_TYPE]
			  , st.[EARTHQUAKE_SCHEDULED_DED_TYPE]
			  , st.[FLOOD_BLANKET_DED_MIN]
			  , st.[FLOOD_BLANKET_DED_MAX]
			  , st.[FLOOD_BLANKET_DED_PCT]
			  , st.[FLOOD_SCHEDULED_DED_MIN]
			  , st.[FLOOD_SCHEDULED_DED_MAX]
			  , st.[FLOOD_SCHEDULED_DED_PCT]
			  , st.[EARTHQUAKE_BLANKET_DED_MIN]
			  , st.[EARTHQUAKE_BLANKET_DED_MAX]
			  , st.[EARTHQUAKE_BLANKET_DED_PCT]
			  , st.[EARTHQUAKE_SCHEDULED_DED_MIN]
			  , st.[EARTHQUAKE_SCHEDULED_DED_MAX]
			  , st.[EARTHQUAKE_SCHEDULED_DED_PCT]
			  , st.CONSTRUCTION_TYPE
			  , st.PROTECTION_CLASS

		  FROM [AW_SRC].[darwin].[DW_POLICY_IMCOP] as st
						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
								ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
								AND att_plcy.END_DATE = '12/31/9999'
						WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
										FROM  [AW_SRC].[darwin].[DW_POLICY_IMCOP] y
										WHERE st.SUBID = y.SUBID
								)
								AND att_plcy.PLCY_NBR IS NOT NULL;
		-- 
                        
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

