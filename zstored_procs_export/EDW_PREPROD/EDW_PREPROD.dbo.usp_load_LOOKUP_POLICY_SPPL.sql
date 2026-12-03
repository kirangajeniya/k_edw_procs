-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SPPL

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SPPL
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_SPPL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_SPPL Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL];

 
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SPPL]
		    (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[LIMIT_PROF_LIAB_EACH_CLAIM]
			   ,[LIMIT_PROF_LIAB_ALL_CLAIMS]
			   ,[LIMIT_EPL_EACH_CLAIM]
			   ,[LIMIT_EPL_ALL_CLAIMS]
			   ,[LIMIT_PROF_LIAB_PUNITIVE]
			   ,[LIMIT_EPL_PUNITIVE]
			   ,[RETENTION_PROF_LIAB]
			   ,[RETENTION_EPL]
			   ,[TOTAL_REVENUES]
			   ,[NUMBER_OF_EMPLOYEES]
			   ,[EO_PREMIUM]
			   ,[EPL_PREMIUM]
			   ,[ACCEPT_COMMISSIONS_FROM_COMP]
			   ,[BILLING_A_FEES_CONTINGENT_COLL]
			   ,[BILLING_B_DEBT_PURCH_CLIENT]
			   ,[BILLING_C_FACT_ACCT_RECEIVED]
			   ,[BUSINESS_A_METHODS_FINANCING]
			   ,[BUSINESS_B_MANAGE_TRUST_FUNDS]
			   ,[BUSINESS_C_MERGERS_ACQUISITION]
			   ,[BUSINESS_D_COMPANY_VALUATIONS]
			   ,[BUSINESS_E_ENVIORNMENT_CONSULT]
			   ,[BUSINESS_ADDRESS_1]
			   ,[BUSINESS_ADDRESS_2]
			   ,[BUSINESS_ADDRESS_CITY]
			   ,[BUSINESS_ADDRESS_STATE]
			   ,[BUSINESS_ADDRESS_ZIP_CODE]
			   ,[BUSINESS_LEGAL_NAME]
			   ,[BUSINESS_NAME]
			   ,[BUSINESS_PRIMARY_PHONE_NUMBER]
			   ,[BUSINESS_TAX_ID]
			   ,[COMPUTER_A_WRITTEN_CONTRACTS]
			   ,[COMPUTER_B_CONTRACTS_REV_LEGAL]
			   ,[COMPUTER_2_A_PROC_CUSTOMER_ACC]
			   ,[COMPUTER_2_B_SIGNOFF_BY_CLIENT]
			   ,[COMPUTER_2_C_FINAL_ACCEPT_LETT]
			   ,[COVERAGE_SPECIFICALLY_REQUIRED]
			   ,[DEFENSE_EXPENSE_TREATMENT]
			   ,[DO_ALL_APPL_ADVER_COMPLY_RESPA]
			   ,[DOES_APPL_DER_FEES_CANDIDATE]
			   ,[DOES_ANY_BANK_OWN_INT_APPL]
			   ,[DOES_APPL_HAVE_FRANCHISE_DISC]
			   ,[DOES_APPL_HAVE_OPS_OUT_STATE]
			   ,[DOES_APPL_PUBLIC_ADJUST_SERV]
			   ,[DOES_APPL_OWN_FRANCHISES_SOLD]
			   ,[DOES_APPL_UTILIZE_THIRD_PARTY]
			   ,[EPL_COVERAGE_OPTIONS]
			   ,[EPL_DEFENSE_EXPENSE_TREATMENT]
			   ,[EPL_EMPLOYEE_GROUP]
			   ,[EPL_LIMIT]
			   ,[EPL_MINIMUM_RETENTION]
			   ,[EPL_PUNITIVE_DAMAGES]
			   ,[EPL_RETENTION]
			   ,[EPL_RETROACTIVE_DATE]
			   ,[EPL_RETROACTIVE_DATE_OPTIONS]
			   ,[EPL_THIRD_PARTY_LIAB_PURCHASED]
			   ,[EXPIRING_CVG]
			   ,[FULFILL_SERV_A_BROKERAGE]
			   ,[FULFILL_SERV_B_FREIGHT_FORWARD]
			   ,[FULFILL_SERV_C_MARITIME_CARR]
			   ,[FULL_SERVICE_CONTENT_ONLY]
			   ,[GROUP_BENEFIT_A_INVEST_ADVICE]
			   ,[GROUP_BENEFIT_B_OWN_PREF_PROV]
			   ,[GROUP_BENEFIT_C_INS_CAPTIVE]
			   ,[HAS_APPL_EVER_LOST_LENDER_APPR]
			   ,[IS_APPL_APPROVED_BY_HUD]
			   ,[IS_APPL_CONTROL_MARITIME_CARR]
			   ,[IS_APPL_REQUESTING_SHARED_LMT]
			   ,[LIMITS_ELABORATION_COM1]
			   ,[LIMITS_ELABORATION_COM2]
			   ,[LIMITS_ELABORATION_COM3]
			   ,[LIMITS_ELABORATION_COM4]
			   ,[LIMITS_ELABORATION_COM5]
			   ,[LIMITS_ELABORATION_COM6]
			   ,[LIMITS_ELABORATION_COM7]
			   ,[LIMITS_ELABORATION_COM8]
			   ,[LIMITS_ELABORATION_COM9]
			   ,[LIMITS_ELABORATION_REF_TRIG]
			   ,[MORTGAGE_A_MORTGAGE_COMPANY]
			   ,[MORTGAGE_B_SAVINGS_AND_LOAN]
			   ,[MORTGAGE_C_FED_SAVINGS_BANK]
			   ,[MORTGAGE_D_COMMERCIAL_BANK]
			   ,[MORTGAGE_E_LIFE_INSURANCE_COMP]
			   ,[OFFER_TOURS_CATERED_STUDENTS]
			   ,[POLICY_AGGREGATE_LIMIT]
			   ,[POLICY_NYFTZ_APPLIES]
			   ,[POLICY_NYFTZ_CLASS_CODE]
			   ,[PROFESSIONAL_CLASS_SEARCH]
			   ,[PROFESSIONAL_CLASS_SEARCH_RES]
			   ,[PROF_LIAB_MINIMUM_RETENTION]
			   ,[PROF_LIAB_PUNITIVE_DAMAGES]
			   ,[PROF_LIAB_RETENTION]
			   ,[PROF_LIAB_RETENTION_TARG_LOOK]
			   ,[PROF_LIAB_RETRO_DATE]
			   ,[PROF_LIAB_RETRO_DATE_OPTIONS]
			   ,[PROF_LIAB_SPLIT_LIMIT]
			   ,[PROPERTY_A_REAL_ESTATE_DEV]
			   ,[PROPERTY_B_CONSTRUCT_MANAGE]
			   ,[PROPERTY_C_MORTGAGE_BROKERAGE]
			   ,[PROPERTY_D_BUS_OPP_BROKERAGE]
			   ,[PROPERTY_E_ORIGIN_GROUP_INV]
			   ,[PROPERTY_F_PROPERTY_INSPECTION]
			   ,[PROPERTY_2_A_BOUGHT_OR_SOLD]
			   ,[PROPERTY_2_B_MANAGED]
			   ,[PROVIDE_SERVICES_RELATED_AUTO]
			   ,[PROVIDE_SERVICES_TO_GOVERNMENT]
			   ,[PROVIDE_SERVICES_PROF_EMP_ORG]
			   ,[PURCHASE_OWNERSHIP_LIFE_INS]
			   ,[EFFECTIVE_DATE]
			   ,[EXPIRATION_DATE]
			   ,[WORKPLACE_HELPLINE]
			   ,[YEAR_OF_ESTABLISHMENT]
			   ,[YEARS_OF_PRIOR_ACTS]
			   ,[YEARS_OF_PRIOR_ACTS_MIN]
			   ,[YEARS_OF_PRIOR_ACTS_MAX]
			   ,[YEARSPRIORACTS_FACTOR_EO]
			   ,[YEARSPRIORACTS_FACTOR_EPL]
			)
		SELECT 
		    att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[SPPL_SUBID] AS SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[LIMIT_PROF_LIAB_EACH_CLAIM]
		      , st.[LIMIT_PROF_LIAB_ALL_CLAIMS]
		      , st.[LIMIT_EPL_EACH_CLAIM]
		      , st.[LIMIT_EPL_ALL_CLAIMS]
		      , st.[LIMIT_PROF_LIAB_PUNITIVE]
		      , st.[LIMIT_EPL_PUNITIVE]
		      , st.[RETENTION_PROF_LIAB]
		      , st.[RETENTION_EPL]
		      , st.[TOTAL_REVENUES]
		      , st.[NUMBER_OF_EMPLOYEES]
		      , st.[EO_PREMIUM]
		      , st.[EPL_PREMIUM]
		      , st.[ACCEPT_COMMISSIONS_FROM_COMP]
		      , st.[BILLING_A_FEES_CONTINGENT_COLL]
		      , st.[BILLING_B_DEBT_PURCH_CLIENT]
		      , st.[BILLING_C_FACT_ACCT_RECEIVED]
		      , st.[BUSINESS_A_METHODS_FINANCING]
		      , st.[BUSINESS_B_MANAGE_TRUST_FUNDS]
		      , st.[BUSINESS_C_MERGERS_ACQUISITION]
		      , st.[BUSINESS_D_COMPANY_VALUATIONS]
		      , st.[BUSINESS_E_ENVIORNMENT_CONSULT]
		      , st.[BUSINESS_ADDRESS_1]
		      , st.[BUSINESS_ADDRESS_2]
		      , st.[BUSINESS_ADDRESS_CITY]
		      , st.[BUSINESS_ADDRESS_STATE]
		      , st.[BUSINESS_ADDRESS_ZIP_CODE]
		      , st.[BUSINESS_LEGAL_NAME]
		      , st.[BUSINESS_NAME]
		      , st.[BUSINESS_PRIMARY_PHONE_NUMBER]
		      , st.[BUSINESS_TAX_ID]
		      , st.[COMPUTER_A_WRITTEN_CONTRACTS]
		      , st.[COMPUTER_B_CONTRACTS_REV_LEGAL]
		      , st.[COMPUTER_2_A_PROC_CUSTOMER_ACC]
		      , st.[COMPUTER_2_B_SIGNOFF_BY_CLIENT]
		      , st.[COMPUTER_2_C_FINAL_ACCEPT_LETT]
		      , st.[COVERAGE_SPECIFICALLY_REQUIRED]
		      , st.[DEFENSE_EXPENSE_TREATMENT]
		      , st.[DO_ALL_APPL_ADVER_COMPLY_RESPA]
		      , st.[DOES_APPL_DER_FEES_CANDIDATE]
		      , st.[DOES_ANY_BANK_OWN_INT_APPL]
		      , st.[DOES_APPL_HAVE_FRANCHISE_DISC]
		      , st.[DOES_APPL_HAVE_OPS_OUT_STATE]
		      , st.[DOES_APPL_PUBLIC_ADJUST_SERV]
		      , st.[DOES_APPL_OWN_FRANCHISES_SOLD]
		      , st.[DOES_APPL_UTILIZE_THIRD_PARTY]
		      , st.[EPL_COVERAGE_OPTIONS]
		      , st.[EPL_DEFENSE_EXPENSE_TREATMENT]
		      , st.[EPL_EMPLOYEE_GROUP]
		      , st.[EPL_LIMIT]
		      , st.[EPL_MINIMUM_RETENTION]
		      , st.[EPL_PUNITIVE_DAMAGES]
		      , st.[EPL_RETENTION]
		      , st.[EPL_RETROACTIVE_DATE]
		      , st.[EPL_RETROACTIVE_DATE_OPTIONS]
		      , st.[EPL_THIRD_PARTY_LIAB_PURCHASED]
		      , st.[EXPIRING_CVG]
		      , st.[FULFILL_SERV_A_BROKERAGE]
		      , st.[FULFILL_SERV_B_FREIGHT_FORWARD]
		      , st.[FULFILL_SERV_C_MARITIME_CARR]
		      , st.[FULL_SERVICE_CONTENT_ONLY]
		      , st.[GROUP_BENEFIT_A_INVEST_ADVICE]
		      , st.[GROUP_BENEFIT_B_OWN_PREF_PROV]
		      , st.[GROUP_BENEFIT_C_INS_CAPTIVE]
		      , st.[HAS_APPL_EVER_LOST_LENDER_APPR]
		      , st.[IS_APPL_APPROVED_BY_HUD]
		      , st.[IS_APPL_CONTROL_MARITIME_CARR]
		      , st.[IS_APPL_REQUESTING_SHARED_LMT]
		      , st.[LIMITS_ELABORATION_COM1]
		      , st.[LIMITS_ELABORATION_COM2]
		      , st.[LIMITS_ELABORATION_COM3]
		      , st.[LIMITS_ELABORATION_COM4]
		      , st.[LIMITS_ELABORATION_COM5]
		      , st.[LIMITS_ELABORATION_COM6]
		      , st.[LIMITS_ELABORATION_COM7]
		      , st.[LIMITS_ELABORATION_COM8]
		      , st.[LIMITS_ELABORATION_COM9]
		      , st.[LIMITS_ELABORATION_REF_TRIG]
		      , st.[MORTGAGE_A_MORTGAGE_COMPANY]
		      , st.[MORTGAGE_B_SAVINGS_AND_LOAN]
		      , st.[MORTGAGE_C_FED_SAVINGS_BANK]
		      , st.[MORTGAGE_D_COMMERCIAL_BANK]
		      , st.[MORTGAGE_E_LIFE_INSURANCE_COMP]
		      , st.[OFFER_TOURS_CATERED_STUDENTS]
		      , st.[POLICY_AGGREGATE_LIMIT]
		      , st.[POLICY_NYFTZ_APPLIES]
		      , st.[POLICY_NYFTZ_CLASS_CODE]
		      , st.[PROFESSIONAL_CLASS_SEARCH]
		      , st.[PROFESSIONAL_CLASS_SEARCH_RES]
		      , st.[PROF_LIAB_MINIMUM_RETENTION]
		      , st.[PROF_LIAB_PUNITIVE_DAMAGES]
		      , st.[PROF_LIAB_RETENTION]
		      , st.[PROF_LIAB_RETENTION_TARG_LOOK]
		      , st.[PROF_LIAB_RETRO_DATE]
		      , st.[PROF_LIAB_RETRO_DATE_OPTIONS]
		      , st.[PROF_LIAB_SPLIT_LIMIT]
		      , st.[PROPERTY_A_REAL_ESTATE_DEV]
		      , st.[PROPERTY_B_CONSTRUCT_MANAGE]
		      , st.[PROPERTY_C_MORTGAGE_BROKERAGE]
		      , st.[PROPERTY_D_BUS_OPP_BROKERAGE]
		      , st.[PROPERTY_E_ORIGIN_GROUP_INV]
		      , st.[PROPERTY_F_PROPERTY_INSPECTION]
		      , st.[PROPERTY_2_A_BOUGHT_OR_SOLD]
		      , st.[PROPERTY_2_B_MANAGED]
		      , st.[PROVIDE_SERVICES_RELATED_AUTO]
		      , st.[PROVIDE_SERVICES_TO_GOVERNMENT]
		      , st.[PROVIDE_SERVICES_PROF_EMP_ORG]
		      , st.[PURCHASE_OWNERSHIP_LIFE_INS]
		      , st.[EFFECTIVE_DATE]
		      , st.[EXPIRATION_DATE]
		      , st.[WORKPLACE_HELPLINE]
		      , st.[YEAR_OF_ESTABLISHMENT]
		      , st.[YEARS_OF_PRIOR_ACTS]
		      , st.[YEARS_OF_PRIOR_ACTS_MIN]
		      , st.[YEARS_OF_PRIOR_ACTS_MAX]
		      , st.[YEARSPRIORACTS_FACTOR_EO]
		      , st.[YEARSPRIORACTS_FACTOR_EPL]

		FROM [AW_SRC].[darwin].[DW_POLICY_SPPL] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SPPL_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_SPPL] y
							WHERE st.SPPL_SUBID = y.SPPL_SUBID 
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
     
