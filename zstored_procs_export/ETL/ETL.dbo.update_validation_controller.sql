-- Database: ETL
-- Schema: dbo
-- Procedure: update_validation_controller


CREATE PROCEDURE dbo.update_validation_controller
    @ps_process_name VARCHAR(100) ,
    @pdt_max_valid_data_datetime DATETIME = NULL ,
    @pdt_process_start_datetime DATETIME ,
    @pdt_process_end_datetime DATETIME ,
    @pn_max_valid_id BIGINT = NULL ,
    @ps_comment NVARCHAR(800) ,
    @ps_error_message NVARCHAR(800) = NULL
AS /*  
 * Name:  dbo.update_validation_controller  
 * Author:  Neil Reilly  
 * Date:  2011-07-20  
 * Description: Update the validation controller record for a given process.  
 * Revision:   
 */  
 
    BEGIN  
        SET NOCOUNT ON  

 
        UPDATE  etl.admin.validation_controller
        SET     process_start_datetime = @pdt_process_start_datetime ,
                process_end_datetime = @pdt_process_end_datetime ,
                max_valid_data_day_key = CASE WHEN @pdt_max_valid_data_datetime IS NULL
                                              THEN max_valid_data_day_key
                                              ELSE etl.dbo.get_day_key(@pdt_max_valid_data_datetime)
                                                   - 1
                                         END ,
                max_valid_data_datetime = ISNULL(@pdt_max_valid_data_datetime,
                                                 max_valid_data_datetime) ,
                max_valid_id = @pn_max_valid_id ,
                error_message = @ps_error_message ,
                comment = @ps_comment,
                is_validation_due = 0
        WHERE   process_name = @ps_process_name  
  
    END  
  
            