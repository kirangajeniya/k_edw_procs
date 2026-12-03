-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG_PTL

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG_PTL]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_PTL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG_PTL Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

**		12/20/2016	 Edwin I.	PCT_ASSET_VAL_SEC column added 
**	  01/30/2017  Robert Mc Gonigle  Put SMEPKG_SUBID and POLICY_QUOTE_ID in correct order for INSERT.
**                                   AccuRev #3252. INC0349304, CCB #8117.	      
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
     
			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_PTL];	

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_PTL]
					   ([PLCY_NBR]
					   ,[SUBID]
					   ,[POLICY_QUOTE_ID]
					   ,[TIMESTAMP]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[PLAN_DEF_BENE]
					   ,[PLAN_DEF_CONTR]
					   ,[ASSETS_DEF_BENE]
					   ,[ASSETS_DEF_CONTR]
					   ,[PLAN_PART_DEF_BENE]
					   ,[PLAN_PART_DEF_CONTR]
					   ,[ANY_ALLEGATIONS_YN]
					   ,[ANY_PLANS_YN]
					   ,[PLAN_REVIEWED_YN]
					   ,[PLANS_ASSETS_INVESTED_YN]
					   ,[CURR_FUNDING_ADEQ]
					   ,[PCT_CURR_EMPL]
					   ,[APPLICANT_DELQ_YN]
					   ,[ASSETS_SOLE_SOURCE]
					   ,[SCHED_RATING_TEXT]
					   ,[SCHED_RATING_FCTR]
					   ,[NUMBER_PTL_CLAIMS_TEXT]
					   ,[NUMBER_PTL_CLAIMS_FCTR]
					   ,[PLAN_TYPE_RATE_TEXT]
					   ,[PLAN_TYPE_RATE_FCTR]
					   ,[PCT_ASSET_VAL_TEXT]
					   ,[PCT_ASSET_VAL_FCTR]
					   ,[CURR_FUNDING_ADEQ_PCT_TEXT]
					   ,[CURR_FUNDING_ADEQ_PCT_FCTR]
					   ,[PCT_CURR_EMPL_TEXT]
					   ,[PCT_CURR_EMPL_FCTR]
					   ,[PCT_PLAN_ASSETS_AFFECTED_TEXT]
					   ,[PCT_PLAN_ASSETS_AFFECTED_FCTR]
					   ,[DEFENSE_TYPE_TEXT]
					   ,[DEFENSE_TYPE_FCTR]
					   ,[PTL_LOL]
					   ,[PTL_LOL_RET]
					   ,[COMPLEXITY_OF_RISK]
					   ,[PR_EXPENSE_SUBLMT]
					   ,[PP_LIT_DATE]
					   ,[SHARED_OR_SEPARATE]
					   ,[SHARES_LMT_WITH]
					   ,[CURR_PREM]
					   , PCT_ASSET_VAL_SEC)

					SELECT	
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[SMEPKG_SUBID]
						, st.[POLICY_QUOTE_ID]
						, st.[TIMESTAMP]
						, st.[DRAGON_OBJECT_ID]
						, st.[USER_SESSION_ID]
						, st.[TRANSACTION_ID]
						, st.[PLAN_DEF_BENE]
						, st.[PLAN_DEF_CONTR]
						, st.[ASSETS_DEF_BENE]
						, st.[ASSETS_DEF_CONTR]
						, st.[PLAN_PART_DEF_BENE]
						, st.[PLAN_PART_DEF_CONTR]
						, st.[ANY_ALLEGATIONS_YN]
						, st.[ANY_PLANS_YN]
						, st.[PLAN_REVIEWED_YN]
						, st.[PLANS_ASSETS_INVESTED_YN]
						, st.[CURR_FUNDING_ADEQ]
						, st.[PCT_CURR_EMPL]
						, st.[APPLICANT_DELQ_YN]
						, st.[ASSETS_SOLE_SOURCE]
						, st.[SCHED_RATING_TEXT]
						, st.[SCHED_RATING_FCTR]
						, st.[NUMBER_PTL_CLAIMS_TEXT]
						, st.[NUMBER_PTL_CLAIMS_FCTR]
						, st.[PLAN_TYPE_RATE_TEXT]
						, st.[PLAN_TYPE_RATE_FCTR]
						, st.[PCT_ASSET_VAL_TEXT]
						, st.[PCT_ASSET_VAL_FCTR]
						, st.[CURR_FUNDING_ADEQ_PCT_TEXT]
						, st.[CURR_FUNDING_ADEQ_PCT_FCTR]
						, st.[PCT_CURR_EMPL_TEXT]
						, st.[PCT_CURR_EMPL_FCTR]
						, st.[PCT_PLAN_ASSETS_AFFECTED_TEXT]
						, st.[PCT_PLAN_ASSETS_AFFECTED_FCTR]
						, st.[DEFENSE_TYPE_TEXT]
						, st.[DEFENSE_TYPE_FCTR]
						, st.[PTL_LOL]
						, st.[PTL_LOL_RET]
						, st.[COMPLEXITY_OF_RISK]
						, st.[PR_EXPENSE_SUBLMT]
						, st.[PP_LIT_DATE]
						, st.[SHARED_OR_SEPARATE]
						, st.[SHARES_LMT_WITH]
						, st.[CURR_PREM]
						, st.PCT_ASSET_VAL_SEC

					FROM [AW_SRC].[darwin].[DW_RATING_SMEPKG_PTL] AS st
  						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
								ON att_plcy.DR_SUBMISSIONID = st.SMEPKG_SUBID
								AND att_plcy.END_DATE = '12/31/9999'
		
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

