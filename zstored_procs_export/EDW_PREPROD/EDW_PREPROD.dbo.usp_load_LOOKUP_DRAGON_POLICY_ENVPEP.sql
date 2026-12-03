-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_ENVPEP

     
CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY_ENVPEP
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_ENVPEP
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_ENVPEP Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		12/12/2020	 skulkarni		    Initial version.  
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
     
				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ENVPEP];
		
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ENVPEP](
					[subid]
				   ,[dragon_object_id]
				   ,[user_session_id]
				   ,[transaction_id]
				   ,[timestamp]
				   ,[type_of_business]
				   ,[headquarter_state]
				   ,[projected_revenue]
				   ,[estimated_payroll]
				   ,[num_insured_locations]
				   ,[agg_limit]
				   ,[prod_agg_limit]
				   ,[damages_limit]
				   ,[cov_a_selected]
				   ,[cov_a_deductble]
				   ,[cov_a_limit]
				   ,[cov_b_selected]
				   ,[cov_b_deductble]
				   ,[cov_b_limit]
				   ,[cov_c_selected]
				   ,[cov_c_deductble]
				   ,[cov_c_limit]
				   ,[cov_d_selected]
				   ,[cov_d_limit]
				   ,[cov_d1a1_selected]
				   ,[cov_d1a1_deductible]
				   ,[cov_d1a2_selected]
				   ,[cov_d1a2_deductible]
				   ,[cov_d1a3_selected]
				   ,[cov_d1a3_deductible]
				   ,[cov_d1a4_selected]
				   ,[cov_d1a4_deductible]
				   ,[cov_ef_selected]
				   ,[cov_e_limit]
				   ,[cov_e1a_selected]
				   ,[cov_e1a_deductible]
				   ,[cov_e1b_selected]
				   ,[cov_e1b_deductible]
				   ,[cov_f1a_selected]
				   ,[cov_f1a_deductible]
				   ,[cov_f1b_selected]
				   ,[cov_f1b_deductible]
				   ,[cov_f1c_selected]
				   ,[cov_f1c_deductible]
				   ,[cov_f1d_selected]
				   ,[cov_f1d_waiting_period]
				   ,[cov_g1a_selected]
				   ,[cov_g1a_deductible]
				   ,[cov_g1a_limit]
				   ,[cov_g1b_selected]
				   ,[cov_g1b_deductible]
				   ,[cov_g1b_limit]
				   ,[cov_ebl_selected]
				   ,[cov_ebl_deductible]
				   ,[cov_ebl_limit]
				   ,[cov_ebl_agg_selected]
				   ,[cov_ebl_agg_limit]
				   ,[cov_pwe_selected]
				   ,[cov_pwe_deductible]
				   ,[cov_pwe_limit]
				   ,[cov_pwe_part_pct]
				   ,[cov_e1b_retro_date]
				   ,[cov_f_retro_date]
				   ,[cov_g1a_retro_date]
				   ,[cov_g1b_retro_date]
				   ,[cov_ebl_retro_date]
				   ,[cov_abc_sir_deductible]
				   ,[cov_d_sir_deductible]
				   ,[cov_e_sir_deductible]
				   ,[cov_g_sir_deductible]
				) 
				SELECT [subid]
					  ,[dragon_object_id]
					  ,[user_session_id]
					  ,[transaction_id]
					  ,[timestamp]
					  ,[type_of_business]
					  ,[headquarter_state]
					  ,[projected_revenue]
					  ,[estimated_payroll]
					  ,[num_insured_locations]
					  ,[agg_limit]
					  ,[prod_agg_limit]
					  ,[damages_limit]
					  ,[cov_a_selected]
					  ,[cov_a_deductble]
					  ,[cov_a_limit]
					  ,[cov_b_selected]
					  ,[cov_b_deductble]
					  ,[cov_b_limit]
					  ,[cov_c_selected]
					  ,[cov_c_deductble]
					  ,[cov_c_limit]
					  ,[cov_d_selected]
					  ,[cov_d_limit]
					  ,[cov_d1a1_selected]
					  ,[cov_d1a1_deductible]
					  ,[cov_d1a2_selected]
					  ,[cov_d1a2_deductible]
					  ,[cov_d1a3_selected]
					  ,[cov_d1a3_deductible]
					  ,[cov_d1a4_selected]
					  ,[cov_d1a4_deductible]
					  ,[cov_ef_selected]
					  ,[cov_e_limit]
					  ,[cov_e1a_selected]
					  ,[cov_e1a_deductible]
					  ,[cov_e1b_selected]
					  ,[cov_e1b_deductible]
					  ,[cov_f1a_selected]
					  ,[cov_f1a_deductible]
					  ,[cov_f1b_selected]
					  ,[cov_f1b_deductible]
					  ,[cov_f1c_selected]
					  ,[cov_f1c_deductible]
					  ,[cov_f1d_selected]
					  ,[cov_f1d_waiting_period]
					  ,[cov_g1a_selected]
					  ,[cov_g1a_deductible]
					  ,[cov_g1a_limit]
					  ,[cov_g1b_selected]
					  ,[cov_g1b_deductible]
					  ,[cov_g1b_limit]
					  ,[cov_ebl_selected]
					  ,[cov_ebl_deductible]
					  ,[cov_ebl_limit]
					  ,[cov_ebl_agg_selected]
					  ,[cov_ebl_agg_limit]
					  ,[cov_pwe_selected]
					  ,[cov_pwe_deductible]
					  ,[cov_pwe_limit]
					  ,[cov_pwe_part_pct]
					  ,[cov_e1b_retro_date]
					  ,[cov_f_retro_date]
					  ,[cov_g1a_retro_date]
					  ,[cov_g1b_retro_date]
					  ,[cov_ebl_retro_date]
					  ,[cov_abc_sir_deductible]
					  ,[cov_d_sir_deductible]
					  ,[cov_e_sir_deductible]
					  ,[cov_g_sir_deductible]
				  FROM [AW_SRC].[darwin].[DW_POLICY_ENVPEP]
			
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
     
