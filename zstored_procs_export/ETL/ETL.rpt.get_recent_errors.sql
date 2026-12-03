-- Database: ETL
-- Schema: rpt
-- Procedure: get_recent_errors


CREATE  PROCEDURE rpt.get_recent_errors
    (
	  @ps_used_id VARCHAR(100)   
    )
AS 

/*  
 * Name:		rpt.get_recent_errors  
 * Author:		Neil Reilly	  
 * Date:		2012-09-04
 * Description: Returns the errors logged in the last 1 hour
 * Revision:	
 * ****************************************************************************************************************/  

    BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  

        DECLARE @vs_data_latency VARCHAR(500)  
        DECLARE @vs_object_name VARCHAR(75)  
        DECLARE @vs_user_message VARCHAR(8000)  
  
        DECLARE @vn_error INT  
        DECLARE @vn_error_severity INT  
        DECLARE @vn_error_state INT  
  
/*Sproc Logging*/  
        DECLARE @vdt_start_datetime DATETIME   
        DECLARE @vdt_end_datetime DATETIME   
        DECLARE @vn_proc_ID INT  
        DECLARE @vn_rows_processed INT  
        DECLARE @vs_param_string VARCHAR(MAX)  
        DECLARE @vx_param_XML XML 
         
/*Template variables END*/  
  
        SET @vs_object_name = 'error_log'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_data_latency = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>'
            + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
  
          DECLARE @v_grace_period TIME ,
            @v_expected_latency DATETIME ,
            @v_dt DATETIME ,
            @v_data_datetime DATETIME ,
            @v_alert_datetime DATETIME      
      
			SELECT date_time_inserted ,
				process_name ,
				user_message ,
				SQLErrorMessage
			FROM   etl.dbo.error_log
			WHERE  date_time_inserted > DATEADD(HOUR, -1, GETDATE())
		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime, @vdt_end_datetime,
            @vn_rows_processed, @vn_error, @vx_param_XML , @ps_used_id, @vs_object_name
    END
