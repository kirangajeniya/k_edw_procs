-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_tirs_underwriting_reversals


CREATE PROCEDURE [mapping].[usp_load_tirs_underwriting_reversals]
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
    FROM    etl.dbo.check_dependencies(@v_process_name, 'TIRS')

    EXEC etl.dbo.get_batch_key @v_process_name, 'TIRS',
        @ps_batch_key = @v_batch_key OUTPUT


    DECLARE @transaction_datetime AS DATETIME ,
        @transaction_day_key AS INT ,
        @accounting_period_key AS INT ,
        @source_key AS TINYINT  

    SELECT  @source_key = source_key
    FROM    INSIGHT.dbo.sources
    WHERE   source_name = 'TIRS'

    SET @accounting_period_key = AW_STG.dbo.get_accounting_period_key(GETDATE(),
                                                              @source_key)
    SET @transaction_datetime = AW_STG.dbo.get_transaction_date(GETDATE(),
                                                              @source_key)
    SET @transaction_day_key = AW_STG.dbo.get_transaction_day_key(GETDATE(),
                                                              @source_key) 

	--IF (@v_work_to_do = 1)
    BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION 

            SELECT  @last_run_time = process_start_datetime
            FROM    etl.dbo.etl_controller
            WHERE   group_name = 'underwriting_fact_load'
                    AND process_name = 'mapping.usp_load_tirs_underwriting_reversals'

--DELETE insight.mapping.tirs_underwriting_transactions WHERE is_reversal = 1 AND insert_datetime > @last_run_time

            INSERT  INTO INSIGHT.mapping.tirs_underwriting_transactions
                    ( transaction_day_key ,
                      accounting_period_key ,
                      adjusted_accounting_period_key ,
                      source_key ,
                      external_key ,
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
                      is_estimate ,
                      is_actual ,
                      is_original ,
                      is_reversal ,
                      risk_code_mapping_key ,
                      risk_code_split_percentage ,
                      reversal_of ,
                      reversal_date ,
                      insert_datetime ,
                      modify_datetime ,
                      start_datetime ,
                      end_datetime ,
                      start_day_key ,
                      end_day_key ,
                      hash_value ,
                      insert_batch_key 
                    )
                    SELECT  @transaction_day_key ,
                            @accounting_period_key ,
                            @accounting_period_key ,
                            source_key , -- source_key - tinyint
                            external_key , -- external_key - int
                            policy_mapping_key , -- policy_mapping_key - int
                            policy_section_mapping_key , -- policy_section_mapping_key - int
                            policy_section_detail_key ,
                            policy_section_detail_mapping_key , -- policy_section_detail_mapping_key - int
                            coverage_mapping_key , -- coverage_mapping_key - int
                            -transaction_amount , -- transaction_amount - money
                            -estimated_transaction_amount , -- estimated_transaction_amount - money
                            currency_mapping_key , -- currency_mapping_key - smallint
                            exchange_rate , -- exchange_rate - decimal
                            signed_line_percentage , -- signed_line_percentage - numeric
                            estimated_signed_line_percentage , -- estimated_signed_line_percentage - numeric
                            section_status_mapping_key , -- section_status_mapping_key - smallint
                            transaction_type_mapping_key , -- transaction_type_mapping_key - smallint
                            is_estimate , -- is_estimate - bit
                            is_actual , -- is_actual - bit
                            0 , -- is_original - bit
                            1 , -- is_reversal - bit
                            risk_code_mapping_key ,
                            risk_code_split_percentage ,
                            raw_underwriting_transaction_key , -- reversal_of - int
                            end_datetime , -- reversal_date - date
                            GETDATE() , -- insert_datetime - datetime
                            NULL , -- modify_datetime - datetime
                            end_datetime , -- start_datetime - datetime
                            end_datetime , -- end_datetime - datetime
                            end_day_key , -- start_day_key - int
                            end_day_key , -- end_day_key - int
                            hash_value , -- hash_value - nvarchar(32)
                            modify_batch_key 
                    FROM    mapping.tirs_underwriting_transactions t
                    WHERE   t.is_reversal != 1
                            AND ( t.modify_batch_key >= @v_batch_key
                                  OR EXISTS ( SELECT    policy_section_detail_mapping_key
                                              FROM      INSIGHT.dbo.policy_bridges p
                                              WHERE     p.modify_batch_key >= @v_batch_key
                                                        AND p.policy_mapping_key = t.policy_mapping_key
                                                        AND p.policy_section_mapping_key = t.policy_section_mapping_key
                                                        AND p.policy_section_detail_mapping_key = t.policy_section_detail_mapping_key
														)
                                ) 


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
                @ps_parameter = 'TIRS'										

            COMMIT TRANSACTION 

        END TRY

        BEGIN CATCH

            IF @@TRANCOUNT > 0 
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading mapping.tirs_underwriting_transactions (reversals) between '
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
                @ps_parameter = 'TIRS'				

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



