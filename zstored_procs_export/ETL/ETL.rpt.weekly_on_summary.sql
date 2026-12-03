-- Database: ETL
-- Schema: rpt
-- Procedure: weekly_on_summary


CREATE PROCEDURE rpt.weekly_on_summary
AS /*  
 * Name:		rpt.weekly_on_summary  
 * Author:		Neil Reilly	  
 * Date:		2011-07-06
 * Description: Returns a summary of number of on call alerts and response times.
 * Revision:	
 * ****************************************************************************************************************/  
    BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  
        DECLARE @vs_latent_data VARCHAR(500)  
        DECLARE @vs_object_name VARCHAR(75)  
        DECLARE @vs_user_message VARCHAR(8000)  
		DECLARE @ps_used_id VARCHAR(75)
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
  
        SET @vs_object_name = 'support.etl_alerter_history'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_latent_data = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>' + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
  
        DECLARE @v_grace_period TIME ,
            @v_expected_latency DATETIME ,
            @v_dt DATETIME ,
            @v_data_datetime DATETIME ,
            @v_alert_datetime DATETIME        
    
        SELECT  COUNT(*) AS number_of_failures ,
                AVG(response_time_in_minutes) AS average_response_time_in_minutes
        FROM    ( SELECT  DISTINCT
                            alert_datetime ,
                            response_datetime ,
                            DATEDIFF(MINUTE, alert_datetime, response_datetime) AS response_time_in_minutes
                  FROM      etl.support.etl_alerter_history
                  WHERE     etl_alerter_key = 2
                            AND alert_datetime > GETDATE() - 7
                            AND response_datetime IS NOT NULL
                ) AS results
  
		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_used_id, @vs_object_name
    END   

