-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_MGMTLIAB

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_MGMTLIAB
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_MGMTLIAB
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_MGMTLIAB Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/22/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_MGMTLIAB];	
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_MGMTLIAB]
		     (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
		           ,[TIMESTAMP]
		           ,[INSURED_OWNER_NAME]
		           ,[INSURED_OWNER_TITLE]
		           ,[INSURED_OWNER_EMAIL]
		           ,[INSURED_STATE_OF_INC]
		           ,[INSURED_DATE_ESTABLISHED]
		           ,[INSURED_FEIN]
		           ,[INSURED_PUBLICLY_HELD]
		           ,[INSURED_TYPE_OF_ORG]
		           ,[INSURED_TYPE_OF_ORG_OTHER_EXPL]
		           ,[INSURED_PRIMARY_NAICS_CODE]
		           ,[INSURED_PRIMARY_NAICS_DESC]
		           ,[INSURED_PRIMARY_SIC_CODE]
		           ,[INSURED_PRIMARY_SIC_DESC]
		           ,[ANY_OPS_OUTSIDE_PRIMARY_NAICS]
		           ,[INSURED_SECONDARY_NAICS_CODE]
		           ,[INSURED_SECONDARY_NAICS_DESC]
		           ,[INSURED_WEB_ADDRESS]
		           ,[INSURED_HAS_PARENT_ENTITY]
		           ,[PARENT_CO_NAME]
		           ,[PARENT_CO_NAICS_CODE]
		           ,[PARENT_CO_SIC_CODE]
		           ,[PARENT_CO_ADDRESS1]
		           ,[PARENT_CO_ADDRESS2]
		           ,[PARENT_CO_CITY]
		           ,[PARENT_CO_STATE]
		           ,[PARENT_CO_ZIP]
		           ,[PROVIDES_PROF_SVCS_FOR_FEE]
		           ,[PROVIDES_PROF_SVCS_EXPL]
		           ,[JOINT_VENT_WITH_FORMAL_AGRMNT]
		           ,[ANY_PARTNER_NOT_AFFILIATED]
		           ,[FIN_INFO_LATEST_FISCAL_YR_END]
		           ,[FIN_INFO_LATEST_TOTAL_ASSETS]
		           ,[FIN_INFO_LATEST_TOTAL_REVENUE]
		           ,[FIN_INFO_LATEST_NET_INC_LOSS]
		           ,[FIN_INFO_LATEST_CURRENT_ASSETS]
		           ,[FIN_INFO_LATEST_INVENTORY]
		           ,[FIN_INFO_LATEST_TOTAL_LIAB]
		           ,[FIN_INFO_LATEST_CURRENT_LIAB]
		           ,[FIN_INFO_PRIOR_TOTAL_ASSETS]
		           ,[FIN_INFO_PRIOR_TOTAL_REVENUE]
		           ,[FIN_INFO_PRIOR_NET_INC_LOSS]
		           ,[FIN_INFO_PRIOR_CURRENT_ASSETS]
		           ,[FIN_INFO_PRIOR_INVENTORY]
		           ,[FIN_INFO_PRIOR_TOTAL_LIAB]
		           ,[FIN_INFO_PRIOR_CURRENT_LIAB]
		           ,[MERGER_ACQ_OR_DIVEST_PAST_24]
		           ,[MERGER_ACQ_OR_DIVEST_NEXT_12]
		           ,[ACTION_10PCT_EMP_TERM_PAST_24]
		           ,[ACTION_10PCT_EMP_TERM_NEXT_12]
		           ,[BANKRUPT_LIQUID_REORG_PAST_24]
		           ,[BANKRUPT_LIQUID_REORG_NEXT_12]
		           ,[PRIOR_DO_INSURER]
		           ,[PRIOR_DO_LIMIT]
		           ,[PRIOR_DO_RETENTION]
		           ,[PRIOR_DO_PREMIUM]
		           ,[PRIOR_DO_EFF_DATE]
		           ,[PRIOR_DO_EXP_DATE]
		           ,[PRIOR_EPL_INSURER]
		           ,[PRIOR_EPL_LIMIT]
		           ,[PRIOR_EPL_RETENTION]
		           ,[PRIOR_EPL_PREMIUM]
		           ,[PRIOR_EPL_EFF_DATE]
		           ,[PRIOR_EPL_EXP_DATE]
		           ,[PRIOR_FID_INSURER]
		           ,[PRIOR_FID_LIMIT]
		           ,[PRIOR_FID_RETENTION]
		           ,[PRIOR_FID_PREMIUM]
		           ,[PRIOR_FID_EFF_DATE]
		           ,[PRIOR_FID_EXP_DATE]
		           ,[BEEN_CANCELED_OR_NONRENEWED]
		           ,[CLAIMS_ANY_MADE]
		           ,[CLAIMS_ANY_NOTICEOF_POTENTIAL]
		           ,[CLAIMS_ANY_KNOWN_POTENTIAL]
		           ,[FIN_INFO_PRIOR_FISCAL_YR_END]
		           ,[SHARED_LIMIT_DISCOUNT_PCT]
		           ,[PARENT_CO_COUNTRY]
		           ,[MGMTLIAB_ELABORATE_INDICATOR]
		           ,[MGMTLIAB_ELABORATE1]
		           ,[MGMTLIAB_ELABORATE2]
		           ,[MGMTLIAB_ELABORATE3]
		           ,[MGMTLIAB_ELABORATE4]
		           ,[MGMTLIAB_ELABORATE5]
		           ,[MGMTLIAB_ELABORATE6]
		           ,[MGMTLIAB_ELABORATE7]
		           ,[MGMTLIAB_ELABORATE8]
		           ,[MGMTLIAB_ELABORATE9]
		           ,[DOWNSZ_BIZ_REASONS]
		           ,[DOWNSZ_PLAN_SELECT_TERM_EMPS]
		           ,[DOWNSZ_PLAN_REVIEW_BY_COUNSEL]
		           ,[DOWNSZ_CONDUCT_ANALYSIS_IMPACT]
		           ,[DOWNSZ_SUMMARIZE_ANALYSIS]
		           ,[DOWNSZ_EMPS_SIGN_WAIVER]
		           ,[DOWNSZ_COUNSEL_REVIEWED_WAIVER]
		           ,[DOWNSZ_SEVERENCE_PACKAGES]
		           ,[DOWNSZ_OUTPLACEMENT_SERVICES]
		           ,[NUMBER_OF_EMPLOYEES]
		           ,[INSURED_OWNER_PHONE]
		           ,[INSURED_OWNER_FAX]
		           ,[INSURED_SECONDARY_NTEE_DESC]
		           ,[APPLICANT_TYPE]
		           ,[INSURED_PRIMARY_NTEE_DESC]
		           ,[NUMBER_OF_EMPLOYEES_LIST]
		           ,[APP_EST_2_OR_MORE_YEARS_AGO]
		           ,[FULL_TIME_EMPLOYEES]
		           ,[PART_TIME_EMPLOYEES]
		           ,[TAX_EXEMPT_STATUS]
		           ,[APPLICANT_MEMBERSHIP_ORG]
		           ,[NUMBER_OF_MEMBERS]
		           ,[BASIS_FOR_ACCEPTING_MEMBERS]
		           ,[PROCESS_FOR_APPROVING_MEMBERS]
		           ,[EDUCATE_REVENUES_GENERATED_BY]
		           ,[FIN_INFO_LATEST_FUND_BALANCE]
		           ,[FIN_INFO_PRIOR_FUND_BALANCE]
		           ,[JOINT_VENTURES_OR_SUBSIDARIES]
		           ,[EXPIRING_POLICY_COVERAGE_TYPE]
		           ,[FL_LICENSE_NUMBER]
		           ,[FL_LICENSEE]
		           ,[CLAIMS_ANY_LIMIT_INCREASE]
		           ,[CLAIMS_ANY_NO_EXPIRING_CVG]
		           ,[PRIOR_DO_P_AND_P_LIT_DATE]
		           ,[PRIOR_EPL_P_AND_P_LIT_DATE]
		           ,[PRIOR_FID_P_AND_P_LIT_DATE]
		           ,[PRIOR_DO_REQUEST_HIGHER_LIMIT]
		           ,[PRIOR_EPL_REQUEST_HIGHER_LIMIT]
		           ,[PRIOR_FID_REQUEST_HIGHER_LIMIT]
		           ,[TAX_EXEMPT_501C3]
		           ,[PRIOR_DO_HAS_CVG]
		           ,[PRIOR_EPL_HAS_CVG]
		           ,[PRIOR_FID_HAS_CVG]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[MGMTLIAB_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[INSURED_OWNER_NAME]
			, st.[INSURED_OWNER_TITLE]
			, st.[INSURED_OWNER_EMAIL]
			, st.[INSURED_STATE_OF_INC]
			, st.[INSURED_DATE_ESTABLISHED]
			, st.[INSURED_FEIN]
			, st.[INSURED_PUBLICLY_HELD]
			, st.[INSURED_TYPE_OF_ORG]
			, st.[INSURED_TYPE_OF_ORG_OTHER_EXPL]
			, st.[INSURED_PRIMARY_NAICS_CODE]
			, st.[INSURED_PRIMARY_NAICS_DESC]
			, st.[INSURED_PRIMARY_SIC_CODE]
			, st.[INSURED_PRIMARY_SIC_DESC]
			, st.[ANY_OPS_OUTSIDE_PRIMARY_NAICS]
			, st.[INSURED_SECONDARY_NAICS_CODE]
			, st.[INSURED_SECONDARY_NAICS_DESC]
			, st.[INSURED_WEB_ADDRESS]
			, st.[INSURED_HAS_PARENT_ENTITY]
			, st.[PARENT_CO_NAME]
			, st.[PARENT_CO_NAICS_CODE]
			, st.[PARENT_CO_SIC_CODE]
			, st.[PARENT_CO_ADDRESS1]
			, st.[PARENT_CO_ADDRESS2]
			, st.[PARENT_CO_CITY]
			, st.[PARENT_CO_STATE]
			, st.[PARENT_CO_ZIP]
			, st.[PROVIDES_PROF_SVCS_FOR_FEE]
			, st.[PROVIDES_PROF_SVCS_EXPL]
			, st.[JOINT_VENT_WITH_FORMAL_AGRMNT]
			, st.[ANY_PARTNER_NOT_AFFILIATED]
			, st.[FIN_INFO_LATEST_FISCAL_YR_END]
			, st.[FIN_INFO_LATEST_TOTAL_ASSETS]
			, st.[FIN_INFO_LATEST_TOTAL_REVENUE]
			, st.[FIN_INFO_LATEST_NET_INC_LOSS]
			, st.[FIN_INFO_LATEST_CURRENT_ASSETS]
			, st.[FIN_INFO_LATEST_INVENTORY]
			, st.[FIN_INFO_LATEST_TOTAL_LIAB]
			, st.[FIN_INFO_LATEST_CURRENT_LIAB]
			, st.[FIN_INFO_PRIOR_TOTAL_ASSETS]
			, st.[FIN_INFO_PRIOR_TOTAL_REVENUE]
			, st.[FIN_INFO_PRIOR_NET_INC_LOSS]
			, st.[FIN_INFO_PRIOR_CURRENT_ASSETS]
			, st.[FIN_INFO_PRIOR_INVENTORY]
			, st.[FIN_INFO_PRIOR_TOTAL_LIAB]
			, st.[FIN_INFO_PRIOR_CURRENT_LIAB]
			, st.[MERGER_ACQ_OR_DIVEST_PAST_24]
			, st.[MERGER_ACQ_OR_DIVEST_NEXT_12]
			, st.[ACTION_10PCT_EMP_TERM_PAST_24]
			, st.[ACTION_10PCT_EMP_TERM_NEXT_12]
			, st.[BANKRUPT_LIQUID_REORG_PAST_24]
			, st.[BANKRUPT_LIQUID_REORG_NEXT_12]
			, st.[PRIOR_DO_INSURER]
			, st.[PRIOR_DO_LIMIT]
			, st.[PRIOR_DO_RETENTION]
			, st.[PRIOR_DO_PREMIUM]
			, st.[PRIOR_DO_EFF_DATE]
			, st.[PRIOR_DO_EXP_DATE]
			, st.[PRIOR_EPL_INSURER]
			, st.[PRIOR_EPL_LIMIT]
			, st.[PRIOR_EPL_RETENTION]
			, st.[PRIOR_EPL_PREMIUM]
			, st.[PRIOR_EPL_EFF_DATE]
			, st.[PRIOR_EPL_EXP_DATE]
			, st.[PRIOR_FID_INSURER]
			, st.[PRIOR_FID_LIMIT]
			, st.[PRIOR_FID_RETENTION]
			, st.[PRIOR_FID_PREMIUM]
			, st.[PRIOR_FID_EFF_DATE]
			, st.[PRIOR_FID_EXP_DATE]
			, st.[BEEN_CANCELED_OR_NONRENEWED]
			, st.[CLAIMS_ANY_MADE]
			, st.[CLAIMS_ANY_NOTICEOF_POTENTIAL]
			, st.[CLAIMS_ANY_KNOWN_POTENTIAL]
			, st.[FIN_INFO_PRIOR_FISCAL_YR_END]
			, st.[SHARED_LIMIT_DISCOUNT_PCT]
			, st.[PARENT_CO_COUNTRY]
			, st.[MGMTLIAB_ELABORATE_INDICATOR]
			, st.[MGMTLIAB_ELABORATE1]
			, st.[MGMTLIAB_ELABORATE2]
			, st.[MGMTLIAB_ELABORATE3]
			, st.[MGMTLIAB_ELABORATE4]
			, st.[MGMTLIAB_ELABORATE5]
			, st.[MGMTLIAB_ELABORATE6]
			, st.[MGMTLIAB_ELABORATE7]
			, st.[MGMTLIAB_ELABORATE8]
			, st.[MGMTLIAB_ELABORATE9]
			, st.[DOWNSZ_BIZ_REASONS]
			, st.[DOWNSZ_PLAN_SELECT_TERM_EMPS]
			, st.[DOWNSZ_PLAN_REVIEW_BY_COUNSEL]
			, st.[DOWNSZ_CONDUCT_ANALYSIS_IMPACT]
			, st.[DOWNSZ_SUMMARIZE_ANALYSIS]
			, st.[DOWNSZ_EMPS_SIGN_WAIVER]
			, st.[DOWNSZ_COUNSEL_REVIEWED_WAIVER]
			, st.[DOWNSZ_SEVERENCE_PACKAGES]
			, st.[DOWNSZ_OUTPLACEMENT_SERVICES]
			, st.[NUMBER_OF_EMPLOYEES]
			, st.[INSURED_OWNER_PHONE]
			, st.[INSURED_OWNER_FAX]
			, st.[INSURED_SECONDARY_NTEE_DESC]
			, st.[APPLICANT_TYPE]
			, st.[INSURED_PRIMARY_NTEE_DESC]
			, st.[NUMBER_OF_EMPLOYEES_LIST]
			, st.[APP_EST_2_OR_MORE_YEARS_AGO]
			, st.[FULL_TIME_EMPLOYEES]
			, st.[PART_TIME_EMPLOYEES]
			, st.[TAX_EXEMPT_STATUS]
			, st.[APPLICANT_MEMBERSHIP_ORG]
			, st.[NUMBER_OF_MEMBERS]
			, st.[BASIS_FOR_ACCEPTING_MEMBERS]
			, st.[PROCESS_FOR_APPROVING_MEMBERS]
			, st.[EDUCATE_REVENUES_GENERATED_BY]
			, st.[FIN_INFO_LATEST_FUND_BALANCE]
			, st.[FIN_INFO_PRIOR_FUND_BALANCE]
			, st.[JOINT_VENTURES_OR_SUBSIDARIES]
			, st.[EXPIRING_POLICY_COVERAGE_TYPE]
			, st.[FL_LICENSE_NUMBER]
			, st.[FL_LICENSEE]
			, st.[CLAIMS_ANY_LIMIT_INCREASE]
			, st.[CLAIMS_ANY_NO_EXPIRING_CVG]
			, st.[PRIOR_DO_P_AND_P_LIT_DATE]
			, st.[PRIOR_EPL_P_AND_P_LIT_DATE]
			, st.[PRIOR_FID_P_AND_P_LIT_DATE]
			, st.[PRIOR_DO_REQUEST_HIGHER_LIMIT]
			, st.[PRIOR_EPL_REQUEST_HIGHER_LIMIT]
			, st.[PRIOR_FID_REQUEST_HIGHER_LIMIT]
			, st.[TAX_EXEMPT_501C3]
			, st.[PRIOR_DO_HAS_CVG]
			, st.[PRIOR_EPL_HAS_CVG]
			, st.[PRIOR_FID_HAS_CVG]
		
		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_MGMTLIAB] as st
								
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_MGMTLIAB] y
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
     
