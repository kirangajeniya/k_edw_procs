-- Database: ETL
-- Schema: rpt
-- Procedure: etl_activity_by_day

CREATE PROCEDURE [rpt].[etl_activity_by_day]--  NULL, 'nreilly'
    (
      @pdt_start_date DATETIME = NULL ,
      @pn_start_hour INT = 8,
      @pn_end_hour INT = 20,     
      @ps_user_id VARCHAR(100)
    )
AS /*    
 * Name:  rpt.etl_activity_by_day    
 * Author:  Neil Reilly     
 * Date:  2011-01-19  
 * Description: Returns the ETL activity between 8 AM and 8 PM on a given date  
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
    
        SET @vs_object_name = 'main_table_used_by_sproc'    
    
        SET @vdt_start_datetime = GETDATE()    
        SET @vn_proc_ID = @@PROCID     
        SET @vn_error = 0    
        SET @vn_rows_processed = 0     
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)    
    
        SET @vs_param_string = '<parameters>'
            + ISNULL('<parameter name="@pdt_start_date" value = "'
                     + CAST(@pdt_start_date AS VARCHAR) + '"/>', '')
            + ISNULL('<parameter name="@pn_start_hour" value = "'                     
                     + CAST(@pn_start_hour AS VARCHAR) + '"/>', '')
            + ISNULL('<parameter name="@pn_end_hour" value = "'                     
                     + CAST(@pn_end_hour AS VARCHAR) + '"/>', '')                                          
            + '</parameters>'    
        SET @vx_param_XML = CAST(@vs_param_string AS XML)    
    
 /*Put your code here*/    
    --DECLARE
    --  @pdt_start_date DATETIME = NULL ,
    --  @pn_start_hour INT = 8,
    --  @pn_end_hour INT = 20,     
    --  @ps_user_id VARCHAR(100)
    
        IF @pdt_start_date IS NULL 
            BEGIN                                    
      
                SELECT  @pdt_start_date = CAST(FLOOR(CAST(GETDATE() AS FLOAT)) AS DATETIME)  
  
            END   
              
        DECLARE @vdt_from_datetime AS DATETIME = DATEADD(HOUR, @pn_start_hour,
                                                         @pdt_start_date) ,
            @vdt_to_datetime AS DATETIME = DATEADD(HOUR, @pn_end_hour, @pdt_start_date)  
    
        SELECT  * ,
                ROW_NUMBER() OVER ( PARTITION BY PackageName ORDER BY PackageName, starttime ) AS load_number ,
                ROW_NUMBER() OVER ( ORDER BY starttime ) AS 'RowNumber'
        FROM    ( SELECT    PackageName ,
                            StartTime ,  
     --ROW_NUMBER() OVER ( PARTITION BY PackageName ORDER BY PackageName, starttime ) AS load_number ,  
     --ROW_NUMBER() OVER ( ORDER BY starttime ) AS 'RowNumber' ,  
                            ISNULL(EndTime, GETDATE()) AS EndTime ,
                            DATEDIFF(MINUTE, StartTime,
                                     ISNULL(EndTime, GETDATE())) duration_sec ,
                            Duration ,
                            CASE WHEN Status = 0 THEN 'Running'
                                 WHEN STATUS = 1 THEN 'Successful'
                                 WHEN Status = 2 THEN 'Failed'
                            END AS status
                  FROM      etl.audit.PackageExecutionLog
                  WHERE     StartTime >= @vdt_from_datetime
                            AND StartTime <= @vdt_to_datetime
                  UNION ALL
                  SELECT    PackageName ,
                            StartTime ,
        --ROW_NUMBER() OVER ( PARTITION BY PackageName ORDER BY PackageName, starttime ) AS load_number ,
        --ROW_NUMBER() OVER ( ORDER BY starttime ) AS 'RowNumber',
                            DATEADD(second, run_duration, StartTime) AS EndTime ,
                            run_duration AS duration_sec , dbo.fn_Get_Duration(StartTime, DATEADD(second, run_duration, StartTime))
                            --'00:00:00' 
                            AS Duration ,
                            ExecutionStatus AS status
                  FROM      ( SELECT    j.name AS PackageName ,
                    --CONVERT(CHAR(10), CAST(STR(h.run_date, 8, 0) AS DATETIME), 111) RunDate ,
                    --STUFF(STUFF(RIGHT('000000'
                    --                  + CAST (h.run_time AS VARCHAR(6)), 6), 5,
                    --            0, ':'), 3, 0, ':') RunTime ,
                                        CASE WHEN LEN(run_time) = 6
                                             THEN DATEADD(MINUTE,
                                                          CAST(SUBSTRING(CAST(h.run_time AS CHAR(6)),
                                                              3, 2) AS INT),
                                                          DATEADD(HOUR,
                                                              CAST(( LEFT(CAST(h.run_time AS CHAR(6)),
                                                              2) ) AS INT),
                                                              CONVERT(CHAR(10), CAST(STR(h.run_date,
                                                              8, 0) AS DATETIME), 111)))
                                             WHEN LEN(run_time) = 4
                                             THEN DATEADD(MINUTE,
                                                          CAST(SUBSTRING(CAST(h.run_time AS CHAR(6)),
                                                              1, 2) AS INT),
                                                          CONVERT(CHAR(10), CAST(STR(h.run_date,
                                                              8, 0) AS DATETIME), 111))
                                             WHEN LEN(run_time) = 5
                                             THEN DATEADD(MINUTE,
                                                          CAST(SUBSTRING(CAST(h.run_time AS CHAR(6)),
                                                              2, 2) AS INT),
                                                          DATEADD(HOUR,
                                                              CAST(( LEFT(CAST(h.run_time AS CHAR(6)),
                                                              1) ) AS INT),
                                                              CONVERT(CHAR(10), CAST(STR(h.run_date,
                                                              8, 0) AS DATETIME), 111)))
                                             WHEN LEN(run_time) = 1
                                             THEN CONVERT(CHAR(10), CAST(STR(h.run_date,
                                                              8, 0) AS DATETIME), 111)
                                        END AS StartTime ,
                                        h.run_duration ,
                                        h.run_time ,
                                        CASE h.run_status
                                          WHEN 0 THEN 'Failed'
                                          WHEN 1 THEN 'Successful'
                                          WHEN 2 THEN 'Failed'
                                          WHEN 3 THEN 'Failed'
                                          WHEN 4 THEN 'Running'
                                        END AS ExecutionStatus
                                        --SELECT * 
                              FROM      msdb..sysjobhistory h
                                        INNER JOIN msdb..sysjobs j ON j.job_id = h.job_id
                              WHERE     j.name IN ('etl.tirs_load','etl.genius_load')
                                        AND step_name = '(job outcome)' AND @pdt_start_date = CONVERT(CHAR(10), CAST(STR(h.run_date,
                                                              8, 0) AS DATETIME), 111)
                            ) AS x WHERE StartTime >= @vdt_from_datetime
                            AND StartTime <= @vdt_to_datetime
                ) AS y
          
 /*Sproc Logging*/    
        SET @vn_rows_processed = @@ROWCOUNT    
        SET @vdt_end_datetime = GETDATE()    
    
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id  
    END     