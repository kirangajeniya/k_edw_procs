-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		09/03/2015	 Edwin I		 Initial version.  
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.
      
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
		
		
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_CONDO]
		   (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
		           ,[TIMESTAMP]
		           ,[CONDOMINIUM]
		           ,[HOMEOWNER_ASSOCIATION_PUD]
		           ,[COMMERCIAL_COMMUNITY_ASSOC]
		           ,[PROPERTY_OWNERS_ASSOCIATION]
		           ,[COOPERATIVE]
		           ,[INTERVAL_TIMESHARE_ASSOC]
		           ,[AVERAGE_UNIT_LOT_VALUE]
		           ,[DETAIL_PROPERTY_TRANS_RESTRICT]
		           ,[DETAIL_PROPERTY_USE_RESTRICT]
		           ,[BYLAWS_REQUIRE_ARBITRATION]
		           ,[ANYONE_OWN_MULTI_UNITS_OVER_5]
		           ,[BUILDER_OWNERSHIP_INTEREST]
		           ,[PROPERTY_TRANSFER_RESTRICTIONS]
		           ,[PROPERTY_USE_RESTRICTIONS]
		           ,[DETAILS_OWN_MULTI_UNITS_OVER_5]
		           ,[MEMBERSHIP_MANDATORY]
		           ,[PCT_UNITS_RENTED_LEASED]
		           ,[PCT_UNITS_SOLD]
		           ,[TOTAL_NUMBER_OF_UNITS_LOTS]
		           ,[FACILITY_SWIMMING_POOL]
		           ,[FACILITY_GOLF_COURSE]
		           ,[FACILITY_EQUESTRIAN]
		           ,[FACILITY_TENNIS_FACILITY]
		           ,[FACILITY_OTHER_SPORTS]
		           ,[FACILITY_MARINA]
		           ,[FACILITY_CLUBHOUSE]
		           ,[FACILITY_RESTAURANT]
		           ,[FACILITY_CHILDCARE]
		           ,[FACILITY_MEDICAL]
		           ,[FACILITY_SECURITY]
		           ,[DETAIL_ELECTIONS_LEGAL_ACTION]
		           ,[COMPLETED_FORECLOSURE_SALE]
		           ,[BOARD_TAKEN_LEGAL_ACTION]
		           ,[ANY_BOARD_ELECTIONS_CHALLENGED]
		           ,[NUMBER_FORECLOSURES]
		           ,[NUMBER_LIENS]
		           ,[TRANSACTION_TYPE]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			  , st.[MGMTLIAB_SUBID] as SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[CONDOMINIUM]
		      , st.[HOMEOWNER_ASSOCIATION_PUD]
		      , st.[COMMERCIAL_COMMUNITY_ASSOC]
		      , st.[PROPERTY_OWNERS_ASSOCIATION]
		      , st.[COOPERATIVE]
		      , st.[INTERVAL_TIMESHARE_ASSOC]
		      , st.[AVERAGE_UNIT_LOT_VALUE]
		      , st.[DETAIL_PROPERTY_TRANS_RESTRICT]
		      , st.[DETAIL_PROPERTY_USE_RESTRICT]
		      , st.[BYLAWS_REQUIRE_ARBITRATION]
		      , st.[ANYONE_OWN_MULTI_UNITS_OVER_5]
		      , st.[BUILDER_OWNERSHIP_INTEREST]
		      , st.[PROPERTY_TRANSFER_RESTRICTIONS]
		      , st.[PROPERTY_USE_RESTRICTIONS]
		      , st.[DETAILS_OWN_MULTI_UNITS_OVER_5]
		      , st.[MEMBERSHIP_MANDATORY]
		      , st.[PCT_UNITS_RENTED_LEASED]
		      , st.[PCT_UNITS_SOLD]
		      , st.[TOTAL_NUMBER_OF_UNITS_LOTS]
		      , st.[FACILITY_SWIMMING_POOL]
		      , st.[FACILITY_GOLF_COURSE]
		      , st.[FACILITY_EQUESTRIAN]
		      , st.[FACILITY_TENNIS_FACILITY]
		      , st.[FACILITY_OTHER_SPORTS]
		      , st.[FACILITY_MARINA]
		      , st.[FACILITY_CLUBHOUSE]
		      , st.[FACILITY_RESTAURANT]
		      , st.[FACILITY_CHILDCARE]
		      , st.[FACILITY_MEDICAL]
		      , st.[FACILITY_SECURITY]
		      , st.[DETAIL_ELECTIONS_LEGAL_ACTION]
		      , st.[COMPLETED_FORECLOSURE_SALE]
		      , st.[BOARD_TAKEN_LEGAL_ACTION]
		      , st.[ANY_BOARD_ELECTIONS_CHALLENGED]
		      , st.[NUMBER_FORECLOSURES]
		      , st.[NUMBER_LIENS]
		      , st.[TRANSACTION_TYPE]
		  FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_CONDO] as st
		 
		 	LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
			WHERE   
				st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
					FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_CONDO] y
					WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID 
				) AND
				att_plcy.PLCY_NBR IS NOT NULL ; 

		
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
     
