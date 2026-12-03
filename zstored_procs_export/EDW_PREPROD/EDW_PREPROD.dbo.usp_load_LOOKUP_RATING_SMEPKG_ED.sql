-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG_ED

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG_ED]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_ED
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG_ED Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_ED];			

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_ED]
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[POLICY_QUOTE_ID]
				   ,[TIMESTAMP]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TOT_NUM_LOC]
				   ,[EMPL_LOSS_YN]
				   ,[APP_EMPL_THEFT]
				   ,[APP_CRIME]
				   ,[COUNTRY]
				   ,[STATE]
				   ,[NUMBER_LOC]
				   ,[NUMBER_EMPL_US]
				   ,[NUMBER_EMPL_CDA]
				   ,[NUMBER_EMPL_FOREIGN]
				   ,[APP_CASH_EXPOS_YN]
				   ,[APP_VALUABLES_YN]
				   ,[EMPL_CREDIT_CARDS_YN]
				   ,[APP_CLIENT_FUND_ACCESS_YN]
				   ,[APPL_PHYS_SIGNATURE_YN]
				   ,[APP_CHECKS_TWO_SIG_YN]
				   ,[APP_CHECKS_OWNER_SIG_YN]
				   ,[BLANK_CHECK_INVENTORIED_YN]
				   ,[CHECK_APP_INVOICES_YN]
				   ,[NO_SINGLE_CONTROL_YN]
				   ,[ACCTS_RECONCILED_MTHLY_YN]
				   ,[RECONCILER_LMTD_DEP_WD_YN]
				   ,[RECONCILER_LMTD_SIG_CHKS_YN]
				   ,[SECOND_REVIEWER_YN]
				   ,[INVENTORY_ACCTS_QTRLY_YN]
				   ,[CPA_LTR_MGMT_YN]
				   ,[CPA_RECOMMEND_PROCDR_YN]
				   ,[BG_CHECKS_YN]
				   ,[BG_CHECKS_CRIMINAL_YN]
				   ,[BG_CHECKS_PRIOR_EMPLYMT_YN]
				   ,[BG_CHECKS_CRED_HIST_YN]
				   ,[BG_CHECKS_REFERENCES_YN]
				   ,[BG_CHECKS_DRUG_TESTING_YN]
				   ,[BG_CHECKS_VENDOR_YN]
				   ,[MID_EMPLYMT_SCREEN_YN]
				   ,[EMPL_ACCESS_CARDS_YN]
				   ,[EMPL_CC_CANCELLED_TERM_YN]
				   ,[EMPL_ANTI_FRAUD_PLCY_YRLY_YN]
				   ,[EMPL_GUIDELINES_YN]
				   ,[EMPL_COI_YRLY_YN]
				   ,[VENDOR_LIST_UPDATED_YN]
				   ,[VENDOR_PLCY_GIFTS_YN]
				   ,[DAILY_AVG_WIRE_XFERS_YN]
				   ,[DAILY_AVG_WIRE_XFER_AMT]
				   ,[MAX_AMT_WIRE_XFER_PER_DAY]
				   ,[WIRE_XFER_APPROVAL]
				   ,[EMPL_OTH_AUTH_WIRE_XFER]
				   ,[HARD_COPY_CONF_WIRE_XFER]
				   ,[COMPUTER_PW_60DAYS]
				   ,[THIRD_PARTY_ACCESS]
				   ,[ALL_ENTITIES_APP_CONTROLLED]
				   ,[JOINT_VENTURE_INFO_INCL]
				   ,[SCHED_RATING_TEXT]
				   ,[SCHED_RATING_FCTR]
				   ,[NUMBER_ED_CLAIMS_TEXT]
				   ,[NUMBER_ED_CLAIMS_FCTR]
				   ,[PCT_FOREIGN_EMPL_TEXT]
				   ,[PCT_FOREIGN_EMPL_FCTR]
				   ,[PCT_NON_FTE_TEXT]
				   ,[PCT_NON_FTE_FCTR]
				   ,[PCT_TURNOVER_TEXT]
				   ,[PCT_TURNOVER_FCTR]
				   ,[PRECIOUS_METALS_TEXT]
				   ,[PRECIOUS_METALS_FCTR]
				   ,[CPA_RECOMM_IMP_TEXT]
				   ,[CPA_RECOMM_IMP_FCTR]
				   ,[INVENTORY_COUNTED_TEXT]
				   ,[INVENTORY_COUNTED_FCTR]
				   ,[SIGN_CHECKS_TEXT]
				   ,[SIGN_CHECKS_FCTR]
				   ,[TOT_SCREENINGS_TEXT]
				   ,[TOT_SCREENINGS_FCTR]
				   ,[DUAL_CONTROL_TEXT]
				   ,[DUAL_CONTROL_FCTR]
				   ,[DUAL_APPROVAL_TEXT]
				   ,[DUAL_APPROVAL_FCTR]
				   ,[EMPL_THEFT_TEXT]
				   ,[EMPL_THEFT_FCTR]
				   ,[ED_LOL]
				   ,[ED_LOL_RET]
				   ,[FRAUD_INVESTGN_COST_SUBLMT]
				   ,[PR_EXPENSE_SUBLMT]
				   ,[SINGLE_LOSS_LIAB_AMT]
				   ,[DEDUCTIBLE_EA_LOSS]
				   ,[CURR_PREM])

				SELECT 
					att_plcy.PLCY_NBR as PLCY_NBR
					,[SMEPKG_SUBID] AS SUBID
					,[POLICY_QUOTE_ID]
					,[TIMESTAMP]
					,[DRAGON_OBJECT_ID]
					,[USER_SESSION_ID]
					,[TRANSACTION_ID]
					,[TOT_NUM_LOC]
					,[EMPL_LOSS_YN]
					,[APP_EMPL_THEFT]
					,[APP_CRIME]
					,[COUNTRY]
					,[STATE]
					,[NUMBER_LOC]
					,[NUMBER_EMPL_US]
					,[NUMBER_EMPL_CDA]
					,[NUMBER_EMPL_FOREIGN]
					,[APP_CASH_EXPOS_YN]
					,[APP_VALUABLES_YN]
					,[EMPL_CREDIT_CARDS_YN]
					,[APP_CLIENT_FUND_ACCESS_YN]
					,[APPL_PHYS_SIGNATURE_YN]
					,[APP_CHECKS_TWO_SIG_YN]
					,[APP_CHECKS_OWNER_SIG_YN]
					,[BLANK_CHECK_INVENTORIED_YN]
					,[CHECK_APP_INVOICES_YN]
					,[NO_SINGLE_CONTROL_YN]
					,[ACCTS_RECONCILED_MTHLY_YN]
					,[RECONCILER_LMTD_DEP_WD_YN]
					,[RECONCILER_LMTD_SIG_CHKS_YN]
					,[SECOND_REVIEWER_YN]
					,[INVENTORY_ACCTS_QTRLY_YN]
					,[CPA_LTR_MGMT_YN]
					,[CPA_RECOMMEND_PROCDR_YN]
					,[BG_CHECKS_YN]
					,[BG_CHECKS_CRIMINAL_YN]
					,[BG_CHECKS_PRIOR_EMPLYMT_YN]
					,[BG_CHECKS_CRED_HIST_YN]
					,[BG_CHECKS_REFERENCES_YN]
					,[BG_CHECKS_DRUG_TESTING_YN]
					,[BG_CHECKS_VENDOR_YN]
					,[MID_EMPLYMT_SCREEN_YN]
					,[EMPL_ACCESS_CARDS_YN]
					,[EMPL_CC_CANCELLED_TERM_YN]
					,[EMPL_ANTI_FRAUD_PLCY_YRLY_YN]
					,[EMPL_GUIDELINES_YN]
					,[EMPL_COI_YRLY_YN]
					,[VENDOR_LIST_UPDATED_YN]
					,[VENDOR_PLCY_GIFTS_YN]
					,[DAILY_AVG_WIRE_XFERS_YN]
					,[DAILY_AVG_WIRE_XFER_AMT]
					,[MAX_AMT_WIRE_XFER_PER_DAY]
					,[WIRE_XFER_APPROVAL]
					,[EMPL_OTH_AUTH_WIRE_XFER]
					,[HARD_COPY_CONF_WIRE_XFER]
					,[COMPUTER_PW_60DAYS]
					,[THIRD_PARTY_ACCESS]
					,[ALL_ENTITIES_APP_CONTROLLED]
					,[JOINT_VENTURE_INFO_INCL]
					,[SCHED_RATING_TEXT]
					,[SCHED_RATING_FCTR]
					,[NUMBER_ED_CLAIMS_TEXT]
					,[NUMBER_ED_CLAIMS_FCTR]
					,[PCT_FOREIGN_EMPL_TEXT]
					,[PCT_FOREIGN_EMPL_FCTR]
					,[PCT_NON_FTE_TEXT]
					,[PCT_NON_FTE_FCTR]
					,[PCT_TURNOVER_TEXT]
					,[PCT_TURNOVER_FCTR]
					,[PRECIOUS_METALS_TEXT]
					,[PRECIOUS_METALS_FCTR]
					,[CPA_RECOMM_IMP_TEXT]
					,[CPA_RECOMM_IMP_FCTR]
					,[INVENTORY_COUNTED_TEXT]
					,[INVENTORY_COUNTED_FCTR]
					,[SIGN_CHECKS_TEXT]
					,[SIGN_CHECKS_FCTR]
					,[TOT_SCREENINGS_TEXT]
					,[TOT_SCREENINGS_FCTR]
					,[DUAL_CONTROL_TEXT]
					,[DUAL_CONTROL_FCTR]
					,[DUAL_APPROVAL_TEXT]
					,[DUAL_APPROVAL_FCTR]
					,[EMPL_THEFT_TEXT]
					,[EMPL_THEFT_FCTR]
					,[ED_LOL]
					,[ED_LOL_RET]
					,[FRAUD_INVESTGN_COST_SUBLMT]
					,[PR_EXPENSE_SUBLMT]
					,[SINGLE_LOSS_LIAB_AMT]
					,[DEDUCTIBLE_EA_LOSS]
					,[CURR_PREM]

				FROM  [AW_SRC].[darwin].[DW_RATING_SMEPKG_ED] AS st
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

