-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_openbox_underwriting_transactions


CREATE PROCEDURE [mapping].[usp_load_openbox_underwriting_transactions]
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
        @v_batch_key INT 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, 'OPENBOX')

    EXEC etl.dbo.get_batch_key @v_process_name, 'OPENBOX',
        @ps_batch_key = @v_batch_key OUTPUT

    IF ( @v_work_to_do = 1 ) 
        BEGIN
	

            BEGIN TRY 

                BEGIN TRANSACTION 
		
                INSERT  INTO mapping.openbox_underwriting_transactions
                        ( transaction_day_key ,
                          accounting_period_key ,
                          adjusted_accounting_period_key ,
                          source_key ,
                          external_key ,
                          deduction_external_key ,
                          policy_mapping_key ,
                          policy_section_mapping_key ,
                          policy_section_detail_key ,
                          policy_section_detail_mapping_key ,
                          coverage_mapping_key ,
                          transaction_amount ,
                          estimated_transaction_amount ,
                          currency_mapping_key ,
                          exchange_rate ,
                          signed_line_percentage ,
                          estimated_signed_line_percentage ,
                          section_status_mapping_key ,
                          transaction_type_mapping_key ,
                          risk_code_mapping_key ,
                          risk_code_split_percentage ,
                          insert_datetime ,
                          start_day_key ,
                          start_datetime ,
                          is_original ,
                          is_reversal ,
                          country_key ,
                          hash_value ,
                          insert_batch_key ,
                          earnings_start_date ,
                          earnings_end_date
                
                        )
                        SELECT  transaction_day_key ,
                                accounting_period_key ,
                                adjusted_accounting_period_key ,
                                source_key ,
                                external_key ,
                                deduction_external_key ,
                                policy_mapping_key ,
                                policy_section_mapping_key ,
                                policy_section_detail_key ,
                                policy_section_detail_mapping_key ,
                                coverage_mapping_key ,
                                transaction_amount ,
                                estimated_transaction_amount ,
                                currency_mapping_key ,
                                exchange_rate ,
                                signed_line_percentage ,
                                estimated_signed_line_percentage ,
                                section_status_mapping_key ,
                                transaction_type_mapping_key ,
                                risk_code_mapping_key ,
                                risk_code_split_percentage ,
                                insert_datetime ,
                                etl.dbo.get_day_key(start_datetime) AS start_day_key ,
                                start_datetime ,
                                1 AS is_original ,
                                0 AS is_reversal ,
                                country_key ,
                                hash_value ,
                                insert_batch_key ,
                                earnings_start_date ,
                                earnings_end_date
                        FROM    (
			MERGE mapping.openbox_underwriting_transactions dest
                USING 
                    ( SELECT    transaction_day_key ,
                                accounting_period_key ,
                                accounting_period_key AS adjusted_accounting_period_key ,
                                source_key ,
                                external_transaction_key AS external_key ,
                                external_transaction_deduction_key AS deduction_external_key ,
                                policy_mapping_key ,
                                policy_section_mapping_key ,
                                policy_section_detail_key ,
                                policy_section_detail_mapping_key ,
                                0 AS coverage_mapping_key ,
                                transaction_amount ,
                                0.00 AS estimated_transaction_amount ,
                                currency_mapping_key ,
                                exchange_rate ,
                                actual_signed_line_percentage AS signed_line_percentage ,
                                estimated_signed_line_percentage ,
                                0 AS section_status_mapping_key ,
                                transaction_type_mapping_key ,
                                risk_code_mapping_key ,
                                risk_code_split_percentage ,
                                1 AS is_original ,
                                0 AS is_reversal ,
                                GETDATE() AS insert_datetime ,
                                start_datetime ,
                                country_key ,
                                hash_value ,
                                earnings_start_date ,
                                earnings_end_date
                      FROM      AW_STG.openbox_insight.stage_underwriting_transactions
                    ) src
                ON ( dest.external_key = src.external_key
                     AND dest.deduction_external_key = src.deduction_external_key
                     AND dest.policy_section_detail_key = src.policy_section_detail_key
                   )
                WHEN NOT MATCHED 
                    THEN INSERT (
                                  transaction_day_key ,
                                  accounting_period_key ,
                                  adjusted_accounting_period_key ,
                                  source_key ,
                                  external_key ,
                                  deduction_external_key ,
                                  policy_mapping_key ,
                                  policy_section_mapping_key ,
                                  policy_section_detail_key ,
                                  policy_section_detail_mapping_key ,
                                  coverage_mapping_key ,
                                  transaction_amount ,
                                  estimated_transaction_amount ,
                                  currency_mapping_key ,
                                  exchange_rate ,
                                  is_original ,
                                  is_reversal ,
                                  signed_line_percentage ,
                                  estimated_signed_line_percentage ,
                                  section_status_mapping_key ,
                                  transaction_type_mapping_key ,
                                  risk_code_mapping_key ,
                                  risk_code_split_percentage ,
                                  insert_datetime ,
                                  start_datetime ,
                                  start_day_key ,
                                  country_key ,
                                  hash_value ,
                                  insert_batch_key ,
                                  earnings_start_date ,
                                  earnings_end_date
			                    )
                         VALUES ( src.transaction_day_key ,
                                  src.accounting_period_key ,
                                  src.adjusted_accounting_period_key ,
                                  src.source_key ,
                                  src.external_key ,
                                  src.deduction_external_key ,
                                  src.policy_mapping_key ,
                                  src.policy_section_mapping_key ,
                                  src.policy_section_detail_key ,
                                  src.policy_section_detail_mapping_key ,
                                  src.coverage_mapping_key ,
                                  src.transaction_amount ,
                                  src.estimated_transaction_amount ,
                                  src.currency_mapping_key ,
                                  src.exchange_rate ,
                                  src.is_original ,
                                  src.is_reversal ,
                                  src.signed_line_percentage ,
                                  src.estimated_signed_line_percentage ,
                                  src.section_status_mapping_key ,
                                  src.transaction_type_mapping_key ,
                                  src.risk_code_mapping_key ,
                                  src.risk_code_split_percentage ,
                                  src.insert_datetime ,
                                  src.start_datetime ,
                                  etl.dbo.get_day_key(GETDATE()) ,
                                  src.country_key ,
                                  src.hash_value ,
                                  @v_batch_key ,
                                  src.earnings_start_date ,
                                  src.earnings_end_date
			                    )
                WHEN MATCHED AND dest.end_day_key IS NULL
                    AND ( dest.hash_value <> src.hash_value )
                    THEN 
				UPDATE   SET
                        dest.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
                        dest.end_datetime = GETDATE(),
                        dest.modify_datetime = GETDATE() ,
                        dest.modify_batch_key = @v_batch_key
                WHEN NOT MATCHED BY SOURCE AND dest.modify_datetime IS NULL
                    AND dest.is_reversal = 0
                    THEN UPDATE
                         SET    dest.end_day_key = etl.dbo.get_day_key( GETDATE()) ,
                                dest.end_datetime = GETDATE(),
								dest.modify_datetime = GETDATE() ,
                                dest.modify_batch_key = @v_batch_key
                OUTPUT
                    $Action Action_Out ,
                    INSERTED.raw_underwriting_transaction_key ,
                    src.transaction_day_key ,
                    src.accounting_period_key ,
                    src.adjusted_accounting_period_key ,
                    src.source_key ,
                    src.external_key ,
                    src.deduction_external_key ,
                    src.policy_mapping_key ,
                    src.policy_section_mapping_key ,
                    src.policy_section_detail_key ,
                    src.policy_section_detail_mapping_key ,
                    src.coverage_mapping_key ,
                    src.transaction_amount ,
                    src.estimated_transaction_amount ,
                    src.currency_mapping_key ,
                    src.exchange_rate ,
                    src.signed_line_percentage ,
                    src.estimated_signed_line_percentage ,
                    src.section_status_mapping_key ,
                    src.transaction_type_mapping_key ,
                    src.risk_code_mapping_key ,
                    src.risk_code_split_percentage ,
                    src.insert_datetime ,
                    src.start_datetime ,
                    src.country_key ,
                    src.hash_value ,
                    @v_batch_key AS insert_batch_key ,
                    src.earnings_start_date ,
                    src.earnings_end_date

			) AS MERGE_OUT
                        WHERE   MERGE_OUT.Action_Out = 'UPDATE'
                                AND source_key IS NOT NULL; 

						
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

                SET @v_user_message = 'Error: Loading mapping.openbox_underwriting_transactions between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
                EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                    @ps_group_name = NULL, @ps_batch_group_name = NULL, @ps_parameter = 'OPENBOX'	
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH	
	
        END


