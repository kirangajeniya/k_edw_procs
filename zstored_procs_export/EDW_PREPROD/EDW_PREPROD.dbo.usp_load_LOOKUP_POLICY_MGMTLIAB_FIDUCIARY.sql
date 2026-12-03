-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_FIDUCIARY

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FIDUCIARY
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FIDUCIARY
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MGMTLIAB_FIDUCIARY Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	 Edwin I		 Initial version.  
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_FIDUCIARY]; 
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_FIDUCIARY]
		   (		
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[TOTAL_PLAN_ASSET_VALUE]
			   ,[SECURITIES_ISSUED]
			   ,[REDUCTION_BENEFITS_PAST_24]
			   ,[REDUCTIONS_BENEFITS_NEXT_12]
			   ,[DELINQUENT_PLAN_CONTRIBUTIONS]
			   ,[EACH_PLAN_CONFORM_TO_ERISA]
			   ,[EACH_PLAN_REVIEWED_VIOLATIONS]
			   ,[PRO_INVESTMENT_ADVISORS]
			   ,[INVEST_ADV_DISC_CONTROL]
			   ,[DISC_CONTROL_REVIEW_DATE]
			   ,[PRO_LEGAL_COUNSEL]
			   ,[PRO_ACTUARIES]
			   ,[CB_CONVERTED_FROM_DB]
			   ,[ALLEGATIONS_AGAINST_APPLICANT]
			   ,[EVENTS_REPORTABLE_TO_PBGC]
			   ,[PLAN_ASSETS_SOLE_FUND_SOURCE]
			   ,[FIDUCIARY_ELABORATE_INDICATOR]
			   ,[FIDUCIARY_ELABORATE1]
			   ,[FIDUCIARY_ELABORATE2]
			   ,[FIDUCIARY_ELABORATE3]
			   ,[FIDUCIARY_ELABORATE4]
			   ,[FIDUCIARY_ELABORATE5]
			   ,[FIDUCIARY_ELABORATE6]
			   ,[FIDUCIARY_ELABORATE7]
			   ,[FIDUCIARY_ELABORATE8]
			   ,[PLAN_PARTICIPANTS]
			   ,[FIDUCIARY_ELABORATE9]
			   ,[DISC_CONTROL_REVIEW_DATE_LIST]
			   ,[FACTOR_CLASS_OF_BIZ]
			   ,[FACTOR_COMB_SCHEDULE]
			   ,[FACTOR_UNUSUAL_RISK]
			   ,[FACTOR_UW_INTENSITY]
			)

		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			  , st.[MGMTLIAB_SUBID] as SUBID
			  , st.[DRAGON_OBJECT_ID]
			  , st.[USER_SESSION_ID]
			  , st.[TRANSACTION_ID]
			  , st.[TIMESTAMP]
			  , st.[TOTAL_PLAN_ASSET_VALUE]
			  , st.[SECURITIES_ISSUED]
			  , st.[REDUCTION_BENEFITS_PAST_24]
			  , st.[REDUCTIONS_BENEFITS_NEXT_12]
			  , st.[DELINQUENT_PLAN_CONTRIBUTIONS]
			  , st.[EACH_PLAN_CONFORM_TO_ERISA]
			  , st.[EACH_PLAN_REVIEWED_VIOLATIONS]
			  , st.[PRO_INVESTMENT_ADVISORS]
			  , st.[INVEST_ADV_DISC_CONTROL]
			  , st.[DISC_CONTROL_REVIEW_DATE]
			  , st.[PRO_LEGAL_COUNSEL]
			  , st.[PRO_ACTUARIES]
			  , st.[CB_CONVERTED_FROM_DB]
			  , st.[ALLEGATIONS_AGAINST_APPLICANT]
			  , st.[EVENTS_REPORTABLE_TO_PBGC]
			  , st.[PLAN_ASSETS_SOLE_FUND_SOURCE]
			  , st.[FIDUCIARY_ELABORATE_INDICATOR]
			  , st.[FIDUCIARY_ELABORATE1]
			  , st.[FIDUCIARY_ELABORATE2]
			  , st.[FIDUCIARY_ELABORATE3]
			  , st.[FIDUCIARY_ELABORATE4]
			  , st.[FIDUCIARY_ELABORATE5]
			  , st.[FIDUCIARY_ELABORATE6]
			  , st.[FIDUCIARY_ELABORATE7]
			  , st.[FIDUCIARY_ELABORATE8]
			  , st.[PLAN_PARTICIPANTS]
			  , st.[FIDUCIARY_ELABORATE9]
			  , st.[DISC_CONTROL_REVIEW_DATE_LIST]
			  , st.[FACTOR_CLASS_OF_BIZ]
			  , st.[FACTOR_COMB_SCHEDULE]
			  , st.[FACTOR_UNUSUAL_RISK]
			  , st.[FACTOR_UW_INTENSITY]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_FIDUCIARY] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_FIDUCIARY] y
							WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID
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
     
