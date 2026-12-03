-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_FPL_FACTOR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FPL_FACTOR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_FPL_FACTOR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_FPL_FACTOR Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_FPL_FACTOR];	

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_FPL_FACTOR]
		     (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[FPL_CASH_BALANCE_FACTOR]
			   ,[FPL_CASH_BALANCE_FACTOR_MAX]
			   ,[FPL_CASH_BALANCE_FACTOR_MIN]
			   ,[FPL_CB_ACTUARIES_FACTOR]
			   ,[FPL_CB_ACTUARIES_FACTOR_MAX]
			   ,[FPL_CB_ACTUARIES_FACTOR_MIN]
			   ,[FPL_CB_INVESTMENT_FACTOR]
			   ,[FPL_CB_INVESTMENT_FACTOR_MAX]
			   ,[FPL_CB_INVESTMENT_FACTOR_MIN]
			   ,[FPL_CB_LEGAL_FACTOR]
			   ,[FPL_CB_LEGAL_FACTOR_MAX]
			   ,[FPL_CB_LEGAL_FACTOR_MIN]
			   ,[FPL_CLAIMS_CONVERSION_FACTOR]
			   ,[FPL_CLAIMS_FACTOR]
			   ,[FPL_CLAIMS_FACTOR_MAX]
			   ,[FPL_CLAIMS_FACTOR_MIN]
			   ,[FPL_CLASS_BUSINESS_FACTOR]
			   ,[FPL_CLASS_BUSINESS_FACTOR_MAX]
			   ,[FPL_CLASS_BUSINESS_FACTOR_MIN]
			   ,[FPL_DB_ACTUARIES_FACTOR]
			   ,[FPL_DB_ACTUARIES_FACTOR_MAX]
			   ,[FPL_DB_ACTUARIES_FACTOR_MIN]
			   ,[FPL_DB_INVESTMENT_FACTOR]
			   ,[FPL_DB_INVESTMENT_FACTOR_MAX]
			   ,[FPL_DB_INVESTMENT_FACTOR_MIN]
			   ,[FPL_DB_LEGAL_FACTOR]
			   ,[FPL_DB_LEGAL_FACTOR_MAX]
			   ,[FPL_DB_LEGAL_FACTOR_MIN]
			   ,[FPL_DC_ACTUARIES_FACTOR]
			   ,[FPL_DC_ACTUARIES_FACTOR_MAX]
			   ,[FPL_DC_ACTUARIES_FACTOR_MIN]
			   ,[FPL_DC_INVESTMENT_FACTOR]
			   ,[FPL_DC_INVESTMENT_FACTOR_MAX]
			   ,[FPL_DC_INVESTMENT_FACTOR_MIN]
			   ,[FPL_DC_LEGAL_FACTOR]
			   ,[FPL_DC_LEGAL_FACTOR_MAX]
			   ,[FPL_DC_LEGAL_FACTOR_MIN]
			   ,[FPL_DEFINED_BENEFIT_FACTOR]
			   ,[FPL_DEFINED_BENEFIT_FACTOR_MAX]
			   ,[FPL_DEFINED_BENEFIT_FACTOR_MIN]
			   ,[FPL_DEFINED_CONTRIB_FACTOR]
			   ,[FPL_DEFINED_CONTRIB_FACTOR_MAX]
			   ,[FPL_DEFINED_CONTRIB_FACTOR_MIN]
			   ,[FPL_DISCON_REDUCE_FACTOR]
			   ,[FPL_DISCON_REDUCE_FACTOR_MAX]
			   ,[FPL_DISCON_REDUCE_FACTOR_MIN]
			   ,[FPL_ES_ACTUARIES_FACTOR]
			   ,[FPL_ES_ACTUARIES_FACTOR_MAX]
			   ,[FPL_ES_ACTUARIES_FACTOR_MIN]
			   ,[FPL_ES_INVESTMENT_FACTOR]
			   ,[FPL_ES_INVESTMENT_FACTOR_MAX]
			   ,[FPL_ES_INVESTMENT_FACTOR_MIN]
			   ,[FPL_ES_LEGAL_FACTOR]
			   ,[FPL_ES_LEGAL_FACTOR_MAX]
			   ,[FPL_ES_LEGAL_FACTOR_MIN]
			   ,[FPL_HEALTH_WELFARE_FACTOR]
			   ,[FPL_HEALTH_WELFARE_FACTOR_MAX]
			   ,[FPL_HEALTH_WELFARE_FACTOR_MIN]
			   ,[FPL_HW_ACTUARIES_FACTOR]
			   ,[FPL_HW_ACTUARIES_FACTOR_MAX]
			   ,[FPL_HW_ACTUARIES_FACTOR_MIN]
			   ,[FPL_HW_INVESTMENT_FACTOR]
			   ,[FPL_HW_INVESTMENT_FACTOR_MAX]
			   ,[FPL_HW_INVESTMENT_FACTOR_MIN]
			   ,[FPL_HW_LEGAL_FACTOR]
			   ,[FPL_HW_LEGAL_FACTOR_MAX]
			   ,[FPL_HW_LEGAL_FACTOR_MIN]
			   ,[FPL_NTEE_FACTOR]
			   ,[FPL_NTEE_FACTOR_MAX]
			   ,[FPL_NTEE_FACTOR_MIN]
			   ,[FPL_PLAN_ASSETS_FACTOR]
			   ,[FPL_PLAN_ASSETS_FACTOR_MAX]
			   ,[FPL_PLAN_ASSETS_FACTOR_MIN]
			   ,[FPL_PLAN_FUNDING_FACTOR]
			   ,[FPL_PLAN_FUNDING_FACTOR_MAX]
			   ,[FPL_PLAN_FUNDING_FACTOR_MIN]
			   ,[FPL_PLAN_PARTICIPNT_FACTOR]
			   ,[FPL_PLAN_PARTICIPNT_FACTOR_MAX]
			   ,[FPL_PLAN_PARTICIPNT_FACTOR_MIN]
			   ,[FPL_PROF_CONVERSION_FACTOR]
			   ,[FPL_STOCK_OWNER_FACTOR]
			   ,[FPL_STOCK_OWNER_FACTOR_MAX]
			   ,[FPL_STOCK_OWNER_FACTOR_MIN]
			   ,[FPL_UNUSUAL_RISK_FACTOR]
			   ,[FPL_UNUSUAL_RISK_FACTOR_MAX]
			   ,[FPL_UNUSUAL_RISK_FACTOR_MIN]
			   ,[FPL_UW_INTENSITY_FACTOR]
			   ,[FPL_UW_INTENSITY_FACTOR_MAX]
			   ,[FPL_UW_INTENSITY_FACTOR_MIN]
			   ,[NAICS_FID_CODE_FACTOR]
			   ,[NAICS_FID_CODE_FACTOR_MAX]
			   ,[NAICS_FID_CODE_FACTOR_MIN]
			 )
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[MGMTLIAB_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[FPL_CASH_BALANCE_FACTOR]
			, st.[FPL_CASH_BALANCE_FACTOR_MAX]
			, st.[FPL_CASH_BALANCE_FACTOR_MIN]
			, st.[FPL_CB_ACTUARIES_FACTOR]
			, st.[FPL_CB_ACTUARIES_FACTOR_MAX]
			, st.[FPL_CB_ACTUARIES_FACTOR_MIN]
			, st.[FPL_CB_INVESTMENT_FACTOR]
			, st.[FPL_CB_INVESTMENT_FACTOR_MAX]
			, st.[FPL_CB_INVESTMENT_FACTOR_MIN]
			, st.[FPL_CB_LEGAL_FACTOR]
			, st.[FPL_CB_LEGAL_FACTOR_MAX]
			, st.[FPL_CB_LEGAL_FACTOR_MIN]
			, st.[FPL_CLAIMS_CONVERSION_FACTOR]
			, st.[FPL_CLAIMS_FACTOR]
			, st.[FPL_CLAIMS_FACTOR_MAX]
			, st.[FPL_CLAIMS_FACTOR_MIN]
			, st.[FPL_CLASS_BUSINESS_FACTOR]
			, st.[FPL_CLASS_BUSINESS_FACTOR_MAX]
			, st.[FPL_CLASS_BUSINESS_FACTOR_MIN]
			, st.[FPL_DB_ACTUARIES_FACTOR]
			, st.[FPL_DB_ACTUARIES_FACTOR_MAX]
			, st.[FPL_DB_ACTUARIES_FACTOR_MIN]
			, st.[FPL_DB_INVESTMENT_FACTOR]
			, st.[FPL_DB_INVESTMENT_FACTOR_MAX]
			, st.[FPL_DB_INVESTMENT_FACTOR_MIN]
			, st.[FPL_DB_LEGAL_FACTOR]
			, st.[FPL_DB_LEGAL_FACTOR_MAX]
			, st.[FPL_DB_LEGAL_FACTOR_MIN]
			, st.[FPL_DC_ACTUARIES_FACTOR]
			, st.[FPL_DC_ACTUARIES_FACTOR_MAX]
			, st.[FPL_DC_ACTUARIES_FACTOR_MIN]
			, st.[FPL_DC_INVESTMENT_FACTOR]
			, st.[FPL_DC_INVESTMENT_FACTOR_MAX]
			, st.[FPL_DC_INVESTMENT_FACTOR_MIN]
			, st.[FPL_DC_LEGAL_FACTOR]
			, st.[FPL_DC_LEGAL_FACTOR_MAX]
			, st.[FPL_DC_LEGAL_FACTOR_MIN]
			, st.[FPL_DEFINED_BENEFIT_FACTOR]
			, st.[FPL_DEFINED_BENEFIT_FACTOR_MAX]
			, st.[FPL_DEFINED_BENEFIT_FACTOR_MIN]
			, st.[FPL_DEFINED_CONTRIB_FACTOR]
			, st.[FPL_DEFINED_CONTRIB_FACTOR_MAX]
			, st.[FPL_DEFINED_CONTRIB_FACTOR_MIN]
			, st.[FPL_DISCON_REDUCE_FACTOR]
			, st.[FPL_DISCON_REDUCE_FACTOR_MAX]
			, st.[FPL_DISCON_REDUCE_FACTOR_MIN]
			, st.[FPL_ES_ACTUARIES_FACTOR]
			, st.[FPL_ES_ACTUARIES_FACTOR_MAX]
			, st.[FPL_ES_ACTUARIES_FACTOR_MIN]
			, st.[FPL_ES_INVESTMENT_FACTOR]
			, st.[FPL_ES_INVESTMENT_FACTOR_MAX]
			, st.[FPL_ES_INVESTMENT_FACTOR_MIN]
			, st.[FPL_ES_LEGAL_FACTOR]
			, st.[FPL_ES_LEGAL_FACTOR_MAX]
			, st.[FPL_ES_LEGAL_FACTOR_MIN]
			, st.[FPL_HEALTH_WELFARE_FACTOR]
			, st.[FPL_HEALTH_WELFARE_FACTOR_MAX]
			, st.[FPL_HEALTH_WELFARE_FACTOR_MIN]
			, st.[FPL_HW_ACTUARIES_FACTOR]
			, st.[FPL_HW_ACTUARIES_FACTOR_MAX]
			, st.[FPL_HW_ACTUARIES_FACTOR_MIN]
			, st.[FPL_HW_INVESTMENT_FACTOR]
			, st.[FPL_HW_INVESTMENT_FACTOR_MAX]
			, st.[FPL_HW_INVESTMENT_FACTOR_MIN]
			, st.[FPL_HW_LEGAL_FACTOR]
			, st.[FPL_HW_LEGAL_FACTOR_MAX]
			, st.[FPL_HW_LEGAL_FACTOR_MIN]
			, st.[FPL_NTEE_FACTOR]
			, st.[FPL_NTEE_FACTOR_MAX]
			, st.[FPL_NTEE_FACTOR_MIN]
			, st.[FPL_PLAN_ASSETS_FACTOR]
			, st.[FPL_PLAN_ASSETS_FACTOR_MAX]
			, st.[FPL_PLAN_ASSETS_FACTOR_MIN]
			, st.[FPL_PLAN_FUNDING_FACTOR]
			, st.[FPL_PLAN_FUNDING_FACTOR_MAX]
			, st.[FPL_PLAN_FUNDING_FACTOR_MIN]
			, st.[FPL_PLAN_PARTICIPNT_FACTOR]
			, st.[FPL_PLAN_PARTICIPNT_FACTOR_MAX]
			, st.[FPL_PLAN_PARTICIPNT_FACTOR_MIN]
			, st.[FPL_PROF_CONVERSION_FACTOR]
			, st.[FPL_STOCK_OWNER_FACTOR]
			, st.[FPL_STOCK_OWNER_FACTOR_MAX]
			, st.[FPL_STOCK_OWNER_FACTOR_MIN]
			, st.[FPL_UNUSUAL_RISK_FACTOR]
			, st.[FPL_UNUSUAL_RISK_FACTOR_MAX]
			, st.[FPL_UNUSUAL_RISK_FACTOR_MIN]
			, st.[FPL_UW_INTENSITY_FACTOR]
			, st.[FPL_UW_INTENSITY_FACTOR_MAX]
			, st.[FPL_UW_INTENSITY_FACTOR_MIN]
			, st.[NAICS_FID_CODE_FACTOR]
			, st.[NAICS_FID_CODE_FACTOR_MAX]
			, st.[NAICS_FID_CODE_FACTOR_MIN]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_FPL_FACTOR] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
					AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_FPL_FACTOR] y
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
     
