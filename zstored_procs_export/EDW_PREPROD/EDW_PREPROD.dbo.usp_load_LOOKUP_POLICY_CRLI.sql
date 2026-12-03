-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_CRLI

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_CRLI
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_CRLI
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_CRLI Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/29/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_CRLI];
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_CRLI]
			(
				[PLCY_NBR]
				,[SUBID]
				,[TRANSACTION_ID]
				,[USER_SESSION_ID]
				,[DRAGON_OBJECT_ID]
				,[TIMESTAMP]
				,[TOTAL_REVENUES]
				,[NUMBER_OF_EMPLOYEES]
				,[NUMBER_OF_SUBCONTRACTORS]
				,[NUMBER_OF_PI]
				,[NUMBER_OF_CRC]
				,[NUMBER_OF_CRA]
				,[PHYSICIANS_1A]
				,[PHYSICIANS_1]
				,[PHYSICIANS_2A]
				,[PHYSICIANS_2B]
				,[PHYSICIANS_3]
				,[PHYSICIANS_4]
				,[PHYSICIANS_5]
				,[PHYSICIANS_6]
				,[PHYSICIANS_7]
				,[PHYSICIANS_8]
				,[PHYSICIANS_9]
				,[FTE_1A]
				,[FTE_1]
				,[FTE_2A]
				,[FTE_2B]
				,[FTE_3]
				,[FTE_4]
				,[FTE_5]
				,[FTE_6]
				,[FTE_7]
				,[FTE_8]
				,[FTE_9]
				,[CRLI_LIMIT_IA_IB]
				,[CRLI_LIMIT_AGG_IA_IB]
				,[CRLI_LIMIT_IC]
				,[CRLI_LIMIT_AGG_CRISIS_MGMT]
				,[CRLI_RET_IA_IB]
				,[CRLI_RET_IC]
				,[NUMBER_OF_CONTRACTED_PI]
				,[NUMBER_OF_CONTRACTED_CRC]
				,[NUMBER_OF_CONTRACTED_CRA]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[CRLI_SUBID]
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[DRAGON_OBJECT_ID]
			, st.[TIMESTAMP]
			, st.[TOTAL_REVENUES]
			, st.[NUMBER_OF_EMPLOYEES]
			, st.[NUMBER_OF_SUBCONTRACTORS]
			, st.[NUMBER_OF_PI]
			, st.[NUMBER_OF_CRC]
			, st.[NUMBER_OF_CRA]
			, st.[PHYSICIANS_1A]
			, st.[PHYSICIANS_1]
			, st.[PHYSICIANS_2A]
			, st.[PHYSICIANS_2B]
			, st.[PHYSICIANS_3]
			, st.[PHYSICIANS_4]
			, st.[PHYSICIANS_5]
			, st.[PHYSICIANS_6]
			, st.[PHYSICIANS_7]
			, st.[PHYSICIANS_8]
			, st.[PHYSICIANS_9]
			, st.[FTE_1A]
			, st.[FTE_1]
			, st.[FTE_2A]
			, st.[FTE_2B]
			, st.[FTE_3]
			, st.[FTE_4]
			, st.[FTE_5]
			, st.[FTE_6]
			, st.[FTE_7]
			, st.[FTE_8]
			, st.[FTE_9]
			, st.[CRLI_LIMIT_IA_IB]
			, st.[CRLI_LIMIT_AGG_IA_IB]
			, st.[CRLI_LIMIT_IC]
			, st.[CRLI_LIMIT_AGG_CRISIS_MGMT]
			, st.[CRLI_RET_IA_IB]
			, st.[CRLI_RET_IC]
			, st.[NUMBER_OF_CONTRACTED_PI]
			, st.[NUMBER_OF_CONTRACTED_CRC]
			, st.[NUMBER_OF_CONTRACTED_CRA]

		FROM AW_SRC.darwin.DW_POLICY_CRLI as st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.CRLI_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].[DW_POLICY_CRLI] y
										WHERE st.CRLI_SUBID = y.CRLI_SUBID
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
     
