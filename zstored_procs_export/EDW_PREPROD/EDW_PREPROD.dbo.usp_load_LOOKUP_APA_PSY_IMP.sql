-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_APA_PSY_IMP

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_APA_PSY_IMP
     AS
     
	/*****************************************************************************************************************

	**		Name:	dbo.usp_load_LOOKUP_APA_PSY_IMP
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_APA_PSY_IMP Table
	**
	**		Date:	         Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		08/18/2015	 Edwin I		Initial version.  
	**							Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.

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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_APA_PSY_IMP];			

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_APA_PSY_IMP]
		     (	
			[PLCY_NBR]
			   ,[SUBID]
			   ,[APA_DEPT]
			   ,[APA_TRAN]
			   ,[APA_ACCID_ORIG]
			   ,[APA_ACCNAME]
			   ,[APA_ACCLEGALNAME]
			   ,[APA_ACCADDRESS1]
			   ,[APA_ACCADDRESS2]
			   ,[APA_ACCCITY]
			   ,[APA_ACCSTATE]
			   ,[APA_ACCZIP]
			   ,[APA_SUBLIMIT1]
			   ,[APA_SUBLIMIT2]
			   ,[APA_SUBLIMIT3]
			   ,[APA_SUBPREMFIN]
			   ,[APA_SUBCARRIER]
			   ,[APA_SUBPOLICYNO]
			   ,[APA_SUBSTATUS]
			   ,[APA_SUBBILLINGFREQ]
			   ,[APA_SUBDUEDATE]
			   ,[APA_CHILDCREDIT]
			   ,[APA_FULLTIMEEMP]
			   ,[APA_PARTTIMEEMP]
			   ,[APA_NEWDOC1]
			   ,[APA_NEWDOC2]
			   ,[APA_NEWDOC3]
			   ,[APA_COMPOFPRACTICE]
			   ,[APA_ADULTS]
			   ,[APA_OTHERFT]
			   ,[APA_OTHERPT]
			   ,[APA_NOANCILLARIES]
			   ,[APA_SUBPREMIUM]
			   ,[APA_SUBINSTALLPREMIUM]
			   ,[APA_RATINGDATE]
			   ,[APA_BINDINGDATE]
			   ,[APA_POLISSUEDATE]
			   ,[APA_TRX_TYPE]
			   ,[APA_GEORATECODE]
			   ,[APA_SCHED_DB_CREDIT]
			   ,[APA_SUBEFFDATE]
			   ,[APA_SUBEXPDATE]
			   ,[APA_SUBRETRODATE]
			   ,[APA_TRX_CHANGE_AMOUNT]
			   ,[APA_POLCOMM]
			   ,[APA_POLCOMM_INSTALL]
			   ,[APA_POLSURCHARGE]
			   ,[APA_POLSURCHARGE_INSTALL]
			   ,[APA_TRANEFFDATE]
			   ,[APA_TAXAMOUNT]
			   ,[APA_TAXAMOUNT_INSTALL]
			   ,[APA_COLLECTIONFEE]
			   ,[APA_COLLECTIONFEE_INSTALL]
			   ,[APA_ENDREASON]
			   ,[APA_ACCNFP]
			   ,[SOURCE]
			   ,[APA_SUBCOMMRATE]
			   ,[APA_DATE_UPLOADED]
			   ,[APA_BATCH_ID]
			   ,[APA_EXTERNAL_ID]
			   ,[APA_IND_VS_GROUP]
			   ,[RISK_MGMT_CREDIT]
			   ,[ABPP_CREDIT]
			   ,[NEW_GRAD_CREDIT]
			   ,[NEW_BUSINESS_CREDIT]
			   ,[DATE_OF_BIRTH]
			   ,[GROUP_CODE]
			   ,[APA_SCG_PAID]
			   ,[APA_COMM_WH]
			   ,[APA_AMT_PAID]
			   ,[BILLING_CREATE_DATE]
			   ,[BILL_ITEM_ID]
			   ,[MCARE]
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
			   ,[IT_NOTES]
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

			att_plcy.PLCY_NBR
		      , st.[APA_SUBID] as SUBID
		      , st.[APA_DEPT]
		      , st.[APA_TRAN]
		      , st.[APA_ACCID_ORIG]
		      , st.[APA_ACCNAME]
		      , st.[APA_ACCLEGALNAME]
		      , st.[APA_ACCADDRESS1]
		      , st.[APA_ACCADDRESS2]
		      , st.[APA_ACCCITY]
		      , st.[APA_ACCSTATE]
		      , st.[APA_ACCZIP]
		      , st.[APA_SUBLIMIT1]
		      , st.[APA_SUBLIMIT2]
		      , st.[APA_SUBLIMIT3]
		      , st.[APA_SUBPREMFIN]
		      , st.[APA_SUBCARRIER]
		      , st.[APA_SUBPOLICYNO]
		      , st.[APA_SUBSTATUS]
		      , st.[APA_SUBBILLINGFREQ]
		      , st.[APA_SUBDUEDATE]
		      , st.[APA_CHILDCREDIT]
		      , st.[APA_FULLTIMEEMP]
		      , st.[APA_PARTTIMEEMP]
		      , st.[APA_NEWDOC1]
		      , st.[APA_NEWDOC2]
		      , st.[APA_NEWDOC3]
		      , st.[APA_COMPOFPRACTICE]
		      , st.[APA_ADULTS]
		      , st.[APA_OTHERFT]
		      , st.[APA_OTHERPT]
		      , st.[APA_NOANCILLARIES]
		      , st.[APA_SUBPREMIUM]
		      , st.[APA_SUBINSTALLPREMIUM]
		      , st.[APA_RATINGDATE]
		      , st.[APA_BINDINGDATE]
		      , st.[APA_POLISSUEDATE]
		      , st.[APA_TRX_TYPE]
		      , st.[APA_GEORATECODE]
		      , st.[APA_SCHED_DB_CREDIT]
		      , st.[APA_SUBEFFDATE]
		      , st.[APA_SUBEXPDATE]
		      , st.[APA_SUBRETRODATE]
		      , st.[APA_TRX_CHANGE_AMOUNT]
		      , st.[APA_POLCOMM]
		      , st.[APA_POLCOMM_INSTALL]
		      , st.[APA_POLSURCHARGE]
		      , st.[APA_POLSURCHARGE_INSTALL]
		      , st.[APA_TRANEFFDATE]
		      , st.[APA_TAXAMOUNT]
		      , st.[APA_TAXAMOUNT_INSTALL]
		      , st.[APA_COLLECTIONFEE]
		      , st.[APA_COLLECTIONFEE_INSTALL]
		      , st.[APA_ENDREASON]
		      , st.[APA_ACCNFP]
		      , st.[SOURCE]
		      , st.[APA_SUBCOMMRATE]
		      , st.[APA_DATE_UPLOADED]
		      , st.[APA_BATCH_ID]
		      , st.[APA_EXTERNAL_ID]
		      , st.[APA_IND_VS_GROUP]
		      , st.[RISK_MGMT_CREDIT]
		      , st.[ABPP_CREDIT]
		      , st.[NEW_GRAD_CREDIT]
		      , st.[NEW_BUSINESS_CREDIT]
		      , st.[DATE_OF_BIRTH]
		      , st.[GROUP_CODE]
		      , st.[APA_SCG_PAID]
		      , st.[APA_COMM_WH]
		      , st.[APA_AMT_PAID]
		      , st.[BILLING_CREATE_DATE]
		      , st.[BILL_ITEM_ID]
		      , st.[MCARE]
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
		      , st.[IT_NOTES]
			  , st.[GL_NO_LOCATIONS]
			  , st.[PRIOR_ACTS_COVERED]
			  , st.[BUSINESS_LOSS_PREVENTION_DISC]
			  , st.[LONGEVITY_DISCOUNT]
			  , st.[NO_OF_ADDITIONAL_INSUREDS_GL]
			  , st.[NO_OF_ADDITIONAL_INSUREDS_PL]
			  , st.[NO_OF_ADDITIONAL_INSUREDS_BOTH]
			  , st.[SEPARATE_LIMIT_COVERAGE]

		FROM [AW_SRC].[darwin].[APA_PSY_IMP] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.APA_SUBID
				AND att_plcy.POLICY_SOURCE = 'DRAGON'
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE att_plcy.PLCY_NBR IS NOT NULL

		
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
     
