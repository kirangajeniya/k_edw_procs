-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG_EPL


--EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_RATING_SMEPKG_EPL]

CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG_EPL]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_EPL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG_EPL Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

**		12/20/2016	 Edwin	I.	All CA_empl_ (5) columns removed & TOT_VOLUNTEERS column added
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
     
			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_EPL];           	
			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_EPL]
					   ([PLCY_NBR]
					   ,[SUBID]
					   ,[POLICY_QUOTE_ID]
					   ,[TIMESTAMP]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[ALL_EMPL_TYPE]
					   ,[ALL_EMPL_FT]
					   ,[ALL_EMPL_PT]
					   ,[ALL_EMPL_IND_CONT]
					   ,[ALL_EMPL_TOT]
					   ,[PROCDR_HIRING_YN]
					   ,[PROCDR_EMPL_COMPLAINTS_YN]
					   ,[PROCDR_EMPL_AT_WILL_YN]
					   ,[PROCDR_SEXUAL_HARRASS_YN]
					   ,[PROCDR_DISCRIM_YN]
					   ,[PROCDR_WORK_HARRASS_YN]
					   ,[PROCDR_PROG_DISC_YN]
					   ,[PROCDR_EMPL_TERM_YN]
					   ,[PROCDR_EMPL_EVAL_YN]
					   ,[PROCDR_NEWEMPL_ORIENT_YN]
					   ,[PROCDR_DISABLED_YN]
					   ,[DISTRIB_PROCDRS_YN]
					   ,[FT_HR_MGR_YN]
					   ,[EMPL_DISC_HARR_PAST24_YN]
					   ,[STRUCTRD_LAYOFFS_PAST24_YN]
					   ,[SCHED_RATING_TEXT]
					   ,[SCHED_RATING_FCTR]
					   ,[NUMBER_EPL_CLAIMS_TEXT]
					   ,[NUMBER_EPL_CLAIMS_FCTR]
					   ,[DEFENSE_TYPE_FCTR]
					   ,[EPL_LOL]
					   ,[EPL_LOL_RET]
					   ,[EMERG_COST_SUBLMT]
					   ,[COMPLEXITY_OF_RISK]
					   ,[PP_LIT_DATE]
					   ,[SHARED_OR_SEPARATE]
					   ,[SHARES_LMT_WITH]
					   ,[CURR_PREM]
					   ,[TOT_VOLUNTEERS]
					   )
					SELECT 
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[SMEPKG_SUBID]
						, st.[POLICY_QUOTE_ID]
						, st.[TIMESTAMP]
						, st.[DRAGON_OBJECT_ID]
						, st.[USER_SESSION_ID]
						, st.[TRANSACTION_ID]
						, st.[ALL_EMPL_TYPE]
						, st.[ALL_EMPL_FT]
						, st.[ALL_EMPL_PT]
						, st.[ALL_EMPL_IND_CONT]
						, st.[ALL_EMPL_TOT]
						, st.[PROCDR_HIRING_YN]
						, st.[PROCDR_EMPL_COMPLAINTS_YN]
						, st.[PROCDR_EMPL_AT_WILL_YN]
						, st.[PROCDR_SEXUAL_HARRASS_YN]
						, st.[PROCDR_DISCRIM_YN]
						, st.[PROCDR_WORK_HARRASS_YN]
						, st.[PROCDR_PROG_DISC_YN]
						, st.[PROCDR_EMPL_TERM_YN]
						, st.[PROCDR_EMPL_EVAL_YN]
						, st.[PROCDR_NEWEMPL_ORIENT_YN]
						, st.[PROCDR_DISABLED_YN]
						, st.[DISTRIB_PROCDRS_YN]
						, st.[FT_HR_MGR_YN]
						, st.[EMPL_DISC_HARR_PAST24_YN]
						, st.[STRUCTRD_LAYOFFS_PAST24_YN]
						, st.[SCHED_RATING_TEXT]
						, st.[SCHED_RATING_FCTR]
						, st.[NUMBER_EPL_CLAIMS_TEXT]
						, st.[NUMBER_EPL_CLAIMS_FCTR]
						, st.[DEFENSE_TYPE_FCTR]
						, st.[EPL_LOL]
						, st.[EPL_LOL_RET]
						, st.[EMERG_COST_SUBLMT]
						, st.[COMPLEXITY_OF_RISK]
						, st.[PP_LIT_DATE]
						, st.[SHARED_OR_SEPARATE]
						, st.[SHARES_LMT_WITH]
						, st.[CURR_PREM]
						, st.[TOT_VOLUNTEERS]

					  FROM [AW_SRC].[darwin].[DW_RATING_SMEPKG_EPL] AS st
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

