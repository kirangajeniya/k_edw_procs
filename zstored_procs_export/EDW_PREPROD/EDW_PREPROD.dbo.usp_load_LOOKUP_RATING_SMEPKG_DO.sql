-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG_DO

  
  
--EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_RATING_SMEPKG_DO]
    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG_DO]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_DO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG_DO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
**	  01/30/2017  Robert Mc Gonigle  Updated DO_LIAB_RET to have dollar value of zero for enum = 1.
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_DO];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_DO]
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[POLICY_QUOTE_ID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[TOT_COM_SHARES_OUTSTANDING]
				   ,[TOT_COM_SHAREHOLDERS]
				   ,[TOT_SHARES_HELD_DO]
				   ,[PCT_OWNERSHIP_UNITS_DO]
				   ,[SH_GT_5PCT_SHARES_YN]
				   ,[PRIV_PLACMT_NEXT12_YN]
				   ,[PRIV_PLACMT_DATE]
				   ,[PRIV_PLACMT_FUNDING_AMT]
				   ,[BOARD_CHANGES_PAST_YR_YN]
				   ,[PARENT_ORG_YN]
				   ,[FOR_PROFIT_VENTURE_YN]
				   ,[DO_INFO_COMMENTS]
				   ,[SCHED_RATING_TEXT]
				   ,[SCHED_RATING_FCTR]
				   ,[NUMBER_DO_CLAIMS_TEXT]
				   ,[NUMBER_DO_CLAIMS_FCTR]
				   ,[PRIV_PLACMTS_TEXT]
				   ,[PRIV_PLACMTS_FCTR]
				   ,[NUMBER_COMM_SH_TEXT]
				   ,[NUMBER_COMM_SH_FCTR]
				   ,[PCT_SHARES_OWNED_DO_TEXT]
				   ,[PCT_SHARES_OWNED_DO_FCTR]
				   ,[CHANGES_BOD_TEXT]
				   ,[CHANGES_BOD_NEXT12_TEXT]
				   ,[CHANGES_BOD_NEXT12_FCTR]
				   ,[CHANGES_BOD_PAST12_TEXT]
				   ,[CHANGES_BOD_PAST12_FCTR]
				   ,[CHANGES_BOD_PAST13_18_TEXT]
				   ,[CHANGES_BOD_PAST13_18_FCTR]
				   ,[CHANGES_BOD_MINMAX_FCTR]
				   ,[DEFENSE_TYPE_FCTR]
				   ,[DO_LIAB_LMT]
				   ,[DO_LIAB_RET]
				   ,[DERIV_CLAIMS_SUBLMT]
				   ,[DERIV_CLAIMS_SUBLMT_RET]
				   ,[POLL_DEF_COSTS_SUBLMT]
				   ,[POLL_DEF_COSTS_SUBLMT_RET]
				   ,[ADDL_DEF_COSTS_SUBLMT]
				   ,[ADDL_DEF_COSTS_SUBLMT_RET]
				   ,[SH_CLAIMS_POLL_SUBLMT]
				   ,[SH_CLAIMS_POLL_SUBLMT_RET]
				   ,[BAIL_COSTS_SUBLMT]
				   ,[BAIL_COSTS_SUBLMT_RET]
				   ,[INVESTGN_COSTS_SUBLMT]
				   ,[INVESTGN_COSTS_SUBLMT_RET]
				   ,[EXTRADTN_COSTS_SUBLMT]
				   ,[EXTRADTN_COSTS_SUBLMT_RET]
				   ,[CIVIL_FINES_SUBLMT]
				   ,[CIVIL_FINES_SUBLMT_RET]
				   ,[EMERG_COSTS_SUBLMT]
				   ,[EMERG_COSTS_SUBLMT_RET]
				   ,[PR_EXPENSE_SUBLMT]
				   ,[PR_EXPENSE_SUBLMT_RET]
				   ,[COMPLEXITY_OF_RISK]
				   ,[PP_LIT_DATE]
				   ,[SHARED_OR_SEPARATE]
				   ,[SHARE_PUN_EPL]
				   ,[SHARES_LMT_WITH]
				   ,[CURR_PREM])
		 SELECT 
 			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[SMEPKG_SUBID] AS SUBID
			, st.[POLICY_QUOTE_ID]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[TOT_COM_SHARES_OUTSTANDING]
			, st.[TOT_COM_SHAREHOLDERS]
			, st.[TOT_SHARES_HELD_DO]
			, st.[PCT_OWNERSHIP_UNITS_DO]
			, st.[SH_GT_5PCT_SHARES_YN]
			, st.[PRIV_PLACMT_NEXT12_YN]
			, st.[PRIV_PLACMT_DATE]
			, st.[PRIV_PLACMT_FUNDING_AMT]
			, st.[BOARD_CHANGES_PAST_YR_YN]
			, st.[PARENT_ORG_YN]
			, st.[FOR_PROFIT_VENTURE_YN]
			, st.[DO_INFO_COMMENTS]
			, st.[SCHED_RATING_TEXT]
			, st.[SCHED_RATING_FCTR]
			, st.[NUMBER_DO_CLAIMS_TEXT]
			, st.[NUMBER_DO_CLAIMS_FCTR]
			, st.[PRIV_PLACMTS_TEXT]
			, st.[PRIV_PLACMTS_FCTR]
			, st.[NUMBER_COMM_SH_TEXT]
			, st.[NUMBER_COMM_SH_FCTR]
			, st.[PCT_SHARES_OWNED_DO_TEXT]
			, st.[PCT_SHARES_OWNED_DO_FCTR]
			, st.[CHANGES_BOD_TEXT]
			, st.[CHANGES_BOD_NEXT12_TEXT]
			, st.[CHANGES_BOD_NEXT12_FCTR]
			, st.[CHANGES_BOD_PAST12_TEXT]
			, st.[CHANGES_BOD_PAST12_FCTR]
			, st.[CHANGES_BOD_PAST13_18_TEXT]
			, st.[CHANGES_BOD_PAST13_18_FCTR]
			, st.[CHANGES_BOD_MINMAX_FCTR]
			, st.[DEFENSE_TYPE_FCTR]
			, st.[DO_LIAB_LMT]
			--we are getting an enum key value from a dropdown list here, and the enum key '1' equals 0$
			, CASE WHEN st.[DO_LIAB_RET] = 1 THEN 0 ELSE st.[DO_LIAB_RET] END AS DO_LIAB_RET
			, st.[DERIV_CLAIMS_SUBLMT]
			, st.[DERIV_CLAIMS_SUBLMT_RET]
			, st.[POLL_DEF_COSTS_SUBLMT]
			, st.[POLL_DEF_COSTS_SUBLMT_RET]
			, st.[ADDL_DEF_COSTS_SUBLMT]
			, st.[ADDL_DEF_COSTS_SUBLMT_RET]
			, st.[SH_CLAIMS_POLL_SUBLMT]
			, st.[SH_CLAIMS_POLL_SUBLMT_RET]
			, st.[BAIL_COSTS_SUBLMT]
			, st.[BAIL_COSTS_SUBLMT_RET]
			, st.[INVESTGN_COSTS_SUBLMT]
			, st.[INVESTGN_COSTS_SUBLMT_RET]
			, st.[EXTRADTN_COSTS_SUBLMT]
			, st.[EXTRADTN_COSTS_SUBLMT_RET]
			, st.[CIVIL_FINES_SUBLMT]
			, st.[CIVIL_FINES_SUBLMT_RET]
			, st.[EMERG_COSTS_SUBLMT]
			, st.[EMERG_COSTS_SUBLMT_RET]
			, st.[PR_EXPENSE_SUBLMT]
			, st.[PR_EXPENSE_SUBLMT_RET]
			, st.[COMPLEXITY_OF_RISK]
			, st.[PP_LIT_DATE]
			, st.[SHARED_OR_SEPARATE]
			, st.[SHARE_PUN_EPL]
			, st.[SHARES_LMT_WITH]
			, st.[CURR_PREM]

		FROM [AW_SRC].[darwin].[DW_RATING_SMEPKG_DO] AS st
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
     
