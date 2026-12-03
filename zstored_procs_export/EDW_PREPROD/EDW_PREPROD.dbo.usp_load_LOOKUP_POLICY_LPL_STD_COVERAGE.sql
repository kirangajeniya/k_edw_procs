-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_LPL_STD_COVERAGE

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_LPL_STD_COVERAGE
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_LPL_STD_COVERAGE
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL_STD_COVERAGE Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/15/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STD_COVERAGE];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STD_COVERAGE]
		  (	   
			[PLCY_NBR]
			   ,[SUBID]
			   ,[NUMBER_CLAIMS_PAST_5_YRS]
			   ,[NUMBER_FACTS_RESULT_IN_CLAIM]
			   ,[NUMBER_PLAIN_PERS_INJ_PAST_YR]
			   ,[NUMBER_POTNTL_CLMS_PAST_5_YRS]
			   ,[NUMBER_SUITS_FOR_FEES_2_YEARS]
			   ,[PERCENT_BILLINGS_90_DAYS_OVER]
			   ,[PERCENT_PLAIN_CASES_MASS_TORT]
			   ,[PERCENT_REVENUE_CONDOS]
			   ,[PERCENT_REVENUE_COOPS_TOWN]
			   ,[PERCENT_REVENUE_LAND_USE_DEV]
			   ,[PERCENT_REVENUE_LANDLORD_TEN]
			   ,[PERCENT_REVENUE_LOAN_WORKOUTS]
			   ,[PERCENT_REVENUE_MORTG_CONTR]
			   ,[PERCENT_REVENUE_OTHER]
			   ,[PERCENT_REVENUE_PURC_SALE_COM]
			   ,[PERCENT_REVENUE_PURC_SALE_RES]
			   ,[PERCENT_REVENUE_REAL_EST_TAX]
			   ,[PERCENT_REVENUE_TOTAL]
			   ,[FIFTEEN_YRS_ANTI_TRADE_REG]
			   ,[FIFTEEN_YRS_CORP_M_A]
			   ,[FIFTEEN_YRS_INTEL_PROP]
			   ,[FIFTEEN_YRS_INTNL_LAW]
			   ,[FIFTEEN_YRS_PL_CLASS_ACT]
			   ,[FIFTEEN_YRS_PL_LEGAL_MALPRAC]
			   ,[FIFTEEN_YRS_PL_MED_MAL]
			   ,[FIFTEEN_YRS_RE_COMM]
			   ,[FIFTEEN_YRS_TAX_OPS]
			   ,[FORTY_PERCENT_ANTI_TRADE_REG]
			   ,[FORTY_PERCENT_CORP_M_A]
			   ,[FORTY_PERCENT_INTEL_PROP]
			   ,[FORTY_PERCENT_INTNL_LAW]
			   ,[FORTY_PERCENT_PL_CLASS_ACT]
			   ,[FORTY_PERCENT_PL_LEGAL_MALPRAC]
			   ,[FORTY_PERCENT_PL_MED_MAL]
			   ,[FORTY_PERCENT_RE_COMM]
			   ,[FORTY_PERCENT_TAX_OPS]
			   ,[ADEQUATE_ENV_PRO_NO_TO_ALL]
			   ,[ADEQUATE_ENV_PRO_YES_TO_ALL]
			   ,[ANY_CLAIMS_PAST_YRS_GT_100000]
			   ,[ANY_LAWYER_FID_OTHER_THAN_NFP]
			   ,[ANY_LAWYER_SER_OTHER_THAN_NFP]
			   ,[CANCELLATION_EXP_PROF_LIAB]
			   ,[CANCELLATION_REASONS]
			   ,[CANCELLED_NON_REN_PAST_5_YRS]
			   ,[CHANGE_IN_OPERATIONS_5_YRS]
			   ,[CLAIMS_ELABORATION_COMMENTS1]
			   ,[CLAIMS_ELABORATION_COMMENTS2]
			   ,[CLAIMS_ELABORATION_COMMENTS3]
			   ,[CLAIMS_ELABORATION_COMMENTS4]
			   ,[CLAIMS_ELABORATION_COMMENTS5]
			   ,[CLAIMS_ELABORATION_COMMENTS6]
			   ,[CLAIMS_ELABORATION_COMMENTS7]
			   ,[CLAIMS_ELABORATION_COMMENTS8]
			   ,[CLAIMS_ELABORATION_COMMENTS9]
			   ,[CLAIMS_ELABORATION_REF_TRIGGER]
			   ,[CLIENT_REVIEW_ECO_RISKS]
			   ,[CONTINUOUSLY_CARRIED_PROF_LIAB]
			   ,[CORPORATE_ENTITY_VIO_ENV_LAW]
			   ,[COVERAGE_ELABORATION_COM1]
			   ,[COVERAGE_ELABORATION_COM2]
			   ,[COVERAGE_ELABORATION_COM3]
			   ,[COVERAGE_ELABORATION_COM4]
			   ,[COVERAGE_ELABORATION_COM5]
			   ,[COVERAGE_ELABORATION_COM6]
			   ,[COVERAGE_ELABORATION_COM7]
			   ,[COVERAGE_ELABORATION_COM8]
			   ,[COVERAGE_ELABORATION_COM9]
			   ,[COVERAGE_ELABORATION_REF]
			   ,[DEFENSE_EXP_TREAT_LIMIT]
			   ,[DEFENSE_EXP_TREAT_RETENTION]
			   ,[FOR_FINANCIAL_INST_ANY_LITIG]
			   ,[FULL_TIME_NUMBER_LAWYERS]
			   ,[INVESTIGATION_RISKS_BEFORE_RES]
			   ,[LEGAL_SERVICES_REP_10_PERC]
			   ,[MAINTAINS_ADEQUATE_DOCKET_CON]
			   ,[MAINTAINS_ADEQUATE_CONFLICT_IN]
			   ,[MEMBER_CLIENT_DEC_INSOLVENT]
			   ,[MEMBER_PERFORMED_OTHER_SERV]
			   ,[MEMBER_SERVED_INTERNAL_COMM]
			   ,[MINIMUM_RETENTION]
			   ,[NUM_FULL_TIME_LAW_0_TO_6_MON]
			   ,[NUM_FULL_TIME_LAW_18_TO_30_MON]
			   ,[NUM_FULL_TIME_LAW_30_TO_42_MON]
			   ,[NUM_FULL_TIME_LAW_42_TO_54_MON]
			   ,[NUM_FULL_TIME_LAW_GT_54_MON]
			   ,[NUM_FULL_TIME_LAW_6_TO_18_MON]
			   ,[NUM_PART_TIME_LAW_0_TO_6_MON]
			   ,[NUM_PART_TIME_LAW_18_TO_30_MON]
			   ,[NUM_PART_TIME_LAW_30_TO_42_MON]
			   ,[NUM_PART_TIME_LAW_42_TO_54_MON]
			   ,[NUM_PART_TIME_LAW_GT_54_MON]
			   ,[NUM_PART_TIME_LAW_6_TO_18_MON]
			   ,[PART_TIME_NUMBER_LAWYERS]
			   ,[PCM_LIMIT]
			   ,[PCM_SHARED_AGGREGATE_LIMIT]
			   ,[POLICY_DATE_RETROACTIVE]
			   ,[PROPERTY_OWNED_LIKELY_CONT]
			   ,[PROPERTY_OWNED_NEAR_ECOLOG]
			   ,[TIMESTAMP]
			   ,[TOTAL_REVENUE_2ND_PRIOR_YEAR]
			   ,[TOTAL_REVENUE_CURRENT_YEAR]
			   ,[TOTAL_REVENUE_PRIOR_YEAR]
			   ,[TYPE_BUSINESS_ENV_PROBLEMS]
			   ,[USES_APPROPRIATE_ENGAGE_MECH]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			)
		SELECT 

			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[LPLSTDCOVERAGE_SUBID] AS SUBID
			, st.[NUMBER_CLAIMS_PAST_5_YRS]
			, st.[NUMBER_FACTS_RESULT_IN_CLAIM]
			, st.[NUMBER_PLAIN_PERS_INJ_PAST_YR]
			, st.[NUMBER_POTNTL_CLMS_PAST_5_YRS]
			, st.[NUMBER_SUITS_FOR_FEES_2_YEARS]
			, st.[PERCENT_BILLINGS_90_DAYS_OVER]
			, st.[PERCENT_PLAIN_CASES_MASS_TORT]
			, st.[PERCENT_REVENUE_CONDOS]
			, st.[PERCENT_REVENUE_COOPS_TOWN]
			, st.[PERCENT_REVENUE_LAND_USE_DEV]
			, st.[PERCENT_REVENUE_LANDLORD_TEN]
			, st.[PERCENT_REVENUE_LOAN_WORKOUTS]
			, st.[PERCENT_REVENUE_MORTG_CONTR]
			, st.[PERCENT_REVENUE_OTHER]
			, st.[PERCENT_REVENUE_PURC_SALE_COM]
			, st.[PERCENT_REVENUE_PURC_SALE_RES]
			, st.[PERCENT_REVENUE_REAL_EST_TAX]
			, st.[PERCENT_REVENUE_TOTAL]
			, st.[FIFTEEN_YRS_ANTI_TRADE_REG]
			, st.[FIFTEEN_YRS_CORP_M_A]
			, st.[FIFTEEN_YRS_INTEL_PROP]
			, st.[FIFTEEN_YRS_INTNL_LAW]
			, st.[FIFTEEN_YRS_PL_CLASS_ACT]
			, st.[FIFTEEN_YRS_PL_LEGAL_MALPRAC]
			, st.[FIFTEEN_YRS_PL_MED_MAL]
			, st.[FIFTEEN_YRS_RE_COMM]
			, st.[FIFTEEN_YRS_TAX_OPS]
			, st.[FORTY_PERCENT_ANTI_TRADE_REG]
			, st.[FORTY_PERCENT_CORP_M_A]
			, st.[FORTY_PERCENT_INTEL_PROP]
			, st.[FORTY_PERCENT_INTNL_LAW]
			, st.[FORTY_PERCENT_PL_CLASS_ACT]
			, st.[FORTY_PERCENT_PL_LEGAL_MALPRAC]
			, st.[FORTY_PERCENT_PL_MED_MAL]
			, st.[FORTY_PERCENT_RE_COMM]
			, st.[FORTY_PERCENT_TAX_OPS]
			, st.[ADEQUATE_ENV_PRO_NO_TO_ALL]
			, st.[ADEQUATE_ENV_PRO_YES_TO_ALL]
			, st.[ANY_CLAIMS_PAST_YRS_GT_100000]
			, st.[ANY_LAWYER_FID_OTHER_THAN_NFP]
			, st.[ANY_LAWYER_SER_OTHER_THAN_NFP]
			, st.[CANCELLATION_EXP_PROF_LIAB]
			, st.[CANCELLATION_REASONS]
			, st.[CANCELLED_NON_REN_PAST_5_YRS]
			, st.[CHANGE_IN_OPERATIONS_5_YRS]
			, st.[CLAIMS_ELABORATION_COMMENTS1]
			, st.[CLAIMS_ELABORATION_COMMENTS2]
			, st.[CLAIMS_ELABORATION_COMMENTS3]
			, st.[CLAIMS_ELABORATION_COMMENTS4]
			, st.[CLAIMS_ELABORATION_COMMENTS5]
			, st.[CLAIMS_ELABORATION_COMMENTS6]
			, st.[CLAIMS_ELABORATION_COMMENTS7]
			, st.[CLAIMS_ELABORATION_COMMENTS8]
			, st.[CLAIMS_ELABORATION_COMMENTS9]
			, st.[CLAIMS_ELABORATION_REF_TRIGGER]
			, st.[CLIENT_REVIEW_ECO_RISKS]
			, st.[CONTINUOUSLY_CARRIED_PROF_LIAB]
			, st.[CORPORATE_ENTITY_VIO_ENV_LAW]
			, st.[COVERAGE_ELABORATION_COM1]
			, st.[COVERAGE_ELABORATION_COM2]
			, st.[COVERAGE_ELABORATION_COM3]
			, st.[COVERAGE_ELABORATION_COM4]
			, st.[COVERAGE_ELABORATION_COM5]
			, st.[COVERAGE_ELABORATION_COM6]
			, st.[COVERAGE_ELABORATION_COM7]
			, st.[COVERAGE_ELABORATION_COM8]
			, st.[COVERAGE_ELABORATION_COM9]
			, st.[COVERAGE_ELABORATION_REF]
			, st.[DEFENSE_EXP_TREAT_LIMIT]
			, st.[DEFENSE_EXP_TREAT_RETENTION]
			, st.[FOR_FINANCIAL_INST_ANY_LITIG]
			, st.[FULL_TIME_NUMBER_LAWYERS]
			, st.[INVESTIGATION_RISKS_BEFORE_RES]
			, st.[LEGAL_SERVICES_REP_10_PERC]
			, st.[MAINTAINS_ADEQUATE_DOCKET_CON]
			, st.[MAINTAINS_ADEQUATE_CONFLICT_IN]
			, st.[MEMBER_CLIENT_DEC_INSOLVENT]
			, st.[MEMBER_PERFORMED_OTHER_SERV]
			, st.[MEMBER_SERVED_INTERNAL_COMM]
			, st.[MINIMUM_RETENTION]
			, st.[NUM_FULL_TIME_LAW_0_TO_6_MON]
			, st.[NUM_FULL_TIME_LAW_18_TO_30_MON]
			, st.[NUM_FULL_TIME_LAW_30_TO_42_MON]
			, st.[NUM_FULL_TIME_LAW_42_TO_54_MON]
			, st.[NUM_FULL_TIME_LAW_GT_54_MON]
			, st.[NUM_FULL_TIME_LAW_6_TO_18_MON]
			, st.[NUM_PART_TIME_LAW_0_TO_6_MON]
			, st.[NUM_PART_TIME_LAW_18_TO_30_MON]
			, st.[NUM_PART_TIME_LAW_30_TO_42_MON]
			, st.[NUM_PART_TIME_LAW_42_TO_54_MON]
			, st.[NUM_PART_TIME_LAW_GT_54_MON]
			, st.[NUM_PART_TIME_LAW_6_TO_18_MON]
			, st.[PART_TIME_NUMBER_LAWYERS]
			, st.[PCM_LIMIT]
			, st.[PCM_SHARED_AGGREGATE_LIMIT]
			, st.[POLICY_DATE_RETROACTIVE]
			, st.[PROPERTY_OWNED_LIKELY_CONT]
			, st.[PROPERTY_OWNED_NEAR_ECOLOG]
			, st.[TIMESTAMP]
			, st.[TOTAL_REVENUE_2ND_PRIOR_YEAR]
			, st.[TOTAL_REVENUE_CURRENT_YEAR]
			, st.[TOTAL_REVENUE_PRIOR_YEAR]
			, st.[TYPE_BUSINESS_ENV_PROBLEMS]
			, st.[USES_APPROPRIATE_ENGAGE_MECH]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]

		FROM [AW_SRC].[darwin].[DW_POLICY_LPL_STD_COVERAGE] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.LPLSTDCOVERAGE_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
				FROM  [AW_SRC].[darwin].[DW_POLICY_LPL_STD_COVERAGE] y
				WHERE st.LPLSTDCOVERAGE_SUBID = y.LPLSTDCOVERAGE_SUBID 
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
     
