-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_openbox_accounting_period


CREATE PROCEDURE dbo.usp_update_openbox_accounting_period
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
    
    BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION 

			 -- RESET THE CURRENT 
            UPDATE  EDW_PREPROD.dbo.accounting_periods
            SET     is_current_openbox_period = 0
            WHERE   is_current_openbox_period = 1

			-- SET THE NEXT
            UPDATE  EDW_PREPROD.dbo.accounting_periods
            SET     is_current_openbox_period = 1
            WHERE   accounting_period_key IN (
				-- Openbox closure time is 4 hours ahead due to execution of Insight load job at 15:00, 16:00
                                -- Adjust timing to T minus 5 hours, based upon EDW2 migration
				SELECT  MAX(ap_next.accounting_period_key)
				FROM    EDW_PREPROD.dbo.accounting_periods ap_current
						INNER JOIN EDW_PREPROD.dbo.accounting_periods ap_next ON ap_current.accounting_period_key
															+ 1 = ap_next.accounting_period_key
				WHERE GETDATE() BETWEEN DATEADD(hh,-5, ap_current.accounting_period_close_date) AND ap_next.accounting_period_close_date
			)

			-- CHECK IF SET
			IF NOT EXISTS (SELECT TOP(1) * FROM EDW_PREPROD.dbo.accounting_periods WHERE is_current_openbox_period = 1)
			BEGIN
				;THROW 99001, 'Current Openbox period is not finised', 1
			END 
									
		/*Gather info for etl_controller*/
			
            SET @v_rows_processed = ROWCOUNT_BIG()
            SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)
		                                        

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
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

            SET @v_user_message = 'Error: Loading mapping.openbox_underwriting_transactions (reversals) between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = NULL,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id,
                @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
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