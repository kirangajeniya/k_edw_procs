-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_TECHEO

     
CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_TECHEO
AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_TECHEO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/14/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO;


		INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO
		    (	
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[TECHEO_RETENTION]
			   ,[TECHEO_TYPE]
			   ,[TECHEO_MAX_LIMIT]
			   ,[TECHEO_PATENT_TRADE_SUBLIMIT]
			   ,[TELCO_NETWORK_PCT]
			   ,[SOFTWARE_PROCESS_PCT]
			   ,[IT_MAINT_INTEGRATION_PCT]
			   ,[IT_DESIGN_ADVISORY_PCT]
			   ,[TRAINING_EDUCATION_PCT]
			   ,[EMARKETING_CONSULTING_PCT]
			   ,[OTHER_A_PCT]
			   ,[CRM_ERP_LOGISTICS_PCT]
			   ,[ONLINE_RETAILER_MFCTING_PCT]
			   ,[ISP_WEBHOSTING_CUSTOM_PCT]
			   ,[BIZ_SERVICE_PROCESS_PCT]
			   ,[SOFT_HARD_TRANSPORT_UTIL_PCT]
			   ,[OTHER_B_PCT]
			   ,[SOFTWARE_ANTIVIRUS_SECURE_PCT]
			   ,[ASP_CRM_ERP_HR_PCT]
			   ,[HOSTING_BIZ_APPLICATIONS_PCT]
			   ,[ECOMM_ONLINE_MEDIA_PCT]
			   ,[INTERNET_W_FS_HC_DATA_PCT]
			   ,[OTHER_C_PCT]
			   ,[SOFT_MEDICAL_DIAG_PCT]
			   ,[SOFT_FINANCIAL_SERVICES_PCT]
			   ,[FINANCIAL_TRX_PCT]
			   ,[MEDICAL_CLMS_DIAG_SCREEN_PCT]
			   ,[SOFT_ENTERPRISE_SECURITY_PCT]
			   ,[FULL_SERV_ENTER_OUTSOURCE_PCT]
			   ,[OTHER_D_PCT]
			   ,[INTELLECTUAL_PROP_INCLUDED]
			   ,[MEDIA_CONTENT_INCLUDED]
			   ,[TOTAL_REVENUES]
			   ,[TECHEO_IND_LIMIT]
			   ,[TECHEO_SPLIT_LIMITS]
			   ,[RECORDS]
			   ,[FIRST_PARTY_PCT]
			   ,[RELATIVE_EXPOSURE_MEDIA]
			   ,[RELATIVE_EXPOSURE_NETWORK]
			   ,[REV_PCT_IT_CONSULTING]
			   ,[REV_PCT_PREPACKAGED_SOFTWARE]
			   ,[REV_PCT_TRAINING_EDUCATION]
			   ,[REV_PCT_OTHER_A]
			   ,[REV_PCT_CUSTOM_SOFTWARE]
			   ,[REV_PCT_ASP]
			   ,[REV_PCT_WEB_HOSTING]
			   ,[REV_PCT_BUSINESS_PROCESS]
			   ,[REV_PCT_ECOMMERCE_RETAIL]
			   ,[REV_PCT_DATABASE_MARKETING]
			   ,[REV_PCT_ONLINE_MEDIA]
			   ,[REV_PCT_OTHER_B]
			   ,[REV_PCT_HOSTING_BUSINESS_APPS]
			   ,[REV_PCT_ISP]
			   ,[REV_PCT_SECURITY_SOFTWARE]
			   ,[REV_PCT_OTHER_C]
			   ,[REV_PCT_FINANCIAL_SERVICES]
			   ,[REV_PCT_MEDICAL]
			   ,[REV_PCT_FULLSERVICE_OUTSOURCE]
			   ,[REV_PCT_WEB2]
			   ,[REV_PCT_OTHER_D]
			   ,[CVG_TECHEO]
			   ,[CVG_NETWORK_SECURITY]
			   ,[CVG_PRIVACY]
			   ,[CVG_MEDIA]
			   ,[CVG_FIRST_PARTY_BI]
			   ,[PREMIUM_TECHEO]
			   ,[PREMIUM_NETWORK_SECURITY]
			   ,[PREMIUM_PRIVACY]
			   ,[PREMIUM_MEDIA]
			   ,[PREMIUM_FIRST_PARTY_BI]
			   ,[LIMIT_AGGREGATE]
			   ,[RETENTION_OVERALL]
			   ,[LIMIT_CRISIS_MGMT]
			   ,[LIMIT_NETWORK_EXTORTION]
			   ,[LIMIT_NOTICE_CREDIT_MONITORING]
			   ,[LIMIT_BUSINESS]
			   ,[LIMIT_FORENSIC]
			   ,[LIMIT_COSTS_TO_RESTORE]
			   ,[LIMIT_EXTRA_EXPENSES]
			   ,[RETENTION_CRISIS_MGMT]
			   ,[RETENTION_NETWORK_EXTORTION]
			   ,[RETENTION_NOTICE_CREDIT_MON]
			   ,[RETENTION_FIRST_PARTY_HOURS]
			   ,[ERP_PCT]
			   ,[ERP_PERIOD]
			   ,[SUBLIMIT_TECHEO]
			   ,[SUBLIMIT_PRIVACY]
			   ,[SUBLIMIT_MEDIA]
			   ,[SUBLIMIT_NETWORK_SECURITY]
			   ,[AVERAGE_EO_CLASS]
			   ,[LIMIT_BI_AGGREGATE]
			   ,[LIMIT_FINES_AND_PENALTIES]
			   ,[LIMIT_DATA_FORENSICS]
			   ,[LIMIT_VOL_CREDIT_MONITORING]
			   ,[LIMIT_INTL_NOTICE_COSTS]
			   ,[LIMIT_DATA_FORENSIC_EXPENSES]
			   ,[RETENTION_DATA_FORENSICS]
			   ,[RETENTION_NOTICE_COST_INT]
			   ,[CVG_MISC_PROF_LIABILITY]
			   ,[PREMIUM_MISC_PROF_LIABILITY]
			   ,[SUBLIMIT_MISC_PROF_LIABILITY]
			   ,[RETENTION_FINES_AND_PENALTIES]
			   ,[PUNATIVE_OVERALL_LIMIT]
			   ,[PUNATIVE_TECHEO_LIMIT]
			   ,[PUNATIVE_MISC_PROF_LIAB_LIMIT]
			   ,[PUNATIVE_NETWORK_SEC_LIMIT]
			   ,[PUNATIVE_PRIVACY_LIMIT]
			   ,[PUNATIVE_MEDIA_LIMIT]
			   ,[LIMIT_INVOL_CREDIT_MONITORING]
			   ,[AVERAGE_MPL_CLASS]
			   ,[PRIVACY_NETWORK_MEDIA_LIMIT]
			   ,[BREACH_CONSULT_SERV_LIMIT]
			   ,[BREACH_NUMBER_INS_RECORDS]
			   ,[BREACH_ENROLLMENT_RATE_CAP]
			   ,[BREACH_RESPONSE_SERVICES]
			   ,[BREACH_RESPONSE_SERV_LIMIT]
			   ,[SUPPLEMENTAL_PRIV_COV_LIMIT]
			   ,[BREACH_RESPONSE_RETENTION]
			   ,[BUSINESS_DESCRIPTION]
			   ,[BREACH_RESPONSE_IMPLIED_LIMIT]
			   ,[SRVS2_TYPE_OF_ACCOUNT]
			   ,[FRAMEWRX_OVERRIDE]
			   ,[FRAMEWRX_FEE]
			   ,[RISK_MANAGEMENT_SERVICES]
			   ,[CVG_CYBER_CRIME]
			   ,[CVG_SYSTEM_FAILURE_BI]
			   ,[CVG_CONTINGENT_BI]
			   ,[PREMIUM_CYBER_CRIME]
			   ,[PREMIUM_SYSTEM_FAILURE_BI]
			   ,[PREMIUM_CONTINGENT_BI]
			   ,[LIMIT_CYBER_COVERAGE]
			   ,[LIMIT_SOCIAL_ENG_FRAUD]
			   ,[LIMIT_TELECOMM_FRAUD]
			   ,[LIMIT_FUNDS_FRAUD]
			   ,[LIMIT_BI_INTRPT]
			   ,[LIMIT_CONTINGENT_BI_INTRPT]
			   ,[LIMIT_BI_SUBLMT_INTRPT_SYSFAIL]
			   ,[RETENTION_SOCIAL_ENG_FRAUD]
			   ,[RETENTION_TELECOMM_FRAUD]
			   ,[RETENTION_FUNDS_FRAUD]
			   ,[RETENTION_SYSFAIL_BI_INTRPT]
			   ,[WAITING_PERIOD_HOURS]
			   ,WEBSITE_AVAILABLE
			   ,WEBSITE_ADDRESS
		 )
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[TECHEO_SUBID] as SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[TECHEO_RETENTION]
		      , st.[TECHEO_TYPE]
		      , st.[TECHEO_MAX_LIMIT]
		      , st.[TECHEO_PATENT_TRADE_SUBLIMIT]
		      , st.[TELCO_NETWORK_PCT]
		      , st.[SOFTWARE_PROCESS_PCT]
		      , st.[IT_MAINT_INTEGRATION_PCT]
		      , st.[IT_DESIGN_ADVISORY_PCT]
		      , st.[TRAINING_EDUCATION_PCT]
		      , st.[EMARKETING_CONSULTING_PCT]
		      , st.[OTHER_A_PCT]
		      , st.[CRM_ERP_LOGISTICS_PCT]
		      , st.[ONLINE_RETAILER_MFCTING_PCT]
		      , st.[ISP_WEBHOSTING_CUSTOM_PCT]
		      , st.[BIZ_SERVICE_PROCESS_PCT]
		      , st.[SOFT_HARD_TRANSPORT_UTIL_PCT]
		      , st.[OTHER_B_PCT]
		      , st.[SOFTWARE_ANTIVIRUS_SECURE_PCT]
		      , st.[ASP_CRM_ERP_HR_PCT]
		      , st.[HOSTING_BIZ_APPLICATIONS_PCT]
		      , st.[ECOMM_ONLINE_MEDIA_PCT]
		      , st.[INTERNET_W_FS_HC_DATA_PCT]
		      , st.[OTHER_C_PCT]
		      , st.[SOFT_MEDICAL_DIAG_PCT]
		      , st.[SOFT_FINANCIAL_SERVICES_PCT]
		      , st.[FINANCIAL_TRX_PCT]
		      , st.[MEDICAL_CLMS_DIAG_SCREEN_PCT]
		      , st.[SOFT_ENTERPRISE_SECURITY_PCT]
		      , st.[FULL_SERV_ENTER_OUTSOURCE_PCT]
		      , st.[OTHER_D_PCT]
		      , st.[INTELLECTUAL_PROP_INCLUDED]
		      , st.[MEDIA_CONTENT_INCLUDED]
		      , st.[TOTAL_REVENUES]
		      , st.[TECHEO_IND_LIMIT]
		      , st.[TECHEO_SPLIT_LIMITS]
		      , st.[RECORDS]
		      , st.[FIRST_PARTY_PCT]
		      , st.[RELATIVE_EXPOSURE_MEDIA]
		      , st.[RELATIVE_EXPOSURE_NETWORK]
		      , st.[REV_PCT_IT_CONSULTING]
		      , st.[REV_PCT_PREPACKAGED_SOFTWARE]
		      , st.[REV_PCT_TRAINING_EDUCATION]
		      , st.[REV_PCT_OTHER_A]
		      , st.[REV_PCT_CUSTOM_SOFTWARE]
		      , st.[REV_PCT_ASP]
		      , st.[REV_PCT_WEB_HOSTING]
		      , st.[REV_PCT_BUSINESS_PROCESS]
		      , st.[REV_PCT_ECOMMERCE_RETAIL]
		      , st.[REV_PCT_DATABASE_MARKETING]
		      , st.[REV_PCT_ONLINE_MEDIA]
		      , st.[REV_PCT_OTHER_B]
		      , st.[REV_PCT_HOSTING_BUSINESS_APPS]
		      , st.[REV_PCT_ISP]
		      , st.[REV_PCT_SECURITY_SOFTWARE]
		      , st.[REV_PCT_OTHER_C]
		      , st.[REV_PCT_FINANCIAL_SERVICES]
		      , st.[REV_PCT_MEDICAL]
		      , st.[REV_PCT_FULLSERVICE_OUTSOURCE]
		      , st.[REV_PCT_WEB2]
		      , st.[REV_PCT_OTHER_D]
		      , st.[CVG_TECHEO]
		      , st.[CVG_NETWORK_SECURITY]
		      , st.[CVG_PRIVACY]
		      , st.[CVG_MEDIA]
		      , st.[CVG_FIRST_PARTY_BI]
		      , st.[PREMIUM_TECHEO]
		      , st.[PREMIUM_NETWORK_SECURITY]
		      , st.[PREMIUM_PRIVACY]
		      , st.[PREMIUM_MEDIA]
		      , st.[PREMIUM_FIRST_PARTY_BI]
		      , st.[LIMIT_AGGREGATE]
		      , st.[RETENTION_OVERALL]
		      , st.[LIMIT_CRISIS_MGMT]
		      , st.[LIMIT_NETWORK_EXTORTION]
		      , st.[LIMIT_NOTICE_CREDIT_MONITORING]
		      , st.[LIMIT_BUSINESS]
		      , st.[LIMIT_FORENSIC]
		      , st.[LIMIT_COSTS_TO_RESTORE]
		      , st.[LIMIT_EXTRA_EXPENSES]
		      , st.[RETENTION_CRISIS_MGMT]
		      , st.[RETENTION_NETWORK_EXTORTION]
		      , st.[RETENTION_NOTICE_CREDIT_MON]
		      , st.[RETENTION_FIRST_PARTY_HOURS]
		      , st.[ERP_PCT]
		      , st.[ERP_PERIOD]
		      , st.[SUBLIMIT_TECHEO]
		      , st.[SUBLIMIT_PRIVACY]
		      , st.[SUBLIMIT_MEDIA]
		      , st.[SUBLIMIT_NETWORK_SECURITY]
		      , st.[AVERAGE_EO_CLASS]
		      , st.[LIMIT_BI_AGGREGATE]
		      , st.[LIMIT_FINES_AND_PENALTIES]
		      , st.[LIMIT_DATA_FORENSICS]
		      , st.[LIMIT_VOL_CREDIT_MONITORING]
		      , st.[LIMIT_INTL_NOTICE_COSTS]
		      , st.[LIMIT_DATA_FORENSIC_EXPENSES]
		      , st.[RETENTION_DATA_FORENSICS]
		      , st.[RETENTION_NOTICE_COST_INT]
		      , st.[CVG_MISC_PROF_LIABILITY]
		      , st.[PREMIUM_MISC_PROF_LIABILITY]
		      , st.[SUBLIMIT_MISC_PROF_LIABILITY]
		      , st.[RETENTION_FINES_AND_PENALTIES]
		      , st.[PUNATIVE_OVERALL_LIMIT]
		      , st.[PUNATIVE_TECHEO_LIMIT]
		      , st.[PUNATIVE_MISC_PROF_LIAB_LIMIT]
		      , st.[PUNATIVE_NETWORK_SEC_LIMIT]
		      , st.[PUNATIVE_PRIVACY_LIMIT]
		      , st.[PUNATIVE_MEDIA_LIMIT]
		      , st.[LIMIT_INVOL_CREDIT_MONITORING]
		      , st.[AVERAGE_MPL_CLASS]
		      , st.[PRIVACY_NETWORK_MEDIA_LIMIT]
		      , st.[BREACH_CONSULT_SERV_LIMIT]
		      , st.[BREACH_NUMBER_INS_RECORDS]
		      , st.[BREACH_ENROLLMENT_RATE_CAP]
		      , st.[BREACH_RESPONSE_SERVICES]
		      , st.[BREACH_RESPONSE_SERV_LIMIT]
		      , st.[SUPPLEMENTAL_PRIV_COV_LIMIT]
		      , st.[BREACH_RESPONSE_RETENTION]
		      , st.[BUSINESS_DESCRIPTION]
		      , st.[BREACH_RESPONSE_IMPLIED_LIMIT]
		      , st.[SRVS2_TYPE_OF_ACCOUNT]
		      , st.[FRAMEWRX_OVERRIDE]
		      , st.[FRAMEWRX_FEE]
		      , st.[RISK_MANAGEMENT_SERVICES]
		      , st.[CVG_CYBER_CRIME]
		      , st.[CVG_SYSTEM_FAILURE_BI]
		      , st.[CVG_CONTINGENT_BI]
		      , st.[PREMIUM_CYBER_CRIME]
		      , st.[PREMIUM_SYSTEM_FAILURE_BI]
		      , st.[PREMIUM_CONTINGENT_BI]
		      , st.[LIMIT_CYBER_COVERAGE]
		      , st.[LIMIT_SOCIAL_ENG_FRAUD]
		      , st.[LIMIT_TELECOMM_FRAUD]
		      , st.[LIMIT_FUNDS_FRAUD]
		      , st.[LIMIT_BI_INTRPT]
		      , st.[LIMIT_CONTINGENT_BI_INTRPT]
		      , st.[LIMIT_BI_SUBLMT_INTRPT_SYSFAIL]
		      , st.[RETENTION_SOCIAL_ENG_FRAUD]
		      , st.[RETENTION_TELECOMM_FRAUD]
		      , st.[RETENTION_FUNDS_FRAUD]
		      , st.[RETENTION_SYSFAIL_BI_INTRPT]
		      , st.[WAITING_PERIOD_HOURS]
		      , st.WEBSITE_AVAILABLE
		      , st.WEBSITE_ADDRESS

		FROM AW_SRC.darwin.DW_POLICY_TECHEO as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.TECHEO_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_TECHEO] y
							WHERE st.TECHEO_SUBID = y.TECHEO_SUBID 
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
     
