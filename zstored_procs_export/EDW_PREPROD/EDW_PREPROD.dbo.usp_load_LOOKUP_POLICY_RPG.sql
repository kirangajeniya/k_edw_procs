-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_RPG

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_RPG
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_RPG
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_RPG Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		03/15/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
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
     

			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_RPG];

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_RPG]
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[PROGRAM]
				   ,[POLICY_TYPE]
				   ,[UMBRELLA_LIMIT]
				   ,[SELF_INSURED_RETENTION]
				   ,[EXP_INSURANCE_RENEWAL]
				   ,[EXP_UMBRELLA]
				   ,[EXP_UMBRELLA_CARRIER]
				   ,[EXP_UMBRELLA_LIMIT]
				   ,[EXP_ANNUAL_PREMIUM]
				   ,[UP_ON_ISO_FORMS]
				   ,[DEFENSE_COSTS_INSIDE_LOI]
				   ,[SUBLIMITS_LESS_THAN_MILLION]
				   ,[EXPOSURE_LIVING_FACILITY]
				   ,[KITCHEN_AUTO_FIRE_SUPRESSION]
				   ,[AM_RATING_LESS_A7]
				   ,[POLICY_PREMIUM]
				   ,[TRIA_AMOUNT]
				   ,[ATTACH_PREMOPS]
				   ,[ATTACH_PROD]
				   ,[ATTACH_AUTO]
				   ,[PRIMARY_LIMIT_PREMOPS]
				   ,[PRIMARY_LIMIT_PROD]
				   ,[PRIMARY_LIMIT_AUTO])
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR
				  , st.[SUBID]
				  , st.[DRAGON_OBJECT_ID]
				  , st.[USER_SESSION_ID]
				  , st.[TRANSACTION_ID]
				  , st.[TIMESTAMP]
				  , st.[PROGRAM]
				  , st.[POLICY_TYPE]
				  , st.[UMBRELLA_LIMIT]
				  , st.[SELF_INSURED_RETENTION]
				  , st.[EXP_INSURANCE_RENEWAL]
				  , st.[EXP_UMBRELLA]
				  , st.[EXP_UMBRELLA_CARRIER]
				  , st.[EXP_UMBRELLA_LIMIT]
				  , st.[EXP_ANNUAL_PREMIUM]
				  , st.[UP_ON_ISO_FORMS]
				  , st.[DEFENSE_COSTS_INSIDE_LOI] 
				  , st.[SUBLIMITS_LESS_THAN_MILLION]
				  , st.[EXPOSURE_LIVING_FACILITY]
				  , st.[KITCHEN_AUTO_FIRE_SUPRESSION]
				  , st.[AM_RATING_LESS_A7]
				  , st.[POLICY_PREMIUM]
				  , st.[TRIA_AMOUNT]
				  , st.[ATTACH_PREMOPS]
				  , st.[ATTACH_PROD]
				  , st.[ATTACH_AUTO]
				  , st.[PRIMARY_LIMIT_PREMOPS]
				  , st.[PRIMARY_LIMIT_PROD]
				  , st.[PRIMARY_LIMIT_AUTO]
			FROM [AW_SRC].[darwin].[DW_POLICY_RPG] AS st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
				AND att_plcy.END_DATE = '12/31/9999'

				WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_RPG] y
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
     
