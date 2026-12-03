-- Database: ETL
-- Schema: rpt
-- Procedure: get_latency_checklist


CREATE PROCEDURE [rpt].[get_latency_checklist]
    (
	  @ps_user_id VARCHAR(100) 
    )
AS /*  
 * Name:		rpt.get_latency_checklist  
 * Author:		Neil Reilly
 * Date:		2011-02-09
 * Description: Returns a list of processes/groups that have latency check data defined
 * Revision:	
 **		11/04/2014	Robert Mc Gonigle Corrected parameter name typo.
 **                                   Kanban 1267, AccuRev 1008, INC0174584, CCB #4271.  
 * ****************************************************************************************************************/  
    BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  
        DECLARE @vs_get_latency_checklist VARCHAR(500)  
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
  
        SET @vs_object_name = 'dbo.latency_controller'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_get_latency_checklist = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>'
            + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
  
  
  SELECT DISTINCT
            etl_group_name AS process,
            job_name 
  FROM      etl.dbo.latency_controller
  WHERE     etl_group_name IS NOT NULL
  UNION
  SELECT DISTINCT
            etl_process_name AS process,
            job_name
  FROM      etl.dbo.latency_controller
  WHERE     etl_process_name IS NOT NULL 	
  	
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime, @vdt_end_datetime,
            @vn_rows_processed, @vn_error, @vx_param_XML , @ps_user_id, @vs_object_name
    END   


