-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_PRIMARY_AUTO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_PRIMARY_AUTO
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_PRIMARY_AUTO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_PRIMARY_AUTO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/13/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PRIMARY_AUTO];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PRIMARY_AUTO]
		     (
				[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[NETRATE_QUOTE_ID]
			   ,[COMBINED_SINGLE_LIMIT]
			   ,[TOTAL_VEH_PPT]
			   ,[TOTAL_VEH_LIGHT]
			   ,[TOTAL_VEH_MEDIUM]
			   ,[TOTAL_VEH_HEAVY]
			   ,[TOTAL_VEH_EXTRA_HEAVY]
			   ,[TOTAL_VEH_EXTRA_HEAVY_LONG]
			   ,[TOTAL_VEH_TRACTOR]
			   ,[TOTAL_VEH_TRACTOR_LONG]
			   ,[TOTAL_VEH_POLICE]
			   ,[TOTAL_VEH_AMB_EMER]
			   ,[TOTAL_VEH_AMB_NON_EMER]
			   ,[TOTAL_VEH_BUSES]
			   ,[LIABILITY_SYMBOL]
			   ,[PIP_SYMBOL]
			   ,[ADDED_PIP_SYMBOL]
			   ,[MEDICAL_SYMBOL]
			   ,[UNINSURED_SYMBOL]
			   ,[UNDERINSURED_SYMBOL]
			   ,[HIRED_NON_OWNED_SYMBOL]
			   ,[PD_COMPREHENSIVE_SYMBOL]
			   ,[PD_COLLISION_SYMBOL]
			   ,[PD_HIRED_SYMBOL]
			   ,[PD_TOWING_SYMBOL]
			   ,[RENTAL_REIMBURSE_SYMBOL]
			   ,[PIP_LIMIT]
			   ,[MEDICAL_PAYMENTS_LIMIT]
			   ,[UNINSURED_LIMIT]
			   ,[UNDERINSURED_LIMIT]
			   ,[HIRED_NON_OWNED_LIMIT]
			   ,[PD_COMPREHENSIVE_DED]
			   ,[PD_COLLISION_DED]
			   ,[PD_HIRED_DED]
			   ,[PD_TOWING_LIMIT]
			   ,[RENTAL_LIMIT_ONE_DAY]
			   ,[RENTAL_LIMIT_ONE_PERIOD]
			   ,[LIABILITY_PREMIUM]
			   ,[PIP_PREMIUM]
			   ,[AUTO_MEDICAL_PREMIUM]
			   ,[UNINSURED_PREMIUM]
			   ,[UNDERINSURED_PREMIUM]
			   ,[AUTO_PD_PREMIUM]
			   ,[COLLISION_PREMIUM]
			   ,[TERRORISM_PREMIUM]
			   ,[TOTAL_VEH_TRAILER]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[SUBID]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[NETRATE_QUOTE_ID]
			, st.[COMBINED_SINGLE_LIMIT]
			, st.[TOTAL_VEH_PPT]
			, st.[TOTAL_VEH_LIGHT]
			, st.[TOTAL_VEH_MEDIUM]
			, st.[TOTAL_VEH_HEAVY]
			, st.[TOTAL_VEH_EXTRA_HEAVY]
			, st.[TOTAL_VEH_EXTRA_HEAVY_LONG]
			, st.[TOTAL_VEH_TRACTOR]
			, st.[TOTAL_VEH_TRACTOR_LONG]
			, st.[TOTAL_VEH_POLICE]
			, st.[TOTAL_VEH_AMB_EMER]
			, st.[TOTAL_VEH_AMB_NON_EMER]
			, st.[TOTAL_VEH_BUSES]
			, st.[LIABILITY_SYMBOL]
			, st.[PIP_SYMBOL]
			, st.[ADDED_PIP_SYMBOL]
			, st.[MEDICAL_SYMBOL]
			, st.[UNINSURED_SYMBOL]
			, st.[UNDERINSURED_SYMBOL]
			, st.[HIRED_NON_OWNED_SYMBOL]
			, st.[PD_COMPREHENSIVE_SYMBOL]
			, st.[PD_COLLISION_SYMBOL]
			, st.[PD_HIRED_SYMBOL]
			, st.[PD_TOWING_SYMBOL]
			, st.[RENTAL_REIMBURSE_SYMBOL]
			, st.[PIP_LIMIT]
			, st.[MEDICAL_PAYMENTS_LIMIT]
			, st.[UNINSURED_LIMIT]
			, st.[UNDERINSURED_LIMIT]
			, st.[HIRED_NON_OWNED_LIMIT]
			, st.[PD_COMPREHENSIVE_DED]
			, st.[PD_COLLISION_DED]
			, st.[PD_HIRED_DED]
			, st.[PD_TOWING_LIMIT]
			, st.[RENTAL_LIMIT_ONE_DAY]
			, st.[RENTAL_LIMIT_ONE_PERIOD]
			, st.[LIABILITY_PREMIUM]
			, st.[PIP_PREMIUM]
			, st.[AUTO_MEDICAL_PREMIUM]
			, st.[UNINSURED_PREMIUM]
			, st.[UNDERINSURED_PREMIUM]
			, st.[AUTO_PD_PREMIUM]
			, st.[COLLISION_PREMIUM]
			, st.[TERRORISM_PREMIUM]
			, st.[TOTAL_VEH_TRAILER]

		FROM [AW_SRC].[darwin].[DW_POLICY_PRIMARY_AUTO] as st

					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.SUBID
						AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
					st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_PRIMARY_AUTO] y
									WHERE st.SUBID = y.SUBID 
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
     
