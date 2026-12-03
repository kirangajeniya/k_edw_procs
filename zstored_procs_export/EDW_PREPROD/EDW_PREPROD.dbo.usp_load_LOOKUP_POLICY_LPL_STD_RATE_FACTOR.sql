-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_LPL_STD_RATE_FACTOR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_LPL_STD_RATE_FACTOR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_LPL_STD_RATE_FACTOR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL_STD_RATE_FACTOR Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/15/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STD_RATE_FACTOR];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STD_RATE_FACTOR]
		     (	
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[CLASS_OF_BUSINESS]
			   ,[UNUSUAL_RISK]
			   ,[COMBINED_SCHEDULE]
			   ,[SIZE_OF_ORG]
			   ,[FINANCIAL_CONDITION]
			   ,[AOP_CONCENTRATION_ADJUSTMENT]
			   ,[AOP_MANAGEMENT]
			   ,[CLIENT_BASE]
			   ,[DOCK_CONTROL_SYSTEMS]
			   ,[USE_OF_ENGAGEMENT]
			   ,[NUMBER_OF_SUITS]
			   ,[PCT_OF_BILLINGS_OVERDUE]
			   ,[CONFLICT_INTEREST_SYSTEMS]
			   ,[DO_SERVICES]
			   ,[FIDUCIARY_CONTROL]
			   ,[COMBINED_RISK_MGMT]
			   ,[INDIVIDUAL_RISK_MGMT]
			   ,[YEARS_IN_BUSINESS]
			   ,[ZIP_CODE]
			   ,[NUMBER_OF_CLAIMS]
			   ,[CLAIMS_AMOUNT]
			   ,[DEFENSE_EXPENSE_TREATMENT]
			   ,[OFFICES_OUTSIDE_USA]
			)
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR
				, st.[SUBID]
				, st.[DRAGON_OBJECT_ID]
				, st.[USER_SESSION_ID]
				, st.[TRANSACTION_ID]
				, st.[TIMESTAMP]
				, st.[CLASS_OF_BUSINESS]
				, st.[UNUSUAL_RISK]
				, st.[COMBINED_SCHEDULE]
				, st.[SIZE_OF_ORG]
				, st.[FINANCIAL_CONDITION]
				, st.[AOP_CONCENTRATION_ADJUSTMENT]
				, st.[AOP_MANAGEMENT]
				, st.[CLIENT_BASE]
				, st.[DOCK_CONTROL_SYSTEMS]
				, st.[USE_OF_ENGAGEMENT]
				, st.[NUMBER_OF_SUITS]
				, st.[PCT_OF_BILLINGS_OVERDUE]
				, st.[CONFLICT_INTEREST_SYSTEMS]
				, st.[DO_SERVICES]
				, st.[FIDUCIARY_CONTROL]
				, st.[COMBINED_RISK_MGMT]
				, st.[INDIVIDUAL_RISK_MGMT]
				, st.[YEARS_IN_BUSINESS]
				, st.[ZIP_CODE]
				, st.[NUMBER_OF_CLAIMS]
				, st.[CLAIMS_AMOUNT]
				, st.[DEFENSE_EXPENSE_TREATMENT]
				, st.[OFFICES_OUTSIDE_USA]

			 FROM [AW_SRC].[darwin].[DW_POLICY_LPL_STD_RATE_FACTOR] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SUBID
					AND att_plcy.END_DATE = '12/31/9999'
			  WHERE   
					st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_LPL_STD_RATE_FACTOR] y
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
     
