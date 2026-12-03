-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_APA_PSYCH

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_APA_PSYCH
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_APA_PSYCH
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_APA_PSYCH Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/13/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_APA_PSYCH];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_APA_PSYCH]
		  (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[APA_MAX_IND_LMT_OF_LIAB]
			   ,[APA_MAX_AGG_LMT_OF_LIAB]
			   ,[APA_DEFENSE_LMT]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[MCARE]
			   ,[APA_FULLTIMEEMP]
			   ,[APA_PARTTIMEEMP]
			   ,[LIAB_LMT_PER_OCC_PREMISES]
			   ,[LIAB_LMT_AGG_PREMISES]
			   ,[LIAB_LMT_AGG_FIRE_DAMAGE]
			   ,[LIAB_LMT_AGG_INFO_PRIVACY]
			   ,[LIAB_LMT_SUPP_DISCIPLINARY]
			   ,[LIAB_LMT_SUPP_LOST_ERN_PER_DAY]
			   ,[LIAB_LMT_SUPP_LOST_ERN_AGG]
			   ,[LIAB_LMT_SUPP_MED_PAY]
			   ,[LIAB_LMT_SUPP_EMERGENCY_AID]
			   ,[LIAB_LMT_SUPP_PATIENT_PRPRTY]
			   ,[LIAB_LMT_DEPOSITION_SUBPOENA]
			   ,[LIAB_LIMIT_ASSAULT_BATTERY]
			   ,[TOT_NUM_INDIVIDUAL_INSUREDS]
			   ,[CLAIMS_FACTOR]
			   ,[ADDITIONAL_INSURED_FACTOR]
			   ,[INSURED_1_TYPE]
			   ,[INSURED_1_STATUS]
			   ,[INSURED_1_CLASS_DESC]
			   ,[INSURED_2_TYPE]
			   ,[INSURED_2_STATUS]
			   ,[INSURED_2_CLASS_DESC]
			   ,[INSURED_3_TYPE]
			   ,[INSURED_3_STATUS]
			   ,[INSURED_3_CLASS_DESC]
			   ,[INSURED_4_TYPE]
			   ,[INSURED_4_STATUS]
			   ,[INSURED_4_CLASS_DESC]
			   ,[INSURED_5_TYPE]
			   ,[INSURED_5_STATUS]
			   ,[INSURED_5_CLASS_DESC]
			   ,[INSURED_6_TYPE]
			   ,[INSURED_6_STATUS]
			   ,[INSURED_6_CLASS_DESC]
			   ,[INSURED_7_TYPE]
			   ,[INSURED_7_STATUS]
			   ,[INSURED_7_CLASS_DESC]
			   ,[INSURED_8_TYPE]
			   ,[INSURED_8_STATUS]
			   ,[INSURED_8_CLASS_DESC]
			   ,[INSURED_9_TYPE]
			   ,[INSURED_9_STATUS]
			   ,[INSURED_9_CLASS_DESC]
			   ,[INSURED_10_TYPE]
			   ,[INSURED_10_STATUS]
			   ,[INSURED_10_CLASS_DESC]
			   ,[ANC_EMP_LIMIT_FLAG]
			   ,[BUS_ENTITY_CVG_FLAG]
			   ,[BUS_ENTITY_LIMIT_FLAG]
			   ,[CONSENT_TO_SETTLE_FLAG]
			   ,[POLICY_MEMBERSHIP_FLAG]
			   ,[NO_AGENCIES]
			   ,[NO_PSYCHIATRISTS]
			   ,[NO_PSYCHOLOGISTS]
			   ,[NO_PROF_STAFF]
			   ,[NO_OTHER_NONCLERICAL]
			   ,[NO_PSYCHIATRISTS_PART_TIME]
			   ,[NO_PSYCHST_ADMIN_DETOX_DRUG]
			   ,[NO_PSYCHST_PTIME_ADMDETOX_DRUG]
			   ,[NO_PROFSTAFF_ADMIN_DETOX_DRUG]
			   ,[NO_OTH_NONCLERK_ADM_DETOX_DRUG]
			   ,[NO_ANNUAL_ADOPTIONS]
			   ,[NO_FOSTER_CARE_PLACEMENTS]
			   ,[NO_RES_TRTMNT_FACLTY_RESIDENT]
			   ,[DAY_CARE_FAC_SERVICES_IND]
			   ,[HOME_CARE]
			   ,[DEDUCTIBLE]
			   ,[NO_OF_ADDITIONAL_INSUREDS]
			   ,[NO_OF_EPL_DEFENSE_EMPLOYEES]
			   ,[GL_COVERAGE_INDICATOR]
			   ,[ADDICTION_TREATMENT_FACILITY]
			   ,[CYBER_PREMIUM]
			   ,[OTHER_PREMIUM]
			   ,[CYBER_BASE_AGGREGATE_LIMIT]
			   ,[CYBER_DEDUCTIBLE]
			   ,[CYBER_PRICING_TIER]
			   ,[CYBER_ERP_LENGTH]
			   ,[GL_NO_LOCATIONS]
			   ,[PRIOR_ACTS_COVERED]
			   ,[BUSINESS_LOSS_PREVENTION_DISC]
			   ,[LONGEVITY_DISCOUNT]
			   ,[NO_OF_ADDITIONAL_INSUREDS_GL]
			   ,[NO_OF_ADDITIONAL_INSUREDS_PL]
			   ,[NO_OF_ADDITIONAL_INSUREDS_BOTH]
			   ,[SEPARATE_LIMIT_COVERAGE]
			)


		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[APA_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[APA_MAX_IND_LMT_OF_LIAB]
			, st.[APA_MAX_AGG_LMT_OF_LIAB]
			, st.[APA_DEFENSE_LMT]
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[TIMESTAMP]
			, st.[MCARE]
			, st.[APA_FULLTIMEEMP]
			, st.[APA_PARTTIMEEMP]
			, st.[LIAB_LMT_PER_OCC_PREMISES]
			, st.[LIAB_LMT_AGG_PREMISES]
			, st.[LIAB_LMT_AGG_FIRE_DAMAGE]
			, st.[LIAB_LMT_AGG_INFO_PRIVACY]
			, st.[LIAB_LMT_SUPP_DISCIPLINARY]
			, st.[LIAB_LMT_SUPP_LOST_ERN_PER_DAY]
			, st.[LIAB_LMT_SUPP_LOST_ERN_AGG]
			, st.[LIAB_LMT_SUPP_MED_PAY]
			, st.[LIAB_LMT_SUPP_EMERGENCY_AID]
			, st.[LIAB_LMT_SUPP_PATIENT_PRPRTY]
			, st.[LIAB_LMT_DEPOSITION_SUBPOENA]
			, st.[LIAB_LIMIT_ASSAULT_BATTERY]
			, st.[TOT_NUM_INDIVIDUAL_INSUREDS]
			, st.[CLAIMS_FACTOR]
			, st.[ADDITIONAL_INSURED_FACTOR]
			, st.[INSURED_1_TYPE]
			, st.[INSURED_1_STATUS]
			, st.[INSURED_1_CLASS_DESC]
			, st.[INSURED_2_TYPE]
			, st.[INSURED_2_STATUS]
			, st.[INSURED_2_CLASS_DESC]
			, st.[INSURED_3_TYPE]
			, st.[INSURED_3_STATUS]
			, st.[INSURED_3_CLASS_DESC]
			, st.[INSURED_4_TYPE]
			, st.[INSURED_4_STATUS]
			, st.[INSURED_4_CLASS_DESC]
			, st.[INSURED_5_TYPE]
			, st.[INSURED_5_STATUS]
			, st.[INSURED_5_CLASS_DESC]
			, st.[INSURED_6_TYPE]
			, st.[INSURED_6_STATUS]
			, st.[INSURED_6_CLASS_DESC]
			, st.[INSURED_7_TYPE]
			, st.[INSURED_7_STATUS]
			, st.[INSURED_7_CLASS_DESC]
			, st.[INSURED_8_TYPE]
			, st.[INSURED_8_STATUS]
			, st.[INSURED_8_CLASS_DESC]
			, st.[INSURED_9_TYPE]
			, st.[INSURED_9_STATUS]
			, st.[INSURED_9_CLASS_DESC]
			, st.[INSURED_10_TYPE]
			, st.[INSURED_10_STATUS]
			, st.[INSURED_10_CLASS_DESC]
			, st.[ANC_EMP_LIMIT_FLAG]
			, st.[BUS_ENTITY_CVG_FLAG]
			, st.[BUS_ENTITY_LIMIT_FLAG]
			, st.[CONSENT_TO_SETTLE_FLAG]
			, st.[POLICY_MEMBERSHIP_FLAG]
			, st.[NO_AGENCIES]
			, st.[NO_PSYCHIATRISTS]
			, st.[NO_PSYCHOLOGISTS]
			, st.[NO_PROF_STAFF]
			, st.[NO_OTHER_NONCLERICAL]
			, st.[NO_PSYCHIATRISTS_PART_TIME]
			, st.[NO_PSYCHST_ADMIN_DETOX_DRUG]
			, st.[NO_PSYCHST_PTIME_ADMDETOX_DRUG]
			, st.[NO_PROFSTAFF_ADMIN_DETOX_DRUG]
			, st.[NO_OTH_NONCLERK_ADM_DETOX_DRUG]
			, st.[NO_ANNUAL_ADOPTIONS]
			, st.[NO_FOSTER_CARE_PLACEMENTS]
			, st.[NO_RES_TRTMNT_FACLTY_RESIDENT]
			, st.[DAY_CARE_FAC_SERVICES_IND]
			, st.[HOME_CARE]
			, st.[DEDUCTIBLE]
			, st.[NO_OF_ADDITIONAL_INSUREDS]
			, st.[NO_OF_EPL_DEFENSE_EMPLOYEES]
			, st.[GL_COVERAGE_INDICATOR]
			, st.[ADDICTION_TREATMENT_FACILITY]
			, st.[CYBER_PREMIUM]
			, st.[OTHER_PREMIUM]
			, st.[CYBER_BASE_AGGREGATE_LIMIT]
			, st.[CYBER_DEDUCTIBLE]
			, st.[CYBER_PRICING_TIER]
			, st.[CYBER_ERP_LENGTH] 
			, st.[GL_NO_LOCATIONS]
			, st.[PRIOR_ACTS_COVERED]
			, st.[BUSINESS_LOSS_PREVENTION_DISC]
			, st.[LONGEVITY_DISCOUNT]
			, st.[NO_OF_ADDITIONAL_INSUREDS_GL]
			, st.[NO_OF_ADDITIONAL_INSUREDS_PL]
			, st.[NO_OF_ADDITIONAL_INSUREDS_BOTH]
			, st.[SEPARATE_LIMIT_COVERAGE]

		FROM [AW_SRC].[darwin].[DW_POLICY_APA_PSYCH] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.APA_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE att_plcy.PLCY_NBR IS NOT NULL and att_plcy.be_id like 'D%';   


		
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
     
