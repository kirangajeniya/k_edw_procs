-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SPPL_COVERAGES2

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES2
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_POLICY_SPPL_COVERAGES2
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_SPPL_COVERAGES2 Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		07/28/2015	 Edwin I		 Initial version.  
	**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
	**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

	********************************************************************************************************************/
     	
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL_COVERAGES2];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL_COVERAGES2]
		     (
					[PLCY_NBR]
		           ,[SUBID]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
		           ,[TIMESTAMP]
		           ,[ARE_25_PERCENT_LOAN_ORIGINATE]
		           ,[ARE_BACKGR_CHECK_PRIOR_HIRE]
		           ,[BUSINESS_2_A_ORG_STRUCTURE]
		           ,[BUSINESS_2_B_EMPLOYEE_EVAL]
		           ,[BUSINESS_2_C_SYSTEMS_ANALYSIS]
		           ,[BUSINESS_2_D_LONG_RANGE_PLAN]
		           ,[BUSINESS_2_E_MARKETING]
		           ,[BUSINESS_2_F_MERGERS]
		           ,[BUSINESS_2_G_BUS_STRATEGY]
		           ,[BUSINESS_2_H_OUTSOURCING]
		           ,[BUSINESS_2_I_INVESTMENTS]
		           ,[BUSINESS_2_J_LEVERAGE_BUY_OUTS]
		           ,[BUSINESS_2_K_RISK_MANAGEMENT]
		           ,[BUSINESS_2_L_GROUP_BENEFIT_PL]
		           ,[BUSINESS_2_M_DATA_PROCESSING]
		           ,[BUSINESS_2_N_PRODUCT_DEVELOP]
		           ,[BUSINESS_2_O_TAXES]
		           ,[BUSINESS_2_P_PUBLIC_RELATIONS]
		           ,[BUSINESS_2_Q_OTHER]
		           ,[CANCELLATION_REASONS]
		           ,[CANCELLED_NON_RENEWED_PAST]
		           ,[CLAIMS_FREE_VERIFIED_LOSS_RUNS]
		           ,[DO_ALL_SUPER_REC_HARASS_TRAIN]
		           ,[DOES_APPL_DIST_WRIT_HANDBOOK]
		           ,[DOES_APPL_HAVE_AT_WILL_EMPLOY]
		           ,[DOES_APPL_HAVE_HR_DEPARTMENT]
		           ,[DOES_APPL_HAVE_WRIT_PROC_COMP]
		           ,[DOES_APPL_HAVE_WRIT_PROC_DISC]
		           ,[DOES_APPL_HAVE_WRIT_PROC_EVAL]
		           ,[DOES_APPL_HAVE_WRIT_PROC_INTE]
		           ,[DOES_APPL_OWN_CLIENT_PROP]
		           ,[DOES_APPL_PROVIDE_FUND_MORTG]
		           ,[DOES_APPL_USE_WRIT_EMP_APPL]
		           ,[DOES_EACH_EMPLOYEE_SIGN_ACK]
		           ,[DOES_INDIVIDUAL_HAVE_HR_TRAIN]
		           ,[EPL_ELABORATION_COMMENTS1]
		           ,[EPL_ELABORATION_COMMENTS2]
		           ,[EPL_ELABORATION_COMMENTS3]
		           ,[EPL_ELABORATION_COMMENTS4]
		           ,[EPL_ELABORATION_COMMENTS5]
		           ,[EPL_ELABORATION_COMMENTS6]
		           ,[EPL_ELABORATION_COMMENTS7]
		           ,[EPL_ELABORATION_COMMENTS8]
		           ,[EPL_ELABORATION_COMMENTS9]
		           ,[EPL_ELABORATION_REFERRAL_TRIG]
		           ,[FULFILL_SERV_2_A_CONSOLIDATOR]
		           ,[FULFILL_SERV_2_B_CUSTOM_BROKE]
		           ,[FULFILL_SERV_2_C_FREIGHT_FOR]
		           ,[FULFILL_SERV_2_D_WAREHOUSING]
		           ,[FULFILL_SERV_2_E_CARRIER]
		           ,[FULFILL_SERV_2_F_DIVERSE_LOG]
		           ,[FULFILL_SERV_2_G_COMPUTER_MAIN]
		           ,[FULFILL_SERV_2_H_COMP_TECH_SUP]
		           ,[FULFILL_SERV_2_I_CUST_SOFT_DEV]
		           ,[FULFILL_SERV_2_J_PRE_SOFT_DEV]
		           ,[FULFILL_SERV_2_K_DATA_PROCESS]
		           ,[FULFILL_SERV_2_L_INTERNET_PORT]
		           ,[FULFILL_SERV_2_M_ONLINE_EXCH]
		           ,[FULFILL_SERV_2_N_TECH_SYS_ENG]
		           ,[FULFILL_SERV_2_O_TECH_SYS_INT]
		           ,[FULFILL_SERV_2_P_WEB_HOSTING]
		           ,[FULFILL_SERV_2_Q_WEB_DESIGN]
		           ,[FULFILL_SERV_2_R_OTHER]
		           ,[FULFILL_SERV_3_A_WITHIN_ONE_ST]
		           ,[FULFILL_SERV_3_B_INTERSTATE]
		           ,[FULFILL_SERV_3_C_INTERNATIONAL]
		           ,[FULFILL_SERV_4_A_GENERAL_FRE]
		           ,[FULFILL_SERV_4_B_HIGH_VAL_FRE]
		           ,[FULFILL_SERV_4_C_HAZARD_WASTE]
		           ,[FULFILL_SERV_4_D_EXPEDITE_SHIP]
		           ,[HAS_LEGAL_COUNSEL_REV_HR_POL]
		           ,[HAVE_ANY_CLAIMS_BEEN_MADE]
		           ,[IF_NO_HR_INDIV_ASS_MAN_HR_FUN]
		           ,[IN_PAST_18_MON_REP_PROP_SALE]
		           ,[IS_APPL_SELLER_FOR_FNMA_GNMA]
		           ,[MORTGAGE_2_A_RESIDENTIAL_PROP]
		           ,[MORTGAGE_2_B_INCOME_PROP]
		           ,[MORTGAGE_2_C_REVERSE_MORT]
		           ,[MORTGAGE_2_D_CONDOMINIUMS]
		           ,[MORTGAGE_2_E_APARTMENT_COMP]
		           ,[MORTGAGE_2_F_SHOPPING_CENTER]
		           ,[MORTGAGE_2_G_MOTELS_HOTELS]
		           ,[MORTGAGE_2_H_INDUSTRIAL_BUILD]
		           ,[MORTGAGE_2_I_OTHER]
		           ,[NUMBER_FACTS_RESULT_IN_CLAIMS]
		           ,[NUMBER_OF_FULL_TIME_EMPLOYEES]
		           ,[NUMBER_OF_PART_TIME_EMPLOYEES]
		           ,[NUMBER_POTENTIAL_CLAIM_NOTICES]
		           ,[PROPERTY_3_A_RESIDENTIAL_SALES]
		           ,[PROPERTY_3_B_COMMERCIAL_SALES]
		           ,[PROPERTY_3_C_VACANT_LAND_RES]
		           ,[PROPERTY_3_D_PROP_FEES_RES]
		           ,[PROPERTY_3_E_PROP_FEES_COM]
		           ,[PROPERTY_3_F_PROP_FEES_FIN_INS]
		           ,[PROPERTY_3_G_FARM_MAN_FEES]
		           ,[PROPERTY_3_H_REAL_EST_FEES_RES]
		           ,[PROPERTY_3_I_REAL_EST_FEES_COM]
		           ,[PROPERTY_3_J_REAL_EST_CONSULT]
		           ,[PROPERTY_3_K_REAL_EST_MORTG]
		           ,[PROPERTY_3_L_REFERRAL_FEES]
		           ,[PROPERTY_3_M_OTHER]
		           ,[TOTAL_NUM_NON_PROF_SUPP_FULL]
		           ,[TOTAL_NUM_NON_PROF_SUPP_PART]
		           ,[TOTAL_NUMBER_OF_EMPLOYEES]
			)
		SELECT 
		
			  att_plcy.PLCY_NBR
			, st.[SPPL_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[ARE_25_PERCENT_LOAN_ORIGINATE]
			, st.[ARE_BACKGR_CHECK_PRIOR_HIRE]
			, st.[BUSINESS_2_A_ORG_STRUCTURE]
			, st.[BUSINESS_2_B_EMPLOYEE_EVAL]
			, st.[BUSINESS_2_C_SYSTEMS_ANALYSIS]
			, st.[BUSINESS_2_D_LONG_RANGE_PLAN]
			, st.[BUSINESS_2_E_MARKETING]
			, st.[BUSINESS_2_F_MERGERS]
			, st.[BUSINESS_2_G_BUS_STRATEGY]
			, st.[BUSINESS_2_H_OUTSOURCING]
			, st.[BUSINESS_2_I_INVESTMENTS]
			, st.[BUSINESS_2_J_LEVERAGE_BUY_OUTS]
			, st.[BUSINESS_2_K_RISK_MANAGEMENT]
			, st.[BUSINESS_2_L_GROUP_BENEFIT_PL]
			, st.[BUSINESS_2_M_DATA_PROCESSING]
			, st.[BUSINESS_2_N_PRODUCT_DEVELOP]
			, st.[BUSINESS_2_O_TAXES]
			, st.[BUSINESS_2_P_PUBLIC_RELATIONS]
			, st.[BUSINESS_2_Q_OTHER]
			, st.[CANCELLATION_REASONS]
			, st.[CANCELLED_NON_RENEWED_PAST]
			, st.[CLAIMS_FREE_VERIFIED_LOSS_RUNS]
			, st.[DO_ALL_SUPER_REC_HARASS_TRAIN]
			, st.[DOES_APPL_DIST_WRIT_HANDBOOK]
			, st.[DOES_APPL_HAVE_AT_WILL_EMPLOY]
			, st.[DOES_APPL_HAVE_HR_DEPARTMENT]
			, st.[DOES_APPL_HAVE_WRIT_PROC_COMP]
			, st.[DOES_APPL_HAVE_WRIT_PROC_DISC]
			, st.[DOES_APPL_HAVE_WRIT_PROC_EVAL]
			, st.[DOES_APPL_HAVE_WRIT_PROC_INTE]
			, st.[DOES_APPL_OWN_CLIENT_PROP]
			, st.[DOES_APPL_PROVIDE_FUND_MORTG]
			, st.[DOES_APPL_USE_WRIT_EMP_APPL]
			, st.[DOES_EACH_EMPLOYEE_SIGN_ACK]
			, st.[DOES_INDIVIDUAL_HAVE_HR_TRAIN]
			, st.[EPL_ELABORATION_COMMENTS1]
			, st.[EPL_ELABORATION_COMMENTS2]
			, st.[EPL_ELABORATION_COMMENTS3]
			, st.[EPL_ELABORATION_COMMENTS4]
			, st.[EPL_ELABORATION_COMMENTS5]
			, st.[EPL_ELABORATION_COMMENTS6]
			, st.[EPL_ELABORATION_COMMENTS7]
			, st.[EPL_ELABORATION_COMMENTS8]
			, st.[EPL_ELABORATION_COMMENTS9]
			, st.[EPL_ELABORATION_REFERRAL_TRIG]
			, st.[FULFILL_SERV_2_A_CONSOLIDATOR]
			, st.[FULFILL_SERV_2_B_CUSTOM_BROKE]
			, st.[FULFILL_SERV_2_C_FREIGHT_FOR]
			, st.[FULFILL_SERV_2_D_WAREHOUSING]
			, st.[FULFILL_SERV_2_E_CARRIER]
			, st.[FULFILL_SERV_2_F_DIVERSE_LOG]
			, st.[FULFILL_SERV_2_G_COMPUTER_MAIN]
			, st.[FULFILL_SERV_2_H_COMP_TECH_SUP]
			, st.[FULFILL_SERV_2_I_CUST_SOFT_DEV]
			, st.[FULFILL_SERV_2_J_PRE_SOFT_DEV]
			, st.[FULFILL_SERV_2_K_DATA_PROCESS]
			, st.[FULFILL_SERV_2_L_INTERNET_PORT]
			, st.[FULFILL_SERV_2_M_ONLINE_EXCH]
			, st.[FULFILL_SERV_2_N_TECH_SYS_ENG]
			, st.[FULFILL_SERV_2_O_TECH_SYS_INT]
			, st.[FULFILL_SERV_2_P_WEB_HOSTING]
			, st.[FULFILL_SERV_2_Q_WEB_DESIGN]
			, st.[FULFILL_SERV_2_R_OTHER]
			, st.[FULFILL_SERV_3_A_WITHIN_ONE_ST]
			, st.[FULFILL_SERV_3_B_INTERSTATE]
			, st.[FULFILL_SERV_3_C_INTERNATIONAL]
			, st.[FULFILL_SERV_4_A_GENERAL_FRE]
			, st.[FULFILL_SERV_4_B_HIGH_VAL_FRE]
			, st.[FULFILL_SERV_4_C_HAZARD_WASTE]
			, st.[FULFILL_SERV_4_D_EXPEDITE_SHIP]
			, st.[HAS_LEGAL_COUNSEL_REV_HR_POL]
			, st.[HAVE_ANY_CLAIMS_BEEN_MADE]
			, st.[IF_NO_HR_INDIV_ASS_MAN_HR_FUN]
			, st.[IN_PAST_18_MON_REP_PROP_SALE]
			, st.[IS_APPL_SELLER_FOR_FNMA_GNMA]
			, st.[MORTGAGE_2_A_RESIDENTIAL_PROP]
			, st.[MORTGAGE_2_B_INCOME_PROP]
			, st.[MORTGAGE_2_C_REVERSE_MORT]
			, st.[MORTGAGE_2_D_CONDOMINIUMS]
			, st.[MORTGAGE_2_E_APARTMENT_COMP]
			, st.[MORTGAGE_2_F_SHOPPING_CENTER]
			, st.[MORTGAGE_2_G_MOTELS_HOTELS]
			, st.[MORTGAGE_2_H_INDUSTRIAL_BUILD]
			, st.[MORTGAGE_2_I_OTHER]
			, st.[NUMBER_FACTS_RESULT_IN_CLAIMS]
			, st.[NUMBER_OF_FULL_TIME_EMPLOYEES]
			, st.[NUMBER_OF_PART_TIME_EMPLOYEES]
			, st.[NUMBER_POTENTIAL_CLAIM_NOTICES]
			, st.[PROPERTY_3_A_RESIDENTIAL_SALES]
			, st.[PROPERTY_3_B_COMMERCIAL_SALES]
			, st.[PROPERTY_3_C_VACANT_LAND_RES]
			, st.[PROPERTY_3_D_PROP_FEES_RES]
			, st.[PROPERTY_3_E_PROP_FEES_COM]
			, st.[PROPERTY_3_F_PROP_FEES_FIN_INS]
			, st.[PROPERTY_3_G_FARM_MAN_FEES]
			, st.[PROPERTY_3_H_REAL_EST_FEES_RES]
			, st.[PROPERTY_3_I_REAL_EST_FEES_COM]
			, st.[PROPERTY_3_J_REAL_EST_CONSULT]
			, st.[PROPERTY_3_K_REAL_EST_MORTG]
			, st.[PROPERTY_3_L_REFERRAL_FEES]
			, st.[PROPERTY_3_M_OTHER]
			, st.[TOTAL_NUM_NON_PROF_SUPP_FULL]
			, st.[TOTAL_NUM_NON_PROF_SUPP_PART]
			, st.[TOTAL_NUMBER_OF_EMPLOYEES]
		
		FROM [AW_SRC].[darwin].[DW_POLICY_SPPL_COVERAGES2] as st
									
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.SPPL_SUBID
					AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
				st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_SPPL_COVERAGES2] y
						WHERE st.SPPL_SUBID = y.SPPL_SUBID 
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
     
