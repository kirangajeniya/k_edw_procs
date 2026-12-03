-- Database: ETL
-- Schema: rpt
-- Procedure: process_history

      
CREATE PROCEDURE rpt.process_history 
    (
      @ps_process_desc VARCHAR(100) ,
      @pn_x_days INT,
      @ps_user_id VARCHAR(100)
    )
AS /*      
 * Name:  rpt.process_history    
 * Author:  N Reilly      
 * Date:  2011-01-17    
 * Description: Returns details of a given process' run history
 * Revision:     
 * ****************************************************************************************************************/      
    BEGIN      
        SET NOCOUNT ON      
        SET XACT_ABORT ON      
     
/*Template variables:*/      
        DECLARE @vs_sproc_name VARCHAR(500)      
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
      
        SET @vs_object_name = 'audit.PackageExecutionLog'        
      
        SET @vdt_start_datetime = GETDATE()      
        SET @vn_proc_ID = @@PROCID       
        SET @vn_error = 0      
        SET @vn_rows_processed = 0       
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)        
      
      
        SET @vs_param_string = '<parameters>'
            + ISNULL('<parameter name="@ps_process_desc" value = "'
                     + CAST(@ps_process_desc AS VARCHAR) + '"/>', '')
            + '</parameters>'      
        SET @vx_param_XML = CAST(@vs_param_string AS XML)      
      
 /*Put your code here*/  
 
 DECLARE @vn_pit AS INT
 
 SELECT @vn_pit =    
      MIN(DATEDIFF(MINUTE,CAST(FLOOR(CAST(StartTime AS float)) -1 AS DATETIME),StartTime))
            FROM    etl.audit.ProcessExecutionLog pel
                INNER JOIN etl.admin.EtlSsisPackageProcess espp ON pel.PackageProcessID = espp.PackageProcessID
                INNER JOIN etl.admin.EtlSsisProcess esp ON espp.ProcessID = esp.ProcessID
        WHERE   ProcessName = @ps_process_desc
                AND StartTime > GETDATE() - @pn_x_days
        

        SELECT  ProcessDesc ,
                CAST(FLOOR(CAST(StartTime AS float)) -1 AS DATETIME) AS StartDate ,
                StartTime AS startdatetime,
                DATEDIFF(MINUTE,CAST(FLOOR(CAST(StartTime AS float)) -1 AS DATETIME),StartTime) - @vn_pit AS pit,
                DATEADD(MINUTE, @vn_pit ,CAST(FLOOR(CAST(GETDATE() AS float)) -1 AS DATETIME)) AS pit_time,
                EndTime ,
                Duration ,
                DATEDIFF(MINUTE,StartTime,EndTime) AS duration_in_minutes
        FROM    etl.audit.ProcessExecutionLog pel
                INNER JOIN etl.admin.EtlSsisPackageProcess espp ON pel.PackageProcessID = espp.PackageProcessID
                INNER JOIN etl.admin.EtlSsisProcess esp ON espp.ProcessID = esp.ProcessID
        WHERE   ProcessName = @ps_process_desc
                AND StartTime > GETDATE() - @pn_x_days
        ORDER BY StartTime
      
      
 /*Sproc Logging*/      
        SET @vn_rows_processed = @@ROWCOUNT      
        SET @vdt_end_datetime = GETDATE()      
      
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id    
    END 