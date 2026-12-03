-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_EPL_FACTOR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL_FACTOR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_EPL_FACTOR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_EPL_FACTOR Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/21/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_EPL_FACTOR];	

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_EPL_FACTOR]
		      (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[EPL_AT_WILL_EMP_FACTOR]
			   ,[EPL_AT_WILL_EMP_FACTOR_MAX]
			   ,[EPL_AT_WILL_EMP_FACTOR_MIN]
			   ,[EPL_BACKGRND_CHKS_FACTOR]
			   ,[EPL_BACKGRND_CHKS_FACTOR_MAX]
			   ,[EPL_BACKGRND_CHKS_FACTOR_MIN]
			   ,[EPL_CLAIMS_CONVERSION_FACTOR]
			   ,[EPL_CLAIMS_FACTOR]
			   ,[EPL_CLAIMS_FACTOR_MAX]
			   ,[EPL_CLAIMS_FACTOR_MIN]
			   ,[EPL_CLASS_BUSINESS_FACTOR]
			   ,[EPL_CLASS_BUSINESS_FACTOR_MAX]
			   ,[EPL_CLASS_BUSINESS_FACTOR_MIN]
			   ,[EPL_COMPLAINTS_FACTOR]
			   ,[EPL_COMPLAINTS_FACTOR_MAX]
			   ,[EPL_COMPLAINTS_FACTOR_MIN]
			   ,[EPL_DISCIPLINE_TERM_FACTOR]
			   ,[EPL_DISCIPLINE_TERM_FACTOR_MAX]
			   ,[EPL_DISCIPLINE_TERM_FACTOR_MIN]
			   ,[EPL_EMP_HANDBOOK_FACTOR]
			   ,[EPL_EMP_HANDBOOK_FACTOR_MAX]
			   ,[EPL_EMP_HANDBOOK_FACTOR_MIN]
			   ,[EPL_EVALUATION_FACTOR]
			   ,[EPL_EVALUATION_FACTOR_MAX]
			   ,[EPL_EVALUATION_FACTOR_MIN]
			   ,[EPL_HARASS_TRAIN_FACTOR]
			   ,[EPL_HARASS_TRAIN_FACTOR_MAX]
			   ,[EPL_HARASS_TRAIN_FACTOR_MIN]
			   ,[EPL_HR_DEPARTMENT_FACTOR]
			   ,[EPL_HR_DEPARTMENT_FACTOR_MAX]
			   ,[EPL_HR_DEPARTMENT_FACTOR_MIN]
			   ,[EPL_HR_TRAINING_FACTOR]
			   ,[EPL_HR_TRAINING_FACTOR_MAX]
			   ,[EPL_HR_TRAINING_FACTOR_MIN]
			   ,[EPL_INTERVIEW_HIRE_FACTOR]
			   ,[EPL_INTERVIEW_HIRE_FACTOR_MAX]
			   ,[EPL_INTERVIEW_HIRE_FACTOR_MIN]
			   ,[EPL_LEGAL_COUNSEL_FACTOR]
			   ,[EPL_LEGAL_COUNSEL_FACTOR_MAX]
			   ,[EPL_LEGAL_COUNSEL_FACTOR_MIN]
			   ,[EPL_MANAGE_HR_FACTOR]
			   ,[EPL_MANAGE_HR_FACTOR_MAX]
			   ,[EPL_MANAGE_HR_FACTOR_MIN]
			   ,[EPL_NTEE_ELIGIBILE_FACTOR]
			   ,[EPL_NTEE_ELIGIBILE_FACTOR_MAX]
			   ,[EPL_NTEE_ELIGIBILE_FACTOR_MIN]
			   ,[EPL_PRACTICES_CONV_FACTOR]
			   ,[EPL_SEVERITY_STATES_FACTOR]
			   ,[EPL_SEVERITY_STATES_FACTOR_MAX]
			   ,[EPL_SEVERITY_STATES_FACTOR_MIN]
			   ,[EPL_SIGNED_HANDBOOK_FACTOR]
			   ,[EPL_SIGNED_HANDBOOK_FACTOR_MAX]
			   ,[EPL_SIGNED_HANDBOOK_FACTOR_MIN]
			   ,[EPL_UNUSUAL_RISK_FACTOR]
			   ,[EPL_UNUSUAL_RISK_FACTOR_MAX]
			   ,[EPL_UNUSUAL_RISK_FACTOR_MIN]
			   ,[EPL_UW_INTENSITY_FACTOR]
			   ,[EPL_UW_INTENSITY_FACTOR_MAX]
			   ,[EPL_UW_INTENSITY_FACTOR_MIN]
			   ,[EPL_WRITTEN_APP_FACTOR]
			   ,[EPL_WRITTEN_APP_FACTOR_MAX]
			   ,[EPL_WRITTEN_APP_FACTOR_MIN]
			   ,[NAICS_EPL_CODE_FACTOR]
			   ,[NAICS_EPL_CODE_FACTOR_MAX]
			   ,[NAICS_EPL_CODE_FACTOR_MIN]
			   ,[NAICS_TP_CODE_FACTOR]
			   ,[NAICS_TP_CODE_FACTOR_MAX]
			   ,[NAICS_TP_CODE_FACTOR_MIN]
			   ,[TP_NTEE_ELIGIBILE_FACTOR]
			   ,[TP_NTEE_ELIGIBILE_FACTOR_MAX]
			   ,[TP_NTEE_ELIGIBILE_FACTOR_MIN]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[MGMTLIAB_SUBID] as SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[EPL_AT_WILL_EMP_FACTOR]
		      , st.[EPL_AT_WILL_EMP_FACTOR_MAX]
		      , st.[EPL_AT_WILL_EMP_FACTOR_MIN]
		      , st.[EPL_BACKGRND_CHKS_FACTOR]
		      , st.[EPL_BACKGRND_CHKS_FACTOR_MAX]
		      , st.[EPL_BACKGRND_CHKS_FACTOR_MIN]
		      , st.[EPL_CLAIMS_CONVERSION_FACTOR]
		      , st.[EPL_CLAIMS_FACTOR]
		      , st.[EPL_CLAIMS_FACTOR_MAX]
		      , st.[EPL_CLAIMS_FACTOR_MIN]
		      , st.[EPL_CLASS_BUSINESS_FACTOR]
		      , st.[EPL_CLASS_BUSINESS_FACTOR_MAX]
		      , st.[EPL_CLASS_BUSINESS_FACTOR_MIN]
		      , st.[EPL_COMPLAINTS_FACTOR]
		      , st.[EPL_COMPLAINTS_FACTOR_MAX]
		      , st.[EPL_COMPLAINTS_FACTOR_MIN]
		      , st.[EPL_DISCIPLINE_TERM_FACTOR]
		      , st.[EPL_DISCIPLINE_TERM_FACTOR_MAX]
		      , st.[EPL_DISCIPLINE_TERM_FACTOR_MIN]
		      , st.[EPL_EMP_HANDBOOK_FACTOR]
		      , st.[EPL_EMP_HANDBOOK_FACTOR_MAX]
		      , st.[EPL_EMP_HANDBOOK_FACTOR_MIN]
		      , st.[EPL_EVALUATION_FACTOR]
		      , st.[EPL_EVALUATION_FACTOR_MAX]
		      , st.[EPL_EVALUATION_FACTOR_MIN]
		      , st.[EPL_HARASS_TRAIN_FACTOR]
		      , st.[EPL_HARASS_TRAIN_FACTOR_MAX]
		      , st.[EPL_HARASS_TRAIN_FACTOR_MIN]
		      , st.[EPL_HR_DEPARTMENT_FACTOR]
		      , st.[EPL_HR_DEPARTMENT_FACTOR_MAX]
		      , st.[EPL_HR_DEPARTMENT_FACTOR_MIN]
		      , st.[EPL_HR_TRAINING_FACTOR]
		      , st.[EPL_HR_TRAINING_FACTOR_MAX]
		      , st.[EPL_HR_TRAINING_FACTOR_MIN]
		      , st.[EPL_INTERVIEW_HIRE_FACTOR]
		      , st.[EPL_INTERVIEW_HIRE_FACTOR_MAX]
		      , st.[EPL_INTERVIEW_HIRE_FACTOR_MIN]
		      , st.[EPL_LEGAL_COUNSEL_FACTOR]
		      , st.[EPL_LEGAL_COUNSEL_FACTOR_MAX]
		      , st.[EPL_LEGAL_COUNSEL_FACTOR_MIN]
		      , st.[EPL_MANAGE_HR_FACTOR]
		      , st.[EPL_MANAGE_HR_FACTOR_MAX]
		      , st.[EPL_MANAGE_HR_FACTOR_MIN]
		      , st.[EPL_NTEE_ELIGIBILE_FACTOR]
		      , st.[EPL_NTEE_ELIGIBILE_FACTOR_MAX]
		      , st.[EPL_NTEE_ELIGIBILE_FACTOR_MIN]
		      , st.[EPL_PRACTICES_CONV_FACTOR]
		      , st.[EPL_SEVERITY_STATES_FACTOR]
		      , st.[EPL_SEVERITY_STATES_FACTOR_MAX]
		      , st.[EPL_SEVERITY_STATES_FACTOR_MIN]
		      , st.[EPL_SIGNED_HANDBOOK_FACTOR]
		      , st.[EPL_SIGNED_HANDBOOK_FACTOR_MAX]
		      , st.[EPL_SIGNED_HANDBOOK_FACTOR_MIN]
		      , st.[EPL_UNUSUAL_RISK_FACTOR]
		      , st.[EPL_UNUSUAL_RISK_FACTOR_MAX]
		      , st.[EPL_UNUSUAL_RISK_FACTOR_MIN]
		      , st.[EPL_UW_INTENSITY_FACTOR]
		      , st.[EPL_UW_INTENSITY_FACTOR_MAX]
		      , st.[EPL_UW_INTENSITY_FACTOR_MIN]
		      , st.[EPL_WRITTEN_APP_FACTOR]
		      , st.[EPL_WRITTEN_APP_FACTOR_MAX]
		      , st.[EPL_WRITTEN_APP_FACTOR_MIN]
		      , st.[NAICS_EPL_CODE_FACTOR]
		      , st.[NAICS_EPL_CODE_FACTOR_MAX]
		      , st.[NAICS_EPL_CODE_FACTOR_MIN]
		      , st.[NAICS_TP_CODE_FACTOR]
		      , st.[NAICS_TP_CODE_FACTOR_MAX]
		      , st.[NAICS_TP_CODE_FACTOR_MIN]
		      , st.[TP_NTEE_ELIGIBILE_FACTOR]
		      , st.[TP_NTEE_ELIGIBILE_FACTOR_MAX]
		      , st.[TP_NTEE_ELIGIBILE_FACTOR_MIN]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_EPL_FACTOR] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
				FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_EPL_FACTOR] y
				WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID 
				) AND
			att_plcy.PLCY_NBR IS NOT NULL ; 

		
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
     
