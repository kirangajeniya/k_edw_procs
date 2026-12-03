-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ALTERIS_WATER_IMP

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_ALTERIS_WATER_IMP
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_ALTERIS_WATER_IMP
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_ALTERIS_WATER_IMP Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		08/13/2015	 Edwin I		 Initial version.  
	**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
	**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
	**		07/25/2016	 Edwin I.	8 NEW COLUMNS added to source and Lookup Tables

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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_ALTERIS_WATER_IMP];		
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_ALTERIS_WATER_IMP]
		   (	   
			    [PLCY_NBR]
		           ,[SUBID]
		           ,[EXTERNAL_SUBID]
		           ,[ISSUING_COMPANY]
		           ,[PROGRAM_IDENTIFIER]
		           ,[PROGRAM_MANAGER]
		           ,[BRANCH]
		           ,[DEPARTMENT]
		           ,[PRODUCT]
		           ,[POLICY_NO]
		           ,[EXPIRING_POLICY_NO]
		           ,[POLICY_ID]
		           ,[POLICY_ISSUE_DATE]
		           ,[INSURED_ID]
		           ,[INSURED_NAME]
		           ,[INSURED_ADDRESS_1]
		           ,[INSURED_ADDRESS_2]
		           ,[INSURED_ADDRESS_3]
		           ,[INSURED_CITY]
		           ,[INSURED_STATE]
		           ,[INSURED_ZIP_CODE]
		           ,[INSURED_COUNTY]
		           ,[PREMIUM_LOC_STATE]
		           ,[PREMIUM_LOC_ZIP]
		           ,[SIC_CODE]
		           ,[EFFECTIVE_DATE]
		           ,[EXPIRATION_DATE]
		           ,[TRANSACTION_EFF_DATE]
		           ,[TRANSACTION_PROC_DATE]
		           ,[SUBMISSION_ENTERED_DATE]
		           ,[RETRODATE]
		           ,[TRANSACTION_CODE]
		           ,[TRANSACTION_ID]
		           ,[VOID_INDICATOR]
		           ,[CANCELLATION_TYPE]
		           ,[CANCELLATION_DATE]
		           ,[ENDORSEMENT_NO]
		           ,[ENDORSEMENT_DATE]
		           ,[ENDORSEMENT_REASON]
		           ,[COVERAGE_LAYER]
		           ,[STACKED_OVER_POLICY_NO]
		           ,[STACKED_OVER_POLICY_ID]
		           ,[ISO_CLASS_CODE]
		           ,[ISO_CLASS_DESCR]
		           ,[PENDING_LITIGATION_IND]
		           ,[ATTACHMENT_POINT]
		           ,[PRIOR_PENDING_LITIGATON_DATE]
		           ,[GROSS_WRITTEN_PREMIUM]
		           ,[PA_COMMISSION_PCT]
		           ,[PA_COMMISSION_AMT]
		           ,[SURCHARGES]
		           ,[MISC_TAXES]
		           ,[TRANS_PREMIUM]
		           ,[TOTAL_ASSETS]
		           ,[TOTAL_REVENUE]
		           ,[PUBLIC_INDICATOR]
		           ,[PRODUCER_TYPE]
		           ,[NAICS_CODE]
		           ,[DEFENSE_TYPE]
		           ,[OCCURENCE_CLAIMS_MADE_FLAG]
		           ,[PREMIUM_FINANCE]
		           ,[AUDITABLE_POLICY]
		           ,[SL_TAX_AGENT_NAME]
		           ,[SL_TAX_AGENCY]
		           ,[ST_TAX_ADDRESS]
		           ,[SL_TAX_CITY]
		           ,[SL_TAX_STATE]
		           ,[SL_TAX_ZIP_CODE]
		           ,[SL_LICENSE_NO]
		           ,[SL_NJ_TRX_NO]
		           ,[SL_NH_EMP_NO]
		           ,[UNDERWRITER_FIRST_NAME]
		           ,[UNDERWRITER_LAST_NAME]
		           ,[BROKER_NAME]
		           ,[BROKER_PHONE]
		           ,[BROKER_EMAIL]
		           ,[BILLING_FREQ]
		           ,[PROP_PREM]
		           ,[BASE_PROP_PREM]
		           ,[PROP_DEDUCTIBLE]
		           ,[PROP_SUB_NO]
		           ,[TOTAL_PROP_LIMIT]
		           ,[TOTAL_PROP_TIV]
		           ,[PROP_COMM]
		           ,[DEBRIS_REM_PREM]
		           ,[BUS_INTERR_DED]
		           ,[REAL_PROP_BLANKET_LIMIT]
		           ,[PROP_COVG_EXT_LIMIT]
		           ,[MOBILE_EQUIP_LIMIT]
		           ,[BOILER_MACH_PREM]
		           ,[EB_DEDUCTIBLE_A]
		           ,[EB_DEDUCTIBLE_B]
		           ,[EARTHQUAKE_PREM]
		           ,[FLOOD_PREM]
		           ,[RETENTION]
		           ,[REINS_LIMIT]
		           ,[PROP_REINS_Y_N]
		           ,[PROP_REINSURER]
		           ,[CEDED_PREM]
		           ,[CEDED_COMM]
		           ,[GL_PREMIUM]
		           ,[GL_AGG_LIMIT]
		           ,[GL_PROD_COMPL_OPS_LIMIT]
		           ,[PERS_AD_INJURY_LIMIT]
		           ,[GL_OCC_LIMIT]
		           ,[DAMAGE_PREM_RENT_LIMIT]
		           ,[MED_EXPENSES_LIMIT]
		           ,[EBL_RETRO_DATE]
		           ,[EBL_EACH_EMPLOYEE_LIMIT]
		           ,[EBL_AGG_LIMIT]
		           ,[HIRED_NON_OWNED_LIMIT]
		           ,[CRIME_PREM]
		           ,[EMP_THEFT_LIMIT]
		           ,[FORGERY_LIMIT]
		           ,[INSIDE_PREM_THEFT_LIMIT]
		           ,[INSIDE_PREM_ROBBERY_LIMIT]
		           ,[OUTSIDE_PREM_LIMIT]
		           ,[COMP_FRAUD_LIMIT]
		           ,[FUND_XFER_FRAUD_LIMIT]
		           ,[MONEY_ORDER_LIMIT]
		           ,[EMP_THEFT_DED]
		           ,[FORGERY_DED]
		           ,[INSIDE_PREM_THEFT_DED]
		           ,[INSIDE_PREM_ROBBERY_DED]
		           ,[OUTSIDE_PREM_DED]
		           ,[COMP_FRAUD_DED]
		           ,[FUND_XFER_FRAUD_DED]
		           ,[MONEY_ORDER_DED]
		           ,[POML_PREM]
		           ,[EPL_PREM]
		           ,[EPL_LIMIT]
		           ,[EBP_PREM]
		           ,[EBP_LIMIT]
		           ,[WRONGFUL_ACTS_LIMIT]
		           ,[WRONGFUL_ACTS_DED]
		           ,[INJUNC_RELIEF_OCC_LIMIT]
		           ,[INJUNC_RELIEF_AGG_LIMIT]
		           ,[POML_AGG_LIMIT]
		           ,[WORKPLACE_HELPLINE]
		           ,[CONTENT_OR_FULL_SERVICE]
		           ,[RISK_MANAGER_NAME]
		           ,[RISK_MANAGER_PHONE]
		           ,[RISK_MANAGER_EMAIL]
		           ,[TERRORISM_PKG]
		           ,[TERRORISM_PKG_PREM]
		           ,[AUTO_PREM]
		           ,[AUTO_LIAB_PREM]
		           ,[AUTO_LIAB_LIMIT]
		           ,[AUTO_PIP_PREM]
		           ,[AUTO_PIP_DED]
		           ,[AUTO_APIP_PREM]
		           ,[AUTO_PPI_PREM]
		           ,[AUTO_PPI_DED]
		           ,[AUTO_MED_PAY_PREM]
		           ,[AUTO_MED_PAY_LIMIT]
		           ,[AUTO_MEDEXP_INCLOSS]
		           ,[AUTO_UM_PREM]
		           ,[AUTO_UM_LIMIT]
		           ,[AUTO_UIM_PREM]
		           ,[AUTO_UIM_LIMIT]
		           ,[AUTO_PD_COMP_PREM]
		           ,[AUTO_PD_COMP_LIMIT]
		           ,[AUTO_PD_COMP_DED]
		           ,[AUTO_PD_SCOL_PREM]
		           ,[AUTO_PD_SCOL_LIMIT]
		           ,[AUTO_PD_SCOL_DED]
		           ,[AUTO_PD_COLL_PREM]
		           ,[AUTO_PD_COLL_LIMIT]
		           ,[AUTO_PD_COLL_DED]
		           ,[AUTO_PD_TOW_PREM]
		           ,[AUTO_PD_TOW_LIMIT]
		           ,[TERRORISM_AUTO]
		           ,[TERRORISM_AUTO_PREM]
		           ,[EXCESS_PREM]
		           ,[EXCESS_AGG_LIMIT]
		           ,[EXCESS_OCC_LIMIT]
		           ,[EXCESS_CLM_LIMIT]
		           ,[TERRORISM_EXCESS]
		           ,[TERRORISM_EXCESS_PREM]
		           ,[UNDERLYING_AUTO_POL]
		           ,[UNDERLYING_MGMT_LIAB_POL]
		           ,[PRIVACY_PREM]
		           ,[PRIVACY_RETEN]
		           ,[POLICY_AGG_LIMIT]
		           ,[PRIVACY_AGG_LIMIT]
		           ,[CRED_MONITOR_LIMIT]
		           ,[FORENSIC_CRISIS_LIMIT]
		           ,[PRIVACY_RETRO_DATE]
		           ,[ERP_PREMIUM]
		           ,[ERP_LENGTH]
		           ,[TOTAL_PAYROLL]
		           ,[NET_OPER_BUDGET]
		           ,[NUM_BUILDINGS]
		           ,[NUM_LOCATIONS]
		           ,[NUM_VEHICLES]
		           ,[NUM_FT_EMP]
		           ,[NUM_PT_EMP]
		           ,[NUM_CA_FT_EMP]
		           ,[NUM_CA_PT_EMP]
		           ,[FLOOD_LIMIT]
		           ,[FLOOD_DEDUCTIBLE]
		           ,[WIND_DEDUCTIBLE]
		           ,[CRIME_SCH_RATE_FAC]
		           ,[PROP_SCH_RATE_FAC]
		           ,[GL_SCH_RATE_FAC]
		           ,[AUTO_SCH_RATE_FAC]
		           ,[UMB_SCH_RATE_FAC]
		           ,[POML_SCH_RATE_FAC]
		           ,[UPLOAD_DATE]
		           ,[BATCH_ID]
		           ,[EXTERNAL_ID]
		           ,[IT_NOTES]
				   -- New Columns added 

				   ,ASSUMED_INDICATOR    
				   ,CEDENT_CARRIER       
				   ,DEREG_INDICATOR      
				   ,ADMITTED_INDICATOR   
				   ,AFFILIATE_POL_EFF_DT 
				   ,AFFILIATE_POL_EXP_DT 
				   ,NYFTZ_CLASS          
				   ,NYFTZ_STAT_CODE      
		 )
		SELECT 	  
		        att_plcy.PLCY_NBR
		      , st.SUBID
		      , st.EXTERNAL_SUBID
		      , st.ISSUING_COMPANY
		      , st.PROGRAM_IDENTIFIER
		      , st.PROGRAM_MANAGER
		      , st.BRANCH
		      , st.DEPARTMENT
		      , st.PRODUCT
		      , st.POLICY_NO
		      , st.EXPIRING_POLICY_NO
		      , st.POLICY_ID
		      , st.POLICY_ISSUE_DATE
		      , st.INSURED_ID
		      , st.INSURED_NAME
		      , st.INSURED_ADDRESS_1
		      , st.INSURED_ADDRESS_2
		      , st.INSURED_ADDRESS_3
		      , st.INSURED_CITY
		      , st.INSURED_STATE
		      , st.INSURED_ZIP_CODE
		      , st.INSURED_COUNTY
		      , st.PREMIUM_LOC_STATE
		      , st.PREMIUM_LOC_ZIP
		      , st.SIC_CODE
		      , st.EFFECTIVE_DATE
		      , st.EXPIRATION_DATE
		      , st.TRANSACTION_EFF_DATE
		      , st.TRANSACTION_PROC_DATE
		      , st.SUBMISSION_ENTERED_DATE
		      , st.RETRODATE
		      , st.TRANSACTION_CODE
		      , st.TRANSACTION_ID
		      , st.VOID_INDICATOR
		      , st.CANCELLATION_TYPE
		      , st.CANCELLATION_DATE
		      , st.ENDORSEMENT_NO
		      , st.ENDORSEMENT_DATE
		      , st.ENDORSEMENT_REASON
		      , st.COVERAGE_LAYER
		      , st.STACKED_OVER_POLICY_NO
		      , st.STACKED_OVER_POLICY_ID
		      , st.ISO_CLASS_CODE
		      , st.ISO_CLASS_DESCR
		      , st.PENDING_LITIGATION_IND
		      , st.ATTACHMENT_POINT
		      , st.PRIOR_PENDING_LITIGATON_DATE
		      , st.GROSS_WRITTEN_PREMIUM
		      , st.PA_COMMISSION_PCT
		      , st.PA_COMMISSION_AMT
		      , st.SURCHARGES
		      , st.MISC_TAXES
		      , st.TRANS_PREMIUM
		      , st.TOTAL_ASSETS
		      , st.TOTAL_REVENUE
		      , st.PUBLIC_INDICATOR
		      , st.PRODUCER_TYPE
		      , st.NAICS_CODE
		      , st.DEFENSE_TYPE
		      , st.OCCURENCE_CLAIMS_MADE_FLAG
		      , st.PREMIUM_FINANCE
		      , st.AUDITABLE_POLICY
		      , st.SL_TAX_AGENT_NAME
		      , st.SL_TAX_AGENCY
		      , st.ST_TAX_ADDRESS
		      , st.SL_TAX_CITY
		      , st.SL_TAX_STATE
		      , st.SL_TAX_ZIP_CODE
		      , st.SL_LICENSE_NO
		      , st.SL_NJ_TRX_NO
		      , st.SL_NH_EMP_NO
		      , st.UNDERWRITER_FIRST_NAME
		      , st.UNDERWRITER_LAST_NAME
		      , st.BROKER_NAME
		      , st.BROKER_PHONE
		      , st.BROKER_EMAIL
		      , st.BILLING_FREQ
		      , st.PROP_PREM
		      , st.BASE_PROP_PREM
		      , st.PROP_DEDUCTIBLE
		      , st.PROP_SUB_NO
		      , st.TOTAL_PROP_LIMIT
		      , st.TOTAL_PROP_TIV
		      , st.PROP_COMM
		      , st.DEBRIS_REM_PREM
		      , st.BUS_INTERR_DED
		      , st.REAL_PROP_BLANKET_LIMIT
		      , st.PROP_COVG_EXT_LIMIT
		      , st.MOBILE_EQUIP_LIMIT
		      , st.BOILER_MACH_PREM
		      , st.EB_DEDUCTIBLE_A
		      , st.EB_DEDUCTIBLE_B
		      , st.EARTHQUAKE_PREM
		      , st.FLOOD_PREM
		      , st.RETENTION
		      , st.REINS_LIMIT
		      , st.PROP_REINS_Y_N
		      , st.PROP_REINSURER
		      , st.CEDED_PREM
		      , st.CEDED_COMM
		      , st.GL_PREMIUM
		      , st.GL_AGG_LIMIT
		      , st.GL_PROD_COMPL_OPS_LIMIT
		      , st.PERS_AD_INJURY_LIMIT
		      , st.GL_OCC_LIMIT
		      , st.DAMAGE_PREM_RENT_LIMIT
		      , st.MED_EXPENSES_LIMIT
		      , st.EBL_RETRO_DATE
		      , st.EBL_EACH_EMPLOYEE_LIMIT
		      , st.EBL_AGG_LIMIT
		      , st.HIRED_NON_OWNED_LIMIT
		      , st.CRIME_PREM
		      , st.EMP_THEFT_LIMIT
		      , st.FORGERY_LIMIT
		      , st.INSIDE_PREM_THEFT_LIMIT
		      , st.INSIDE_PREM_ROBBERY_LIMIT
		      , st.OUTSIDE_PREM_LIMIT
		      , st.COMP_FRAUD_LIMIT
		      , st.FUND_XFER_FRAUD_LIMIT
		      , st.MONEY_ORDER_LIMIT
		      , st.EMP_THEFT_DED
		      , st.FORGERY_DED
		      , st.INSIDE_PREM_THEFT_DED
		      , st.INSIDE_PREM_ROBBERY_DED
		      , st.OUTSIDE_PREM_DED
		      , st.COMP_FRAUD_DED
		      , st.FUND_XFER_FRAUD_DED
		      , st.MONEY_ORDER_DED
		      , st.POML_PREM
		      , st.EPL_PREM
		      , st.EPL_LIMIT
		      , st.EBP_PREM
		      , st.EBP_LIMIT
		      , st.WRONGFUL_ACTS_LIMIT
		      , st.WRONGFUL_ACTS_DED
		      , st.INJUNC_RELIEF_OCC_LIMIT
		      , st.INJUNC_RELIEF_AGG_LIMIT
		      , st.POML_AGG_LIMIT
		      , st.WORKPLACE_HELPLINE
		      , st.CONTENT_OR_FULL_SERVICE
		      , st.RISK_MANAGER_NAME
		      , st.RISK_MANAGER_PHONE
		      , st.RISK_MANAGER_EMAIL
		      , st.TERRORISM_PKG
		      , st.TERRORISM_PKG_PREM
		      , st.AUTO_PREM
		      , st.AUTO_LIAB_PREM
		      , st.AUTO_LIAB_LIMIT
		      , st.AUTO_PIP_PREM
		      , st.AUTO_PIP_DED
		      , st.AUTO_APIP_PREM
		      , st.AUTO_PPI_PREM
		      , st.AUTO_PPI_DED
		      , st.AUTO_MED_PAY_PREM
		      , st.AUTO_MED_PAY_LIMIT
		      , st.AUTO_MEDEXP_INCLOSS
		      , st.AUTO_UM_PREM
		      , st.AUTO_UM_LIMIT
		      , st.AUTO_UIM_PREM
		      , st.AUTO_UIM_LIMIT
		      , st.AUTO_PD_COMP_PREM
		      , st.AUTO_PD_COMP_LIMIT
		      , st.AUTO_PD_COMP_DED
		      , st.AUTO_PD_SCOL_PREM
		      , st.AUTO_PD_SCOL_LIMIT
		      , st.AUTO_PD_SCOL_DED
		      , st.AUTO_PD_COLL_PREM
		      , st.AUTO_PD_COLL_LIMIT
		      , st.AUTO_PD_COLL_DED
		      , st.AUTO_PD_TOW_PREM
		      , st.AUTO_PD_TOW_LIMIT
		      , st.TERRORISM_AUTO
		      , st.TERRORISM_AUTO_PREM
		      , st.EXCESS_PREM
		      , st.EXCESS_AGG_LIMIT
		      , st.EXCESS_OCC_LIMIT
		      , st.EXCESS_CLM_LIMIT
		      , st.TERRORISM_EXCESS
		      , st.TERRORISM_EXCESS_PREM
		      , st.UNDERLYING_AUTO_POL
		      , st.UNDERLYING_MGMT_LIAB_POL
		      , st.PRIVACY_PREM
		      , st.PRIVACY_RETEN
		      , st.POLICY_AGG_LIMIT
		      , st.PRIVACY_AGG_LIMIT
		      , st.CRED_MONITOR_LIMIT
		      , st.FORENSIC_CRISIS_LIMIT
		      , st.PRIVACY_RETRO_DATE
		      , st.ERP_PREMIUM
		      , st.ERP_LENGTH
		      , st.TOTAL_PAYROLL
		      , st.NET_OPER_BUDGET
		      , st.NUM_BUILDINGS
		      , st.NUM_LOCATIONS
		      , st.NUM_VEHICLES
		      , st.NUM_FT_EMP
		      , st.NUM_PT_EMP
		      , st.NUM_CA_FT_EMP
		      , st.NUM_CA_PT_EMP
		      , st.FLOOD_LIMIT
		      , st.FLOOD_DEDUCTIBLE
		      , st.WIND_DEDUCTIBLE
		      , st.CRIME_SCH_RATE_FAC
		      , st.PROP_SCH_RATE_FAC
		      , st.GL_SCH_RATE_FAC
		      , st.AUTO_SCH_RATE_FAC
		      , st.UMB_SCH_RATE_FAC
		      , st.POML_SCH_RATE_FAC
		      , st.UPLOAD_DATE
		      , st.BATCH_ID
		      , st.EXTERNAL_ID
		      , st.IT_NOTES
			  , st.ASSUMED_INDICATOR    
			  , st.CEDENT_CARRIER       
			  , st.DEREG_INDICATOR      
			  , st.ADMITTED_INDICATOR   
			  , st.AFFILIATE_POL_EFF_DT 
			  , st.AFFILIATE_POL_EXP_DT 
			  , st.NYFTZ_CLASS          
			  , st.NYFTZ_STAT_CODE      
		FROM [AW_SRC].[darwin].[ALTERIS_WATER_IMP] as st
											
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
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
     
