-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_TRADECREDIT

     

     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_TRADECREDIT
     AS
     
      /***************************************************************************************************
     	**		Name:	dbo.usp_load_LOOKUP_POLICY_TRADECREDIT
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_TRADECREDIT
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		12/22/2015	Edwin I		 Initial version.  Separated each table load out of
     	**                                   		 EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
     	**                                   		 into individual stored procs in EDW_PREPROD.
      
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
     		
				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_TRADECREDIT];		
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_TRADECREDIT]
					 (		
						[PLCY_NBR]
						   ,[SUBID]
						   ,[DRAGON_OBJECT_ID]
						   ,[USER_SESSION_ID]
						   ,[TRANSACTION_ID]
						   ,[TIMESTAMP]
						   ,[TYPE_ORG]
						   ,[TOT_REVENUES]
						   ,[MAX_TERMS_OF_PAYMENT]
						   ,[INSOLVENCY]
						   ,[PROTRACTED_DEFAULT]
						   ,[POLITICAL_RISK]
						   ,[TOT_SALES_TURNOVER]
						   ,[AVERAGE_TERMS_OF_SALE]
						   ,[TOT_NUMBER_BUYERS]
						   ,[GOODS_INSURED]
						   ,[MAX_EXTENSION_PERIOD]
						   ,[POLICY_LIMIT]
						   ,[DISCRETIONARY_CREDIT_LIMIT]
						   ,[NON_QUAL_LOSS]
						   ,[DEDUCTIBLE]
						   ,[INSURED_PERCENT]
						   ,[BUYER_LIMIT_FEE]
						   ,[WAITING_PERIOD]
						   ,[TYPE_PREMIUM]
						   ,[PREM_ADJ_RATE]
						   ,[BUYER_LOL_CHECKBOX]
						   ,[COUNTRY_LOL_CHECKBOX]
					)
					SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[TRADECREDIT_SUBID] as SUBID
						, st.[DRAGON_OBJECT_ID]
						, st.[USER_SESSION_ID]
						, st.[TRANSACTION_ID]     
						, st.[TIMESTAMP]
						, st.[TYPE_ORG]
						, st.[TOT_REVENUES]
						, st.[MAX_TERMS_OF_PAYMENT]
						, st.[INSOLVENCY]
						, st.[PROTRACTED_DEFAULT]
						, st.[POLITICAL_RISK]
						, st.[TOT_SALES_TURNOVER]
						, st.[AVERAGE_TERMS_OF_SALE]
						, st.[TOT_NUMBER_BUYERS]
						, st.[GOODS_INSURED]
						, st.[MAX_EXTENSION_PERIOD]
						, st.[POLICY_LIMIT]
						, st.[DISCRETIONARY_CREDIT_LIMIT]
						, st.[NON_QUAL_LOSS]
						, st.[DEDUCTIBLE]
						, st.[INSURED_PERCENT]
						, st.[BUYER_LIMIT_FEE]
						, st.[WAITING_PERIOD]
						, st.[TYPE_PREMIUM]
						, st.[PREM_ADJ_RATE]
						, st.[BUYER_LOL_CHECKBOX]
						, st.[COUNTRY_LOL_CHECKBOX]
				  FROM [AW_SRC].[darwin].[DW_POLICY_TRADECREDIT] AS st
		  			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.TRADECREDIT_SUBID
						AND att_plcy.END_DATE = '12/31/9999'
						AND att_plcy.PLCY_NBR IS NOT NULL 

					WHERE st.TRANSACTION_ID = ( SELECT  MAX(ISNULL(y.TRANSACTION_ID,  0))
									FROM  [AW_SRC].[darwin].DW_POLICY_TRADECREDIT y
									WHERE st.TRADECREDIT_SUBID = y.TRADECREDIT_SUBID
						)
	
                             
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
                 @pn_error_number = @vn_error,  @ps_comment = NULL, 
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
                 @pn_error_number = @vn_error,  @ps_comment = @vs_user_message, 
                 @pn_max_processed_event_id = @vn_max_event_id
                 
     		/*Log error in error_log table */
     
             EXEC etl.dbo.insert_error_log @process_name = @vs_process_name, 
                 @object_name = @vs_object_name,  @user_message = @vs_user_message, 
                 @status = 0,  @remedy = 'Contact EDW team'
     
     		/*Raise error to SQL Agent*/
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message,  @vn_error_severity,  @vn_error_state )
     
         END CATCH	
     
