-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MCEO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MCEO
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MCEO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MCEO Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/26/2015	Edwin I		 Initial version.  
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

				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MCEO];

				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MCEO]
      				(
					    [PLCY_NBR]
					   ,[SUBID]
					   ,[DRAGON_OBJECT_ID]
					   ,[MCEO_AGG_LMT_OF_LIAB_A]
					   ,[MCEO_AGG_LMT_OF_LIAB_B]
					   ,[MCEO_AGG_LMT_OF_LIAB_C]
					   ,[MCEO_IND_LMT_OF_LIAB_A]
					   ,[MCEO_IND_LMT_OF_LIAB_B]
					   ,[MCEO_RETENTION]
					   ,[TRANSACTION_ID]
					   ,[USER_SESSION_ID]
					   ,[TIMESTAMP]
					   ,[TOTAL_ASSETS]
					   ,[TOTAL_REVENUES]
					   ,[EQUITY]
					   ,[NO_OF_FULL_TIME_EMPLOYEES]
					   ,[NO_OF_PART_TIME_EMPLOYEES]
					   ,[NO_OF_ENROLLEES]
					   ,[NO_OF_EMPLOYED_PHYSICIANS]
					   ,[NO_OF_CONTRACTED_PHYSICIANS]
					   ,[ERP_PERIOD]
					   ,[ERP_PERCENTAGE]
					   ,[ERP_PERIOD_MONTHS]
					   ,[ERP_PCT]
					   ,[ERP_PERIOD_MONTHS_2]
					   ,[ERP_PCT_2]
					   ,[ERP_PERIOD_MONTHS_3]
					   ,[ERP_PCT_3]
					   ,[RECORDS]
					   ,[PLAN_ASSETS]
					   ,[PLAN_PARTICIPANTS]
					   ,[MCCL_LIMIT1]
					   ,[MCCL_LIMIT2]
					   ,[MCCL_LIMIT3]
					   ,[MCCL_RETENTION1]
					   ,[MCCL_RETENTION2]
					   ,[MCCL_RETENTION3]
					   ,[MCCL_RETENTION4]
					   ,[MCCL_RETENTION5]
					   ,[MCCL_RETRO_PL]
					   ,[MCCL_RETRO_ML]
					   ,[MCCL_PREMIUM_PL]
					   ,[MCCL_PREMIUM_DO]
					   ,[MCCL_PREMIUM_EPL]
					   ,[MCCL_PREMIUM_FIDUCIARY]
					   ,[BPP_LIMIT1]
					   ,[BPP_LIMIT2]
					   ,[BPP_LIMIT3]
					   ,[BPP_RETENTION1]
				   ) 
				SELECT
					att_plcy.PLCY_NBR as PLCY_NBR 
					  , st.[MCEO_SUBID] AS SUBID
					  , st.[DRAGON_OBJECT_ID]
					  , st.[MCEO_AGG_LMT_OF_LIAB_A]
					  , st.[MCEO_AGG_LMT_OF_LIAB_B]
					  , st.[MCEO_AGG_LMT_OF_LIAB_C]
					  , st.[MCEO_IND_LMT_OF_LIAB_A]
					  , st.[MCEO_IND_LMT_OF_LIAB_B]
					  , st.[MCEO_RETENTION]
					  , st.[TRANSACTION_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TIMESTAMP]
					  , st.[TOTAL_ASSETS]
					  , st.[TOTAL_REVENUES]
					  , st.[EQUITY]
					  , st.[NO_OF_FULL_TIME_EMPLOYEES]
					  , st.[NO_OF_PART_TIME_EMPLOYEES]
					  , st.[NO_OF_ENROLLEES]
					  , st.[NO_OF_EMPLOYED_PHYSICIANS]
					  , st.[NO_OF_CONTRACTED_PHYSICIANS]
					  , st.[ERP_PERIOD]
					  , st.[ERP_PERCENTAGE]
					  , st.[ERP_PERIOD_MONTHS]
					  , st.[ERP_PCT]
					  , st.[ERP_PERIOD_MONTHS_2]
					  , st.[ERP_PCT_2]
					  , st.[ERP_PERIOD_MONTHS_3]
					  , st.[ERP_PCT_3]
					  , st.[RECORDS]
					  , st.[PLAN_ASSETS]
					  , st.[PLAN_PARTICIPANTS]
					  , st.[MCCL_LIMIT1]
					  , st.[MCCL_LIMIT2]
					  , st.[MCCL_LIMIT3]
					  , st.[MCCL_RETENTION1]
					  , st.[MCCL_RETENTION2]
					  , st.[MCCL_RETENTION3]
					  , st.[MCCL_RETENTION4]
					  , st.[MCCL_RETENTION5]
					  , st.[MCCL_RETRO_PL]
					  , st.[MCCL_RETRO_ML]
					  , st.[MCCL_PREMIUM_PL]
					  , st.[MCCL_PREMIUM_DO]
					  , st.[MCCL_PREMIUM_EPL]
					  , st.[MCCL_PREMIUM_FIDUCIARY]
					  , st.[BPP_LIMIT1]
					  , st.[BPP_LIMIT2]
					  , st.[BPP_LIMIT3]
					  , st.[BPP_RETENTION1]

				  FROM [AW_SRC].[darwin].[DW_POLICY_MCEO] AS st
 						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.MCEO_SUBID
							AND att_plcy.END_DATE = '12/31/9999'

					WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].DW_POLICY_MCEO y
										WHERE st.MCEO_SUBID = y.MCEO_SUBID
										)
							AND att_plcy.PLCY_NBR IS NOT NULL  ;
  
                             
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
     
