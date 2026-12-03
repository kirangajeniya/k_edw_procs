-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_RPG_GL

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_RPG_GL
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RPG_GL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_RPG_GL Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		03/15/2016	 Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.


      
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_RPG_GL];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_RPG_GL]
		           ([PLCY_NBR]
		           ,[SUBID]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
		           ,[TIMESTAMP]
		           ,[LOCATIONS_IN_COMPLIANCE]
		           ,[LOCATIONS_IN_COMPLIANCE_DESC]
		           ,[EXPOSURE_SUBS_HOUSING]
		           ,[EXPOSURE_MORE_THAN_25P_SUBS]
		           ,[EXPOSURE_RELIGIOUS_INS]
		           ,[EXPOSURE_LIVINGFACILITY]
		           ,[EXPOSURE_SENIOR_HOUSING]
		           ,[EXPOSURE_SCHOOL]
		           ,[EXPOSURE_DAYCARE]
		           ,[EXPOSURE_STUDENT_HOUSING]
		           ,[EXPOSURE_NIGHTCLUB]
		           ,[EXPOSURE_50STORIES]
		           ,[EXPOSURE_25STORIES]
		           ,[EXPOSURE_MARINA_SLIPS]
		           ,[REFUELLING_STATIONS]
		           ,[TP_UNAUTHORIZED_ACCESS]
		           ,[SLIPS_OWNEDBY_CONDO]
		           ,[SELFLOCKING_GATE]
		           ,[HABITATIONAL_UNITS_SPACE]
		           ,[ARMED_SECURITY_PERSONNEL]
		           ,[ARMED_GUARD_EMPLOYEE]
		           ,[ARMED_GUARD_LIABILTY_COVERAGE]
		           ,[BUILDING_70P_OCC]
		           ,[SCHEDULED_LOCATIONS_VACANT]
		           ,[HABITABLE_CONDITION]
		           ,[PREVENT_UNAUTHORIZED_TP]
		           ,[INSURED_ONCE_IN_WEEK]
		           ,[CONSTRUCTION_PLANNED]
		           ,[SEEKING_TENANTS]
		           ,[POOL]
		           ,[POOL_DIVINGBOARD]
		           ,[SMOKE_DETECTORS]
		           ,[EGRESS_PER_FLOOR]
		           ,[OVER_9STORIES]
		           ,[HOTEL_OPERATIONS]
		           ,[LIMITED_SERVICE_HOTELS]
		           ,[RESTAURANT]
		           ,[RESTAURANT_FIRE_SUPRESSION]
		           ,[LIQUOR_RECEIPTS_EXCESS_30P]
		           ,[RECREATION_ACT]
		           ,[OTHER_RECREATION_ACT]
		           ,[HIGH_HAZARD_MATERIALS]
		           ,[CONSTRUCTION_NEXT_12MON]
		           ,[VACANT_LAND_ACTIVITY]
		           ,[POSS_MIN_3YRS]
		           ,[POSS_MIN_3YRS_OTHER_DESC]
		           ,[AGG_GL_LOSSES_EXCEED_750K]
		           ,[SINGLE_GL_LOSS_GREATER_250K]
		           ,[BUILDING_70P_OCC_REASON]
		           ,[POSS_MIN_3YRS_REASON]
		           ,[EXP_NY_APARTMENTS]
		           ,[EXP_NY_CONDO_WITHOUT_DO]
		           ,[EXP_NY_CONDO_WITH_DO]
		           ,[EXP_NY_TOWNHOUSE]
		           ,[EXP_NY_SINGLE_FAMILY]
		           ,[EXP_NY_COMMERCIAL]
		           ,[EXP_NY_SERVICE_HOTEL]
		           ,[EXP_NY_VACANT_LAND]
		           ,[EXP_NY_SWM]
		           ,[EXP_NNY_APARTMENTS]
		           ,[EXP_NNY_CONDO_WITHOUT_DO]
		           ,[EXP_NNY_CONDO_WITH_DO]
		           ,[EXP_NNY_TOWNHOUSE]
		           ,[EXP_NNY_SINGLE_FAMILY]
		           ,[EXP_NNY_COMMERCIAL]
		           ,[EXP_NNY_SERVICE_HOTEL]
		           ,[EXP_NNY_VACANT_LAND]
		           ,[EXP_NNY_SWM])
		SELECT
		att_plcy.PLCY_NBR as PLCY_NBR 
		      , st.[SUBID]
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[LOCATIONS_IN_COMPLIANCE]
		      , st.[LOCATIONS_IN_COMPLIANCE_DESC]
		      , st.[EXPOSURE_SUBS_HOUSING]
		      , st.[EXPOSURE_MORE_THAN_25P_SUBS]
		      , st.[EXPOSURE_RELIGIOUS_INS]
		      , st.[EXPOSURE_LIVINGFACILITY]
		      , st.[EXPOSURE_SENIOR_HOUSING]
		      , st.[EXPOSURE_SCHOOL]
		      , st.[EXPOSURE_DAYCARE]
		      , st.[EXPOSURE_STUDENT_HOUSING]
		      , st.[EXPOSURE_NIGHTCLUB]
		      , st.[EXPOSURE_50STORIES]
		      , st.[EXPOSURE_25STORIES]
		      , st.[EXPOSURE_MARINA_SLIPS]
		      , st.[REFUELLING_STATIONS]
		      , st.[TP_UNAUTHORIZED_ACCESS]
		      , st.[SLIPS_OWNEDBY_CONDO]
		      , st.[SELFLOCKING_GATE]
		      , st.[HABITATIONAL_UNITS_SPACE]
		      , st.[ARMED_SECURITY_PERSONNEL]
		      , st.[ARMED_GUARD_EMPLOYEE]
		      , st.[ARMED_GUARD_LIABILTY_COVERAGE]
		      , st.[BUILDING_70P_OCC]
		      , st.[SCHEDULED_LOCATIONS_VACANT]
		      , st.[HABITABLE_CONDITION]
		      , st.[PREVENT_UNAUTHORIZED_TP]
		      , st.[INSURED_ONCE_IN_WEEK]
		      , st.[CONSTRUCTION_PLANNED]
		      , st.[SEEKING_TENANTS]
		      , st.[POOL]
		      , st.[POOL_DIVINGBOARD]
		      , st.[SMOKE_DETECTORS]
		      , st.[EGRESS_PER_FLOOR]
		      , st.[OVER_9STORIES]
		      , st.[HOTEL_OPERATIONS]
		      , st.[LIMITED_SERVICE_HOTELS]
		      , st.[RESTAURANT]
		      , st.[RESTAURANT_FIRE_SUPRESSION]
		      , st.[LIQUOR_RECEIPTS_EXCESS_30P]
		      , st.[RECREATION_ACT]
		      , st.[OTHER_RECREATION_ACT]
		      , st.[HIGH_HAZARD_MATERIALS]
		      , st.[CONSTRUCTION_NEXT_12MON]
		      , st.[VACANT_LAND_ACTIVITY]
		      , st.[POSS_MIN_3YRS]
		      , st.[POSS_MIN_3YRS_OTHER_DESC]
		      , st.[AGG_GL_LOSSES_EXCEED_750K]
		      , st.[SINGLE_GL_LOSS_GREATER_250K]
		      , st.[BUILDING_70P_OCC_REASON]
		      , st.[POSS_MIN_3YRS_REASON]
		      , st.[EXP_NY_APARTMENTS]
		      , st.[EXP_NY_CONDO_WITHOUT_DO]
		      , st.[EXP_NY_CONDO_WITH_DO]
		      , st.[EXP_NY_TOWNHOUSE]
		      , st.[EXP_NY_SINGLE_FAMILY]
		      , st.[EXP_NY_COMMERCIAL]
		      , st.[EXP_NY_SERVICE_HOTEL]
		      , st.[EXP_NY_VACANT_LAND]
		      , st.[EXP_NY_SWM]
		      , st.[EXP_NNY_APARTMENTS]
		      , st.[EXP_NNY_CONDO_WITHOUT_DO]
		      , st.[EXP_NNY_CONDO_WITH_DO]
		      , st.[EXP_NNY_TOWNHOUSE]
		      , st.[EXP_NNY_SINGLE_FAMILY]
		      , st.[EXP_NNY_COMMERCIAL]
		      , st.[EXP_NNY_SERVICE_HOTEL]
		      , st.[EXP_NNY_VACANT_LAND]
		      , st.[EXP_NNY_SWM]
		FROM [AW_SRC].[darwin].[DW_POLICY_RPG_GL] AS st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		
				WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_RPG_GL] y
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
     
