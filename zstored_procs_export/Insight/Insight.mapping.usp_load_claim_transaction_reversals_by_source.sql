-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_claim_transaction_reversals_by_source


CREATE PROCEDURE mapping.usp_load_claim_transaction_reversals_by_source
@ps_source_system VARCHAR(10)  
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT ,
        @last_run_time DATETIME 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_system)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_system,
        @ps_batch_key = @v_batch_key OUTPUT
    
    BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION 
	
			INSERT INTO mapping.claim_transactions
			        ( claim_key ,
			          source_key ,
			          external_key ,
			          claim_mapping_key ,
			          accounting_period_key ,
			          account_year ,
			          adjusted_accounting_period_key ,
			          movement_date ,
			          transaction_type_mapping_key ,
			          is_external ,
			          payment_transaction_key ,
			          payment_type ,
			          settlement_exchange_rate ,
			          settlement_currency_mapping_key ,
			          original_exchange_rate ,
			          original_currency_mapping_key ,
			          reserve_in_original_currency ,
			          reserve_ac_in_original_currency ,
			          reserve_lae_in_original_currency ,
			          reserve_lae_fgu_in_original_currency ,
			          reserve_exchange_rate ,
			          reserve_currency_mapping_key ,
			          reserve_in_settlement_currency ,
			          indemnity_in_original_currency ,
			          indemnity_fgu_in_original_currency ,
			          expense_in_original_currency ,
			          expense_fgu_in_original_currency ,
			          awac_expense_in_original_currency ,
			          recovery_amount_in_original_currency ,
			          reinstatement_premium_in_original_currency ,
			          brokerage_in_original_currency ,
			          tax_in_original_currency ,
			          incurred_in_original_currency ,
			          outstanding_losses_in_original_currency ,
			          outstanding_losses_in_USD ,
			          paid_in_settlement_currency ,
			          paid_in_original_currency ,
			          paid_in_USD ,
			          start_day_key ,
			          end_day_key ,
			          start_datetime, 
					  end_datetime,
					  hash_value,
			          insert_datetime ,
					  insert_batch_key ,
					  reversal_of,
					  is_original,
					  is_reversal,
					  reversal_date			          
			        )
					SELECT  ct.claim_key ,
					        ct.source_key ,
					        ct.external_key ,
					        ct.claim_mapping_key ,
					        d.accounting_period_key ,
                            ct.account_year ,
					        d.accounting_period_key , -- adjusted accounting period
                            ct.movement_date ,
					        ct.transaction_type_mapping_key ,
					        ct.is_external ,
					        ct.payment_transaction_key ,
					        ct.payment_type ,
					        ct.settlement_exchange_rate ,
					        ct.settlement_currency_mapping_key ,
					        ct.original_exchange_rate ,
					        ct.original_currency_mapping_key ,
					        -ct.reserve_in_original_currency ,
					        -ct.reserve_ac_in_original_currency ,
					        -ct.reserve_lae_in_original_currency ,
					        -ct.reserve_lae_fgu_in_original_currency ,
					        ct.reserve_exchange_rate ,
					        ct.reserve_currency_mapping_key ,
					        -ct.reserve_in_settlement_currency ,
					        -ct.indemnity_in_original_currency ,
					        -ct.indemnity_fgu_in_original_currency ,
					        -ct.expense_in_original_currency ,
					        -ct.expense_fgu_in_original_currency ,
					        -ct.awac_expense_in_original_currency ,
					        -ct.recovery_amount_in_original_currency ,
					        -ct.reinstatement_premium_in_original_currency ,
					        -ct.brokerage_in_original_currency ,
					        -ct.tax_in_original_currency ,
					        -ct.incurred_in_original_currency ,
					        -ct.outstanding_losses_in_original_currency ,
					        -ct.outstanding_losses_in_USD ,
					        -ct.paid_in_settlement_currency ,
					        -ct.paid_in_original_currency ,
					        -ct.paid_in_USD ,
					        ct.end_day_key , -- start_day_key reversal has no duration
					        ct.end_day_key , -- end_day_key reversal has no duration
					        ct.end_datetime , -- start_datetime  reversal has no duration
                            ct.end_datetime , -- end_datetime  reversal has no duration
                            ct.hash_value , -- hash_value - nvarchar(32)
                           
							GETDATE() AS insert_datetime ,
					        ct.modify_batch_key AS insert_batch_key ,
					        ct.claim_transaction_key AS reversal_of,  -- reversal of
							0 AS is_original, 
							1 AS is_reversal,
							ct.end_datetime AS reversal_date
							FROM mapping.claim_transactions ct
							JOIN mapping.claims c ON ct.claim_mapping_key = c.claim_mapping_key
							JOIN mapping.policies p ON c.policy_mapping_key = p.policy_mapping_key
							CROSS APPLY AW_STG.dbo.get_transaction_date(GETDATE(),p.inception_date) d
		            WHERE   1=1 
							AND is_original = 1
							AND ct.end_day_key IS NOT NULL
                            AND claim_transaction_key NOT IN (
                            SELECT  reversal_of
                            FROM    Insight.mapping.claim_transactions t
                            WHERE   is_reversal = 1
                                    AND modify_datetime IS NULL )
                            AND ct.modify_datetime > GETDATE() - 6
							
						
		/*Gather info for etl_controller*/
			
            SET @v_rows_processed = ROWCOUNT_BIG()
            SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)
		                                        

		/*Update etl_controller:*/
                       
            EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id,
                @ps_parameter = 'OPENBOX'										
						
            COMMIT TRANSACTION 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading mapping.claim_transactions (reversals) between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

            EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = NULL,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id,
                @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
            EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                @ps_group_name = NULL, @ps_batch_group_name = NULL
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH	
  
    END   