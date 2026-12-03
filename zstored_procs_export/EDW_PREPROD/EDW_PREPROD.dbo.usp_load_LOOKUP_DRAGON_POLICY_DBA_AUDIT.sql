-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_DBA_AUDIT

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY_DBA_AUDIT
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_DBA_AUDIT
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DBA_AUDIT Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		09/19/2019	 CDA		    Initial version.  
** 
      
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DBA_AUDIT];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DBA_AUDIT]      
		    (
			[PLCY_NBR],
			[SUBID], 
			[DRAGON_OBJECT_ID], 
			[USER_SESSION_ID], 
			[TRANSACTION_ID], 
			[TIMESTAMP], 
			[POLICY_ID], 
			[POLICY_TRX_ID], 
			[CONTRACT], 
			[CITY], 
			[COUNTRY], 
			[CLASS], 
			[RATE_DEFINITION], 
			[AUDIT_FREQUENCY], 
			[AUDIT_PERIOD], 
			[AUDIT_TYPE], 
			[AUDIT_APP_DATE], 
			[PREAUDIT_USN_HC], 
			[PREAUDIT_TCN_HC], 
			[PREAUDIT_LN_HC], 
			[PREAUDIT_USN_REMUN], 
			[PREAUDIT_TCN_REMUN], 
			[PREAUDIT_LN_REMUN], 
			[PREAUDIT_CALC_PREMIUM], 
			[ACTUAL_USN_HC], 
			[ACTUAL_TCN_HC], 
			[ACTUAL_LN_HC], 
			[ACTUAL_USN_REMUN], 
			[ACTUAL_TCN_REMUN], 
			[ACTUAL_LN_REMUN], 
			[ACTUAL_CAL_PREMIUM]			

		    ) 
		SELECT
			att_plcy.PLCY_NBR as PLCY_NBR,
			st.[SUBID], 
			st.[DRAGON_OBJECT_ID], 
			st.[USER_SESSION_ID], 
			st.[TRANSACTION_ID], 
			st.[TIMESTAMP], 
			st.[POLICY_ID], 
			st.[POLICY_TRX_ID], 
			st.[CONTRACT], 
			st.[CITY], 
			st.[COUNTRY], 
			st.[CLASS], 
			st.[RATE_DEFINITION], 
			st.[AUDIT_FREQUENCY], 
			st.[AUDIT_PERIOD], 
			st.[AUDIT_TYPE], 
			st.[AUDIT_APP_DATE], 
			st.[PREAUDIT_USN_HC], 
			st.[PREAUDIT_TCN_HC], 
			st.[PREAUDIT_LN_HC], 
			st.[PREAUDIT_USN_REMUN], 
			st.[PREAUDIT_TCN_REMUN], 
			st.[PREAUDIT_LN_REMUN], 
			st.[PREAUDIT_CALC_PREMIUM], 
			st.[ACTUAL_USN_HC], 
			st.[ACTUAL_TCN_HC], 
			st.[ACTUAL_LN_HC], 
			st.[ACTUAL_USN_REMUN], 
			st.[ACTUAL_TCN_REMUN], 
			st.[ACTUAL_LN_REMUN], 
			st.[ACTUAL_CAL_PREMIUM]

		      		
		  FROM [AW_SRC].[darwin].DW_POLICY_DBA_AUDIT as st 
		
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			--st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
			--		FROM  [AW_SRC].[darwin].[DW_POLICY_DBAWC_CONTRACTS] y
			--		WHERE st.SUBID = y.SUBID 
			--	) AND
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
     
