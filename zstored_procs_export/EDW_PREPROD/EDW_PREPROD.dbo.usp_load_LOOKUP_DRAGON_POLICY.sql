-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		07/28/2015	 Edwin I		 Initial version.  
	**									 Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
	**									Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
	**		08/31/2016	 Edwin I.		4 New columns were added to this Lookup and select scripts.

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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY]
		     (
		            [COMPOSITE_SEARCH_KEY]
		           ,[AGENCY_ID]
		           ,[POLICYHOLDER_CITY]
		           ,[AGENCY_NUMBER]
		           ,[POLICY_EFFECTIVE_DATE]
		           ,[POLICY_ID]
		           ,[POLICY_NUMBER]
		           ,[POLICYHOLDER_NAME]
		           ,[POLICY_STATUS]
		           ,[POLICY_PRODUCER]
		           ,[POLICYHOLDER_SSN]
		           ,[POLICY_STATE_ID]
		           ,[POLICY_RENEWAL_TYPE]
		           ,[POLICY_BOUND_DATE]
		           ,[POLICYHOLDER_LICENSE_NUMBER]
		           ,[POLICY_EXPIRATION_DATE]
		           ,[POLICYHOLDER_LICENSE_STATE]
		           ,[POLICYHOLDER_FIRST_NAME]
		           ,[POLICYHOLDER_LAST_NAME]
		           ,[POLICYHOLDER_MIDDLE_NAME]
		           ,[PRODUCER_ID]
		           ,[POLICY_LINES]
		           ,[AGENCY_NAME]
		           ,[EXCHANGE_ID]
		           ,[ACCOUNT_TYPE]
		           ,[POLICY_ACCOUNT_NUMBER]
		           ,[POLICY_PREMIUM]
		           ,[POLICY_EXTERNAL_ID]
		           ,[POLICY_LASTUPDATE]
		           ,[POLICY_RETAILER_ID]
		           ,[POLICY_RETAILER_NAME]
		           ,[POLICY_RETAIL_CONTACT_ID]
		           ,[POLICY_RETAIL_CONTACT_NAME]
		           ,[POLICY_UNDERWRITER]
		           ,[POLICY_NOTES_DATE]
		           ,[POLICY_UNDERWRITER_ID]
		           ,[POLICY_STATE]
		           ,[POLICY_PRODUCER_STATE]
		           ,[POLICY_RENEWING_UNDERWRITER]
		           ,[SUBMISSION_ID]
		           ,[INSURANCE_LINE_ID]
		           ,[POLICY_RENEWING_UW_ID]
		           ,[POLICY_PRODUCTION_SEGMENT]
		           ,[POLICY_RENEWAL_LETTER]
		           ,[POLICY_NOTES_DUE_DATE]
		           ,[POLICY_RENEWAL_AUTO_QUOTE]
		           ,[POLICY_RENEWAL_LETTER_CODE]
		           ,[POLICY_RENEWING_AGENCY]
		           ,[POLICY_RENEWING_AGENCY_ID]
		           ,[POLICY_RENEWING_PRODUCER]
		           ,[POLICY_RENEWING_PRODUCER_ID]
		           ,[POLICY_RENEWAL_AC_CHANGE]
		           ,[POLICY_RENEWAL_UW_CHANGE]
		           ,[POLICY_RENEWING_AGENCY_NO]
		           ,[POLICY_RENEWING_AGENCY_STATE]
		           ,[POLICY_RENEWAL_LETTER_PCT]
		           ,[POLICY_RENEWAL_QT_LTR_ID]
		           ,[POLICY_RENEWAL_PACKAGE_ID]
		           ,[POLICY_RENEWAL_BINDER_ID]
		           ,[POLICY_RENEWAL_INVOICE_ID]
		           ,[BOND_TYPE]
		           ,[BOND_STATUS]
		           ,[CARRIER]
		           ,[CARRIER_SHORT]
		           ,[INSURANCE_LINE]
		           ,[INSURANCE_LINE_SHORT]

				   -- New Columns 31/08/2016
				   ,[POLICY_TRANSACTION_ID]
					,[POLICY_LOB_ID]
					,[POLICY_JURISDICTION_ID]
					,[CARRIER_CUSTOMER_NUMBER] 
		  )
		SELECT 		
			  st.[COMPOSITE_SEARCH_KEY]
			, st.[AGENCY_ID]
			, st.[POLICYHOLDER_CITY]
			, st.[AGENCY_NUMBER]
			, st.[POLICY_EFFECTIVE_DATE]
			, st.[POLICY_ID]
			, st.[POLICY_NUMBER]
			, st.[POLICYHOLDER_NAME]
			, st.[POLICY_STATUS]
			, st.[POLICY_PRODUCER]
			, st.[POLICYHOLDER_SSN]
			, st.[POLICY_STATE_ID]
			, st.[POLICY_RENEWAL_TYPE]
			, st.[POLICY_BOUND_DATE]
			, st.[POLICYHOLDER_LICENSE_NUMBER]
			, st.[POLICY_EXPIRATION_DATE]
			, st.[POLICYHOLDER_LICENSE_STATE]
			, st.[POLICYHOLDER_FIRST_NAME]
			, st.[POLICYHOLDER_LAST_NAME]
			, st.[POLICYHOLDER_MIDDLE_NAME]
			, st.[PRODUCER_ID]
			, st.[POLICY_LINES]
			, st.[AGENCY_NAME]
			, st.[EXCHANGE_ID]
			, st.[ACCOUNT_TYPE]
			, st.[POLICY_ACCOUNT_NUMBER]
			, st.[POLICY_PREMIUM]
			, st.[POLICY_EXTERNAL_ID]
			, st.[POLICY_LASTUPDATE]
			, st.[POLICY_RETAILER_ID]
			, st.[POLICY_RETAILER_NAME]
			, st.[POLICY_RETAIL_CONTACT_ID]
			, st.[POLICY_RETAIL_CONTACT_NAME]
			, st.[POLICY_UNDERWRITER]
			, st.[POLICY_NOTES_DATE]
			, st.[POLICY_UNDERWRITER_ID]
			, st.[POLICY_STATE]
			, st.[POLICY_PRODUCER_STATE]
			, st.[POLICY_RENEWING_UNDERWRITER]      
			, st.[SUBMISSION_ID] as SUB_ID
			, st.[INSURANCE_LINE_ID]
			, st.[POLICY_RENEWING_UW_ID]
			, st.[POLICY_PRODUCTION_SEGMENT]
			, st.[POLICY_RENEWAL_LETTER]
			, st.[POLICY_NOTES_DUE_DATE]
			, st.[POLICY_RENEWAL_AUTO_QUOTE]
			, st.[POLICY_RENEWAL_LETTER_CODE]
			, st.[POLICY_RENEWING_AGENCY]
			, st.[POLICY_RENEWING_AGENCY_ID]
			, st.[POLICY_RENEWING_PRODUCER]
			, st.[POLICY_RENEWING_PRODUCER_ID]
			, st.[POLICY_RENEWAL_AC_CHANGE]
			, st.[POLICY_RENEWAL_UW_CHANGE]
			, st.[POLICY_RENEWING_AGENCY_NO]
			, st.[POLICY_RENEWING_AGENCY_STATE]
			, st.[POLICY_RENEWAL_LETTER_PCT]
			, st.[POLICY_RENEWAL_QT_LTR_ID]
			, st.[POLICY_RENEWAL_PACKAGE_ID]
			, st.[POLICY_RENEWAL_BINDER_ID]
			, st.[POLICY_RENEWAL_INVOICE_ID]
			, st.[BOND_TYPE]
			, st.[BOND_STATUS]
			, st.[CARRIER]
			, st.[CARRIER_SHORT]
			, st.[INSURANCE_LINE]
			, st.[INSURANCE_LINE_SHORT]
			, st.[POLICY_TRANSACTION_ID]
			, st.[POLICY_LOB_ID]
			, st.[POLICY_JURISDICTION_ID]
			, st.[CARRIER_CUSTOMER_NUMBER] 
		 
		FROM [AW_SRC].[darwin].[DW_DRAGON_POLICY] as st
																
			
		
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
     
