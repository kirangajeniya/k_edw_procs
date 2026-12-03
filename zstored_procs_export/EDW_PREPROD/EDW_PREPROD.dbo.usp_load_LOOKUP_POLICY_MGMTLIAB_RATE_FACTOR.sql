-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_RATE_FACTOR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_RATE_FACTOR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_RATE_FACTOR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_RATE_FACTOR Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_RATE_FACTOR];	
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_RATE_FACTOR]
		    (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
		           ,[TIMESTAMP]
		           ,[NFP_TYPE_FACTOR]
		           ,[NFP_TYPE_FACTOR_MIN]
		           ,[NFP_TYPE_FACTOR_MAX]
		           ,[NET_INCOME_FACTOR]
		           ,[NET_INCOME_FACTOR_MIN]
		           ,[NET_INCOME_FACTOR_MAX]
		           ,[FUND_BALANCE]
		           ,[FUND_BALANCE_MIN]
		           ,[FUND_BALANCE_MAX]
		           ,[SCOPE_OPERATIONS]
		           ,[SCOPE_OPERATIONS_MIN]
		           ,[SCOPE_OPERATIONS_MAX]
		           ,[COMBINED_FIN_RATIOS_FACTOR]
		           ,[YEARS_IN_BUSINESS_FACTOR]
		           ,[YEARS_IN_BUSINESS_FACTOR_MIN]
		           ,[YEARS_IN_BUSINESS_FACTOR_MAX]
		           ,[TYPE_OF_ORG_FACTOR]
		           ,[TYPE_OF_ORG_FACTOR_MIN]
		           ,[TYPE_OF_ORG_FACTOR_MAX]
		           ,[ZIP_CODE_FACTOR]
		           ,[ZIP_CODE_FACTOR_MIN]
		           ,[ZIP_CODE_FACTOR_MAX]
		           ,[CURRENT_RATIOS_FACTOR]
		           ,[CURRENT_RATIOS_FACTOR_MIN]
		           ,[CURRENT_RATIOS_FACTOR_MAX]
		           ,[QUICK_RATIOS_FACTOR]
		           ,[QUICK_RATIOS_FACTOR_MIN]
		           ,[QUICK_RATIOS_FACTOR_MAX]
		           ,[LEVERAGE_RATIOS_FACTOR]
		           ,[LEVERAGE_RATIOS_FACTOR_MIN]
		           ,[LEVERAGE_RATIOS_FACTOR_MAX]
		           ,[RETURN_ON_EQUITY_FACTOR]
		           ,[RETURN_ON_EQUITY_FACTOR_MIN]
		           ,[RETURN_ON_EQUITY_FACTOR_MAX]
		           ,[MERGERS_ACQUISITION_FACTOR]
		           ,[MERGERS_ACQUISITION_FACTOR_MIN]
		           ,[MERGERS_ACQUISITION_FACTOR_MAX]
		           ,[BANKRUPTCY_FACTOR]
		           ,[BANKRUPTCY_FACTOR_MIN]
		           ,[BANKRUPTCY_FACTOR_MAX]
		           ,[DOWNSIZING_RATE_FACTOR]
		           ,[DOWNSIZING_RATE_FACTOR_MIN]
		           ,[DOWNSIZING_RATE_FACTOR_MAX]
		           ,[DEFENSE_IN_OUT_FACTOR]
		           ,[DEFENSE_IN_OUT_FACTOR_MIN]
		           ,[DEFENSE_IN_OUT_FACTOR_MAX]
			)
		SELECT  
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[MGMTLIAB_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[NFP_TYPE_FACTOR]
			, st.[NFP_TYPE_FACTOR_MIN]
			, st.[NFP_TYPE_FACTOR_MAX]
			, st.[NET_INCOME_FACTOR]
			, st.[NET_INCOME_FACTOR_MIN]
			, st.[NET_INCOME_FACTOR_MAX]
			, st.[FUND_BALANCE]
			, st.[FUND_BALANCE_MIN]
			, st.[FUND_BALANCE_MAX]
			, st.[SCOPE_OPERATIONS]
			, st.[SCOPE_OPERATIONS_MIN]
			, st.[SCOPE_OPERATIONS_MAX]
			, st.[COMBINED_FIN_RATIOS_FACTOR]
			, st.[YEARS_IN_BUSINESS_FACTOR]
			, st.[YEARS_IN_BUSINESS_FACTOR_MIN]
			, st.[YEARS_IN_BUSINESS_FACTOR_MAX]
			, st.[TYPE_OF_ORG_FACTOR]
			, st.[TYPE_OF_ORG_FACTOR_MIN]
			, st.[TYPE_OF_ORG_FACTOR_MAX]
			, st.[ZIP_CODE_FACTOR]
			, st.[ZIP_CODE_FACTOR_MIN]
			, st.[ZIP_CODE_FACTOR_MAX]
			, st.[CURRENT_RATIOS_FACTOR]
			, st.[CURRENT_RATIOS_FACTOR_MIN]
			, st.[CURRENT_RATIOS_FACTOR_MAX]
			, st.[QUICK_RATIOS_FACTOR]
			, st.[QUICK_RATIOS_FACTOR_MIN]
			, st.[QUICK_RATIOS_FACTOR_MAX]
			, st.[LEVERAGE_RATIOS_FACTOR]
			, st.[LEVERAGE_RATIOS_FACTOR_MIN]
			, st.[LEVERAGE_RATIOS_FACTOR_MAX]
			, st.[RETURN_ON_EQUITY_FACTOR]
			, st.[RETURN_ON_EQUITY_FACTOR_MIN]
			, st.[RETURN_ON_EQUITY_FACTOR_MAX]
			, st.[MERGERS_ACQUISITION_FACTOR]
			, st.[MERGERS_ACQUISITION_FACTOR_MIN]
			, st.[MERGERS_ACQUISITION_FACTOR_MAX]
			, st.[BANKRUPTCY_FACTOR]
			, st.[BANKRUPTCY_FACTOR_MIN]
			, st.[BANKRUPTCY_FACTOR_MAX]
			, st.[DOWNSIZING_RATE_FACTOR]
			, st.[DOWNSIZING_RATE_FACTOR_MIN]
			, st.[DOWNSIZING_RATE_FACTOR_MAX]
			, st.[DEFENSE_IN_OUT_FACTOR]
			, st.[DEFENSE_IN_OUT_FACTOR_MIN]
			, st.[DEFENSE_IN_OUT_FACTOR_MAX]
		
		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_RATE_FACTOR] as st
																		
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_RATE_FACTOR] y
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
     
