-- Database: ETL
-- Schema: dbo
-- Procedure: update_etl_controller


CREATE PROCEDURE [dbo].[update_etl_controller]
    @ps_process_name VARCHAR(100) ,  
    @pdt_data_datetime DATETIME = NULL ,  
    @pdt_process_start_datetime DATETIME ,  
    @pdt_process_end_datetime DATETIME ,  
    @pn_max_external_event_id BIGINT = NULL ,  
    @pn_rows_processed BIGINT ,  
    @pn_error_number INT ,  
    @ps_comment NVARCHAR(800) ,  
    @pn_max_processed_event_id BIGINT ,
    @ps_parameter VARCHAR(50) = NULL

AS /*  
 * Name:  update_etl_controller  
 * Author:  Neil Reilly  
 * Date:  2010-10-04  
 * Description: Update the etl controller record for a given process.  
 * Revision:   
 */  
    BEGIN  
        SET nocount ON  
  
		DECLARE @v_rows_processed INT 

        UPDATE  dbo.etl_controller
        SET     data_datetime = ISNULL(@pdt_data_datetime, data_datetime) ,
                rows_processed = @pn_rows_processed ,
                process_start_datetime = @pdt_process_start_datetime ,
                process_end_datetime = @pdt_process_end_datetime ,
                max_processed_external_event_id = @pn_max_external_event_id ,
                error_number = @pn_error_number ,
                comment = @ps_comment ,
                max_processed_event_id = @pn_max_processed_event_id,
				is_running = 0
        WHERE   process_name = @ps_process_name
                AND ( parameter = @ps_parameter
                      OR parameter is NULL
                      OR parameter = ''
                    ) 

		SET @v_rows_processed = ROWCOUNT_BIG()

		-- Check to see if something was updated

		IF @v_rows_processed != 1 
		BEGIN
		/*Log error in error_log table */

			EXEC etl.dbo.insert_error_log @process_name = @ps_process_name,
				@user_message = 'No ETL controller row present', @status = 0,
				@remedy = 'Contact DB-DW'

			EXEC [dbo].[update_etl_controller_monitor]
				@ps_process_name = @ps_process_name,  
				@pdt_data_datetime = @pdt_data_datetime,  
				@pdt_process_start_datetime = @pdt_process_start_datetime,  
				@pdt_process_end_datetime = @pdt_process_end_datetime,  
				@pn_max_external_event_id = @pn_max_external_event_id,  
				@pn_rows_processed = @pn_rows_processed,  
				@pn_error_number = @pn_error_number,  
				@ps_comment = @ps_comment,  
				@pn_max_processed_event_id = @pn_max_processed_event_id,
				@ps_parameter = @ps_parameter
		END

    END  
