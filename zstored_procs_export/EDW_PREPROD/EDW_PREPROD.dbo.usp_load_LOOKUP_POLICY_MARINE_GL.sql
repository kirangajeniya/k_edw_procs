-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MARINE_GL

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MARINE_GL
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MARINE_GL
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MARINE_GL Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MARINE_GL];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MARINE_GL]
		    (
				[PLCY_NBR]
			   ,[SUBID]
			   ,[TIMESTAMP]
			   ,[SIC_CODE]
			   ,[EXPOSURE_TYPE]
			   ,[EXPOSURE_AMOUNT]
			   ,[ISO_CLASS_CODE]
			   ,[ISO_CLASS_DESCR]
			   ,[TERRITORY_CODE]
			   ,[EXPERIENCE_MOD]
			   ,[SCHEDULE_MOD]
			   ,[LCM]
			   ,[FINAL_PREM_OPS_RATE]
			   ,[FINAL_PRODUCTS_RATE]
			   ,[PREMTOTALPREMIUM]
			   ,[PRODTOTALPREMIUM]
			   ,[GL_AGGREGATE_LIMIT]
			   ,[PRODUCTS_COMPLETED_OPS_LIMIT]
			   ,[GL_LIMIT_EACH_OCC_LIMIT]
			   ,[FIRE_DAMAGE_LIMIT]
			   ,[MEDICAL_EXPENSES_LIMIT]
			   ,[PA_INJURY_LIMIT]
			   ,[DEDUCTIBLE]
			   ,[RETENTION]
			   ,[OPTIONAL_ENDORSEMENT_1]
			   ,[OPTIONAL_ENDORSEMENT_2]
			   ,[OPTIONAL_ENDORSEMENT_3]
			   ,[OPTIONAL_ENDORSEMENT_4]
			   ,[OPTIONAL_ENDORSEMENT_5]
			   ,[OPTIONAL_ENDORSEMENT_6]
			   ,[OPTIONAL_ENDORSEMENT_7]
			   ,[OPTIONAL_ENDORSEMENT_8]
			   ,[OPTIONAL_ENDORSEMENT_9]
			   ,[OPTIONAL_ENDORSEMENT_10]
			   ,[PREDOMINANT_RISK_STATE]
			   ,[PREDOMINANT_TERRITORY]
			   ,[TERRITORY_FACTOR]
			   ,[BUSINESS_DESCRIPTION]
			   ,[HAZARD_GROUP]
			   ,[HAZARD_GROUP_FACTOR]
			   ,[PRIOR_CARRIER]
			   ,[EXPIRING_PREMIUM]
			   ,[HISTORICAL_LOSSES]
			   ,[LOSS_HISTORY_EXPOSURE]
			   ,[LOSS_HISTORY_BASE_PREMIUM]
			   ,[LOSS_HISTORY_ECP_ADJ]
			   ,[LOSS_HISTORY_TOTAL_LOSS]
			   ,[LOSS_HISTORY_CAPPED_LOSS]
			   ,[LOSS_HISTORY_CAPPED_LOSS_ADJ]
			   ,[MAX_CREDIT_DEBIT]
			   ,[NON_STD_DEDUCT_SIR_FACTOR]
			   ,[VARIANCE_STD_AGG_LMT_FACTOR]
			   ,[OTHER_CLASS_PEC_FACTOR]
			   ,[OTHER_CVG_PEC_FACTOR]
			   ,[FORMAL_LOSS_CONTROL_FACTOR]
			   ,[EMPLOYED_SAFETY_FACTOR]
			   ,[POLL_CONTROL_PRG_FACTOR]
			   ,[ACC_INVESTIGATION_FACTOR]
			   ,[QC_POLICY_ADEQUACY_FACTOR]
			   ,[FORMAL_SCH_MAINT_FACTOR]
			   ,[MANUAL_AUTO_OPERATED_FACTOR]
			   ,[HIRING_PRACTICES_FACTOR]
			   ,[TRAINING_FACTOR]
			   ,[STABILITY_EMP_FACTOR]
			   ,[PREMISES_CONDITION_CARE]
			   ,[YEARS_IN_BUSINESS_FACTOR]
			   ,[FINANCIAL_COND_RISK_FACTOR]
			   ,[ATTITUDE_COOPERATIVE_FACTOR]
			   ,[PRORATE_FACTOR]
			   ,[PRORATE_PREMIUM]
			) 
		   SELECT  
				att_plcy.PLCY_NBR as PLCY_NBR
			  , st.[MARINE_GL_SUBID] AS [SUBID]
		      , st.[TIMESTAMP]
		      , st.[SIC_CODE]
		      , st.[EXPOSURE_TYPE]
		      , st.[EXPOSURE_AMOUNT]
		      , st.[ISO_CLASS_CODE]
		      , st.[ISO_CLASS_DESCR]
		      , st.[TERRITORY_CODE]
		      , st.[EXPERIENCE_MOD]
		      , st.[SCHEDULE_MOD]
		      , st.[LCM]
		      , st.[FINAL_PREM_OPS_RATE]
		      , st.[FINAL_PRODUCTS_RATE]
		      , st.[PREMTOTALPREMIUM]
		      , st.[PRODTOTALPREMIUM]
		      , st.[GL_AGGREGATE_LIMIT]
		      , st.[PRODUCTS_COMPLETED_OPS_LIMIT]
		      , st.[GL_LIMIT_EACH_OCC_LIMIT]
		      , st.[FIRE_DAMAGE_LIMIT]
		      , st.[MEDICAL_EXPENSES_LIMIT]
		      , st.[PA_INJURY_LIMIT]
		      , st.[DEDUCTIBLE]
		      , st.[RETENTION]
		      , st.[OPTIONAL_ENDORSEMENT_1]
		      , st.[OPTIONAL_ENDORSEMENT_2]
		      , st.[OPTIONAL_ENDORSEMENT_3]
		      , st.[OPTIONAL_ENDORSEMENT_4]
		      , st.[OPTIONAL_ENDORSEMENT_5]
		      , st.[OPTIONAL_ENDORSEMENT_6]
		      , st.[OPTIONAL_ENDORSEMENT_7]
		      , st.[OPTIONAL_ENDORSEMENT_8]
		      , st.[OPTIONAL_ENDORSEMENT_9]
		      , st.[OPTIONAL_ENDORSEMENT_10]
		      , st.[PREDOMINANT_RISK_STATE]
		      , st.[PREDOMINANT_TERRITORY]
		      , st.[TERRITORY_FACTOR]
		      , st.[BUSINESS_DESCRIPTION]
		      , st.[HAZARD_GROUP]
		      , st.[HAZARD_GROUP_FACTOR]
		      , st.[PRIOR_CARRIER]
		      , st.[EXPIRING_PREMIUM]
		      , st.[HISTORICAL_LOSSES]
		      , st.[LOSS_HISTORY_EXPOSURE]
		      , st.[LOSS_HISTORY_BASE_PREMIUM]
		      , st.[LOSS_HISTORY_ECP_ADJ]
		      , st.[LOSS_HISTORY_TOTAL_LOSS]
		      , st.[LOSS_HISTORY_CAPPED_LOSS]
		      , st.[LOSS_HISTORY_CAPPED_LOSS_ADJ]
		      , st.[MAX_CREDIT_DEBIT]
		      , st.[NON_STD_DEDUCT_SIR_FACTOR]
		      , st.[VARIANCE_STD_AGG_LMT_FACTOR]
		      , st.[OTHER_CLASS_PEC_FACTOR]
		      , st.[OTHER_CVG_PEC_FACTOR]
		      , st.[FORMAL_LOSS_CONTROL_FACTOR]
		      , st.[EMPLOYED_SAFETY_FACTOR]
		      , st.[POLL_CONTROL_PRG_FACTOR]
		      , st.[ACC_INVESTIGATION_FACTOR]
		      , st.[QC_POLICY_ADEQUACY_FACTOR]
		      , st.[FORMAL_SCH_MAINT_FACTOR]
		      , st.[MANUAL_AUTO_OPERATED_FACTOR]
		      , st.[HIRING_PRACTICES_FACTOR]
		      , st.[TRAINING_FACTOR]
		      , st.[STABILITY_EMP_FACTOR]
		      , st.[PREMISES_CONDITION_CARE]
		      , st.[YEARS_IN_BUSINESS_FACTOR]
		      , st.[FINANCIAL_COND_RISK_FACTOR]
		      , st.[ATTITUDE_COOPERATIVE_FACTOR]
		      , st.[PRORATE_FACTOR]
		      , st.[PRORATE_PREMIUM]

			FROM [AW_SRC].[darwin].[DW_POLICY_MARINE_GL] as st

					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.[MARINE_GL_SUBID]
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
     
