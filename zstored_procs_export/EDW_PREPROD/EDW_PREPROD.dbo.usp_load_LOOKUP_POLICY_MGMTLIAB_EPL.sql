-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_EPL

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MGMTLIAB_EPL Table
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_EPL];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_EPL]
		    (		
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[CURRENT_DATE]
			   ,[CURRENT_FULL_TIME_EMPS]
			   ,[CURRENT_PART_TIME_EMPS]
			   ,[CURRENT_TEMP_SEASONAL_EMPS]
			   ,[CURRENT_LEASED_EMPS]
			   ,[CURRENT_TOTAL_EMPS]
			   ,[CURRENT_CONTRACTOR_EMPS]
			   ,[CURRENT_TERMINATION_EMPS]
			   ,[LATEST_DATE]
			   ,[LATEST_FULL_TIME_EMPS]
			   ,[LATEST_PART_TIME_EMPS]
			   ,[LATEST_TEMP_SEASONAL_EMPS]
			   ,[LATEST_LEASED_EMPS]
			   ,[LATEST_TOTAL_EMPS]
			   ,[LATEST_CONTRACTOR_EMPS]
			   ,[LATEST_TERMINATION_EMPS]
			   ,[PRIOR_DATE]
			   ,[PRIOR_FULL_TIME_EMPS]
			   ,[PRIOR_PART_TIME_EMPS]
			   ,[PRIOR_TEMP_SEASONAL_EMPS]
			   ,[PRIOR_LEASED_EMPS]
			   ,[PRIOR_TOTAL_EMPS]
			   ,[PRIOR_CONTRACTOR_EMPS]
			   ,[PRIOR_TERMINATION_EMPS]
			   ,[PERCENTAGE_UNION_EMPS]
			   ,[NUM_EMPS_SALARY_GREATER_100K]
			   ,[PHYSICAL_OP_OUTSIDE_MAIN_STATE]
			   ,[HR_PROC_HANDLE_COMPLAINTS]
			   ,[HR_PROC_INTERVIEW]
			   ,[HR_PROC_HIRING]
			   ,[HR_PROC_EVALUATION]
			   ,[HR_PROC_DISCIPLINE]
			   ,[HR_PROC_TERMINATION]
			   ,[HR_BACKGROUND_CHECKS]
			   ,[HR_WRITTEN_APPLICATION]
			   ,[HR_AT_WILL_EMPLOYMENT]
			   ,[HR_DISTRIBUTE_HANDBOOKS]
			   ,[HR_EMP_SIGN_HANDBOOK_ACKNOW]
			   ,[LEGAL_CONSULT_ON_DOWNSIZING]
			   ,[HAVE_HR_DEPT]
			   ,[NUM_HR_DEPT]
			   ,[HR_INDIVID_ASSIGNED]
			   ,[HR_INDIVID_HAVE_HR_TRAINING]
			   ,[EMPS_WORK_OUTSIDE_PREMISES]
			   ,[EMPS_WORK_OUTSIDE_PREMISES_PCT]
			   ,[COMPLAINT_RESPONSE_PROCEDURES]
			   ,[EPL_ELABORATE_INDICATOR]
			   ,[EPL_ELABORATE1]
			   ,[EPL_ELABORATE2]
			   ,[EPL_ELABORATE3]
			   ,[EPL_ELABORATE4]
			   ,[EPL_ELABORATE5]
			   ,[EPL_ELABORATE6]
			   ,[EPL_ELABORATE7]
			   ,[EPL_ELABORATE8]
			   ,[EPL_ELABORATE9]
			   ,[HR_LEGAL_REVIEW_PROCEDURES]
			   ,[SUPERVISOR_HARASS_TRAINING]
			   ,[CURRENT_VOLUNTEERS]
			   ,[LATEST_VOLUNTEERS]
			   ,[FACTOR_CLASS_OF_BIZ]
			   ,[FACTOR_COMB_SCHEDULE]
			   ,[FACTOR_UNUSUAL_RISK]
			   ,[FACTOR_UW_INTENSITY]
			)
		SELECT
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[MGMTLIAB_SUBID] AS SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[CURRENT_DATE]
		      , st.[CURRENT_FULL_TIME_EMPS]
		      , st.[CURRENT_PART_TIME_EMPS]
		      , st.[CURRENT_TEMP_SEASONAL_EMPS]
		      , st.[CURRENT_LEASED_EMPS]
		      , st.[CURRENT_TOTAL_EMPS]
		      , st.[CURRENT_CONTRACTOR_EMPS]
		      , st.[CURRENT_TERMINATION_EMPS]
		      , st.[LATEST_DATE]
		      , st.[LATEST_FULL_TIME_EMPS]
		      , st.[LATEST_PART_TIME_EMPS]
		      , st.[LATEST_TEMP_SEASONAL_EMPS]
		      , st.[LATEST_LEASED_EMPS]
		      , st.[LATEST_TOTAL_EMPS]
		      , st.[LATEST_CONTRACTOR_EMPS]
		      , st.[LATEST_TERMINATION_EMPS]
		      , st.[PRIOR_DATE]
		      , st.[PRIOR_FULL_TIME_EMPS]
		      , st.[PRIOR_PART_TIME_EMPS]
		      , st.[PRIOR_TEMP_SEASONAL_EMPS]
		      , st.[PRIOR_LEASED_EMPS]
		      , st.[PRIOR_TOTAL_EMPS]
		      , st.[PRIOR_CONTRACTOR_EMPS]
		      , st.[PRIOR_TERMINATION_EMPS]
		      , st.[PERCENTAGE_UNION_EMPS]
		      , st.[NUM_EMPS_SALARY_GREATER_100K]
		      , st.[PHYSICAL_OP_OUTSIDE_MAIN_STATE]
		      , st.[HR_PROC_HANDLE_COMPLAINTS]
		      , st.[HR_PROC_INTERVIEW]
		      , st.[HR_PROC_HIRING]
		      , st.[HR_PROC_EVALUATION]
		      , st.[HR_PROC_DISCIPLINE]
		      , st.[HR_PROC_TERMINATION]
		      , st.[HR_BACKGROUND_CHECKS]
		      , st.[HR_WRITTEN_APPLICATION]
		      , st.[HR_AT_WILL_EMPLOYMENT]
		      , st.[HR_DISTRIBUTE_HANDBOOKS]
		      , st.[HR_EMP_SIGN_HANDBOOK_ACKNOW]
		      , st.[LEGAL_CONSULT_ON_DOWNSIZING]
		      , st.[HAVE_HR_DEPT]
		      , st.[NUM_HR_DEPT]
		      , st.[HR_INDIVID_ASSIGNED]
		      , st.[HR_INDIVID_HAVE_HR_TRAINING]
		      , st.[EMPS_WORK_OUTSIDE_PREMISES]
		      , st.[EMPS_WORK_OUTSIDE_PREMISES_PCT]
		      , st.[COMPLAINT_RESPONSE_PROCEDURES]
		      , st.[EPL_ELABORATE_INDICATOR]
		      , st.[EPL_ELABORATE1]
		      , st.[EPL_ELABORATE2]
		      , st.[EPL_ELABORATE3]
		      , st.[EPL_ELABORATE4]
		      , st.[EPL_ELABORATE5]
		      , st.[EPL_ELABORATE6]
		      , st.[EPL_ELABORATE7]
		      , st.[EPL_ELABORATE8]
		      , st.[EPL_ELABORATE9]
		      , st.[HR_LEGAL_REVIEW_PROCEDURES]
		      , st.[SUPERVISOR_HARASS_TRAINING]
		      , st.[CURRENT_VOLUNTEERS]
		      , st.[LATEST_VOLUNTEERS]
		      , st.[FACTOR_CLASS_OF_BIZ]
		      , st.[FACTOR_COMB_SCHEDULE]
		      , st.[FACTOR_UNUSUAL_RISK]
		      , st.[FACTOR_UW_INTENSITY]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_EPL] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_EPL] y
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
     
