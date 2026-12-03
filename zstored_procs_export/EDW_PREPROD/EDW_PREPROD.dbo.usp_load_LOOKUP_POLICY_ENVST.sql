-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ENVST

     
     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ENVST
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_ENVST
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_ENVST Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/14/2017	Carlos G		Initial version.  
**									Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**									Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
      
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ENVST];
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ENVST]
		     (
				[PLCY_NBR]
				, [DRAGON_OBJECT_ID]
				, [USER_SESSION_ID]
				, [TRANSACTION_ID]
				, [TIMESTAMP]
				, [PRODUCT_ID]
				, [SUBID]
				, [PROGRAM]
				, [POLICY_TYPE]
				, [UST_SUPP_YN]
				, [AST_SUPP_YN]
				, [EACH_INC_LMT]
				, [POL_AGG_LMT]
				, [CLAIM_LMT_EXP]
				, [DEDUCTIBLE]
				, [EXISTS_INSUR_CO]
				, [EXISTS_EACH_INC_LMT]
				, [EXISTS_POL_AGG_LMT]
				, [EXISTS_AGG_DEF_LMT]
				, [EXISTS_DEDUCTIBLE]
				, [EXISTS_NO_ASTS]
				, [EXISTS_NO_USTS]
				, [EXISTS_PREMIUM_AMOUNT]
				, [AST_POLICY_AMOUNT]
				, [UST_POLICY_AMOUNT]
				, [PREMIUM_OVERRIDE_YN]
				, [PREMIUM_ANNUAL]
				, [PREMIUM_MULTI_YR]
				, [PREMIUM_ERP]
				, [TRIA_AMOUNT]
				, [PREMIUM_AMOUNT]
				, [POLICY_COMM_PER]
			)
		SELECT 
				att_plcy.[PLCY_NBR] as PLCY_NBR
				, st.[DRAGON_OBJECT_ID]
				, st.[USER_SESSION_ID]
				, st.[TRANSACTION_ID]
				, st.[TIMESTAMP]
				, st.[PRODUCT_ID]
				, st.[SUBID]
				, st.[PROGRAM]
				, st.[POLICY_TYPE]
				, st.[UST_SUPP_YN]
				, st.[AST_SUPP_YN]
				, st.[EACH_INC_LMT]
				, st.[POL_AGG_LMT]
				, st.[CLAIM_LMT_EXP]
				, st.[DEDUCTIBLE]
				, st.[EXISTS_INSUR_CO]
				, st.[EXISTS_EACH_INC_LMT]
				, st.[EXISTS_POL_AGG_LMT]
				, st.[EXISTS_AGG_DEF_LMT]
				, st.[EXISTS_DEDUCTIBLE]
				, st.[EXISTS_NO_ASTS]
				, st.[EXISTS_NO_USTS]
				, st.[EXISTS_PREMIUM_AMOUNT]
				, st.[AST_POLICY_AMOUNT]
				, st.[UST_POLICY_AMOUNT]
				, st.[PREMIUM_OVERRIDE_YN]
				, st.[PREMIUM_ANNUAL]
				, st.[PREMIUM_MULTI_YR]
				, st.[PREMIUM_ERP]
				, st.[TRIA_AMOUNT]
				, st.[PREMIUM_AMOUNT]
				, st.[POLICY_COMM_PER]

		  FROM [AW_SRC].[darwin].[DW_POLICY_ENVST] as st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SUBID
					AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
											FROM  [AW_SRC].[darwin].[DW_POLICY_ENVST] y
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
     
