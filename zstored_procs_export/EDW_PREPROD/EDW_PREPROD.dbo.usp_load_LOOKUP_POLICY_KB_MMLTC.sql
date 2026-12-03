-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_KB_MMLTC

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_KB_MMLTC
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_KB_MMLTC
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_KB_MMLTC Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_KB_MMLTC];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_KB_MMLTC]
		    (		
			[PLCY_NBR]
			   ,[SUBID]
			   ,[POLICY_EFF_DATE]
			   ,[POLICY_EXP_DATE]
			   ,[TRX_EFF_DATE]
			   ,[TRX_PROCESSED_DATE]
			   ,[POLICY_RETRO_DATE]
			   ,[TRANSACTION_TYPE]
			   ,[VOID_IND]
			   ,[ENDORSEMENT_NUMBER]
			   ,[CANCEL_TYPE]
			   ,[END_CANCELLATION_DATE]
			   ,[END_REASON]
			   ,[KB_ACCOUNT_ID]
			   ,[INSURED_NAME]
			   ,[INSURED_ADDRESS_LINE_1]
			   ,[INSURED_ADDRESS_LINE_2]
			   ,[INSURED_ADDRESS_LINE_3]
			   ,[INSURED_CITY]
			   ,[INSURED_STATE]
			   ,[INSURED_ZIP]
			   ,[INSURED_COUNTY]
			   ,[PL_PER_CLAIM_LIMIT]
			   ,[PL_AGGREGATE_LIMIT]
			   ,[PL_DEDUCTIBLE]
			   ,[PENDING_LITIGATION]
			   ,[ATTACHMENT_POINT]
			   ,[PRIOR_PENDING_LIT_DATE]
			   ,[GROSS_WRITTEN_PREMIUM]
			   ,[COMMISSION_PCT]
			   ,[COMMISSION_AMT]
			   ,[SURCHARGES]
			   ,[MISC_TAXES]
			   ,[MCARE_SURCHARGE]
			   ,[PATIENT_COMP_SURCHARGE]
			   ,[TRANSACTION_PREMIUM]
			   ,[CARRIER]
			   ,[PRODUCT_CODE]
			   ,[PROGRAM_CODE]
			   ,[PROGRAM_EFF_DATE]
			   ,[PROGRAM_EXP_DATE]
			   ,[TREATY_ALLOCATION_CODE]
			   ,[PRIMARY_EXCESS]
			   ,[STACKED_OVER_POLICY_#]
			   ,[STACKED_OVER_KB_SUBID]
			   ,[NUMBER_OF_FACILITIES]
			   ,[TYPE_OF_ORGANIZATION]
			   ,[PRODUCER_TYPE]
			   ,[ACCOUNT_NAICS]
			   ,[TOTAL_ASSETS]
			   ,[TOTAL_REVENUE]
			   ,[MARKET_CAP]
			   ,[IS_PUBLIC]
			   ,[NOT_FOR_PROFIT]
			   ,[DEFENSE_INSIDE_OUTSIDE]
			   ,[OCCURRENSE_CLAIMS_MADE]
			   ,[PREMIUM_FINANCED]
			   ,[AUDITABLE_POLICY]
			   ,[SURPLUS_LINES_TAX_AGENT_NAME]
			   ,[SURPLUS_LINES_TAX_AGENCY_NAME]
			   ,[SURPLUS_LINES_TAX_ADDRESS]
			   ,[SURPLUS_LINES_TAX_CITY]
			   ,[SURPLUS_LINES_TAX_STATE]
			   ,[SURPLUS_LINES_TAX_ZIP]
			   ,[SURPLUS_LINES_LICENSE_NUM]
			   ,[SURPLUS_LINES_NJ_TRX_NUM]
			   ,[SURPLUS_LINES_NH_EMP_NUM]
			   ,[OPTIONAL_ENDORSEMENT1]
			   ,[OPTIONAL_ENDORSEMENT2]
			   ,[OPTIONAL_ENDORSEMENT3]
			   ,[OPTIONAL_ENDORSEMENT4]
			   ,[OPTIONAL_ENDORSEMENT5]
			   ,[OPTIONAL_ENDORSEMENT6]
			   ,[OPTIONAL_ENDORSEMENT7]
			   ,[OPTIONAL_ENDORSEMENT8]
			   ,[OPTIONAL_ENDORSEMENT9]
			   ,[OPTIONAL_ENDORSEMENT10]
			   ,[RISK_MANAGER_CONTACT_NAME]
			   ,[RISK_MANAGER_EMAIL]
			   ,[RISK_MANAGER_PHONE]
			   ,[RISK_MANAGER_FAX]
			   ,[KB_UNDERWRITER_FNAME]
			   ,[KB_UNDERWRITER_LNAME]
			   ,[DARWIN_SUBMISSION_ID]
			   ,[DARWIN_ACCOUNT_ID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[ACCOUNTING_MONTH]
			   ,[GL_PER_CLAIM_LIMIT]
			   ,[GL_AGG_LIMIT]
			   ,[GL_DEDUCTIBLE]
			   ,[EBL_PER_CLAIM_LIMIT]
			   ,[EBL_AGG_LIMIT]
			   ,[EBL_DEDUCTILBE]
			   ,[SEX_MISCOUNDUCT_PER_CLAIM_LMT]
			   ,[SEX_MISCOUNDUCT_AGG_LMT]
			   ,[SEX_MISCOUNDUCT_DED]
			   ,[DISCIPLINARY_AGG_LIMIT]
			   ,[DISCIPLINARY_DEDUCTIBLE]
			   ,[MEDICAL_PAYMENT_AGG_LIMIT]
			   ,[PROPERTY_DAMAGE_LIMIT]
			   ,[POLICY_AGG_LIMIT]
			   ,[TOT_BED_EQUIVALENTS]
			   ,[EL_ATTACH_PER_CLAIM_LMT]
			   ,[EL_ATTACH_AGG_LMT]
			   ,[AL_ATTACH_PER_CLAIM_LMT]
			   ,[AL_ATTACH_AGG_LMT]
			   ,[PROGRAM_RETAILER_NAME]
			   ,[PROGRAM_RETAILER_PHONE]
			   ,[PROGRAM_AGENCY_NAME]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[KB_SUBID] as SUBID
		      , st.[POLICY_EFF_DATE]
		      , st.[POLICY_EXP_DATE]
		      , st.[TRX_EFF_DATE]
		      , st.[TRX_PROCESSED_DATE]
		      , st.[POLICY_RETRO_DATE]
		      , st.[TRANSACTION_TYPE]
		      , st.[VOID_IND]
		      , st.[ENDORSEMENT_NUMBER]
		      , st.[CANCEL_TYPE]
		      , st.[END_CANCELLATION_DATE]
		      , st.[END_REASON]
		      , st.[KB_ACCOUNT_ID]
		      , st.[INSURED_NAME]
		      , st.[INSURED_ADDRESS_LINE_1]
		      , st.[INSURED_ADDRESS_LINE_2]
		      , st.[INSURED_ADDRESS_LINE_3]
		      , st.[INSURED_CITY]
		      , st.[INSURED_STATE]
		      , st.[INSURED_ZIP]
		      , st.[INSURED_COUNTY]
		      , st.[PL_PER_CLAIM_LIMIT]
		      , st.[PL_AGGREGATE_LIMIT]
		      , st.[PL_DEDUCTIBLE]
		      , st.[PENDING_LITIGATION]
		      , st.[ATTACHMENT_POINT]
		      , st.[PRIOR_PENDING_LIT_DATE]
		      , st.[GROSS_WRITTEN_PREMIUM]
		      , st.[COMMISSION_PCT]
		      , st.[COMMISSION_AMT]
		      , st.[SURCHARGES]
		      , st.[MISC_TAXES]
		      , st.[MCARE_SURCHARGE]
		      , st.[PATIENT_COMP_SURCHARGE]
		      , st.[TRANSACTION_PREMIUM]
		      , st.[CARRIER]
		      , st.[PRODUCT_CODE]
		      , st.[PROGRAM_CODE]
		      , st.[PROGRAM_EFF_DATE]
		      , st.[PROGRAM_EXP_DATE]
		      , st.[TREATY_ALLOCATION_CODE]
		      , st.[PRIMARY_EXCESS]
		      , st.[STACKED_OVER_POLICY_#]
		      , st.[STACKED_OVER_KB_SUBID]
		      , st.[NUMBER_OF_FACILITIES]
		      , st.[TYPE_OF_ORGANIZATION]
		      , st.[PRODUCER_TYPE]
		      , st.[ACCOUNT_NAICS]
		      , st.[TOTAL_ASSETS]
		      , st.[TOTAL_REVENUE]
		      , st.[MARKET_CAP]
		      , st.[IS_PUBLIC]
		      , st.[NOT_FOR_PROFIT]
		      , st.[DEFENSE_INSIDE_OUTSIDE]
		      , st.[OCCURRENSE_CLAIMS_MADE]
		      , st.[PREMIUM_FINANCED]
		      , st.[AUDITABLE_POLICY]
		      , st.[SURPLUS_LINES_TAX_AGENT_NAME]
		      , st.[SURPLUS_LINES_TAX_AGENCY_NAME]
		      , st.[SURPLUS_LINES_TAX_ADDRESS]
		      , st.[SURPLUS_LINES_TAX_CITY]
		      , st.[SURPLUS_LINES_TAX_STATE]
		      , st.[SURPLUS_LINES_TAX_ZIP]
		      , st.[SURPLUS_LINES_LICENSE_NUM]
		      , st.[SURPLUS_LINES_NJ_TRX_NUM]
		      , st.[SURPLUS_LINES_NH_EMP_NUM]
		      , st.[OPTIONAL_ENDORSEMENT1]
		      , st.[OPTIONAL_ENDORSEMENT2]
		      , st.[OPTIONAL_ENDORSEMENT3]
		      , st.[OPTIONAL_ENDORSEMENT4]
		      , st.[OPTIONAL_ENDORSEMENT5]
		      , st.[OPTIONAL_ENDORSEMENT6]
		      , st.[OPTIONAL_ENDORSEMENT7]
		      , st.[OPTIONAL_ENDORSEMENT8]
		      , st.[OPTIONAL_ENDORSEMENT9]
		      , st.[OPTIONAL_ENDORSEMENT10]
		      , st.[RISK_MANAGER_CONTACT_NAME]
		      , st.[RISK_MANAGER_EMAIL]
		      , st.[RISK_MANAGER_PHONE]
		      , st.[RISK_MANAGER_FAX]
		      , st.[KB_UNDERWRITER_FNAME]
		      , st.[KB_UNDERWRITER_LNAME]
		      , st.[DARWIN_SUBMISSION_ID]
		      , st.[DARWIN_ACCOUNT_ID]
		      , st.[DRAGON_OBJECT_ID]
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[ACCOUNTING_MONTH]
		      , st.[GL_PER_CLAIM_LIMIT]
		      , st.[GL_AGG_LIMIT]
		      , st.[GL_DEDUCTIBLE]
		      , st.[EBL_PER_CLAIM_LIMIT]
		      , st.[EBL_AGG_LIMIT]
		      , st.[EBL_DEDUCTILBE]
		      , st.[SEX_MISCOUNDUCT_PER_CLAIM_LMT]
		      , st.[SEX_MISCOUNDUCT_AGG_LMT]
		      , st.[SEX_MISCOUNDUCT_DED]
		      , st.[DISCIPLINARY_AGG_LIMIT]
		      , st.[DISCIPLINARY_DEDUCTIBLE]
		      , st.[MEDICAL_PAYMENT_AGG_LIMIT]
		      , st.[PROPERTY_DAMAGE_LIMIT]
		      , st.[POLICY_AGG_LIMIT]
		      , st.[TOT_BED_EQUIVALENTS]
		      , st.[EL_ATTACH_PER_CLAIM_LMT]
		      , st.[EL_ATTACH_AGG_LMT]
		      , st.[AL_ATTACH_PER_CLAIM_LMT]
		      , st.[AL_ATTACH_AGG_LMT]
		      , st.[PROGRAM_RETAILER_NAME]
		      , st.[PROGRAM_RETAILER_PHONE]
		      , st.[PROGRAM_AGENCY_NAME]

		FROM [AW_SRC].[darwin].[DW_POLICY_KB_MMLTC] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.DARWIN_SUBMISSION_ID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE att_plcy.PLCY_NBR IS NOT NULL ;

		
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
     
