-- Database: ETL
-- Schema: rpt
-- Procedure: genius_RT_load_by_day


CREATE PROCEDURE rpt.genius_RT_load_by_day --'test','2011-01-12'
    (
      @ps_user_id VARCHAR(100) ,
      @pdt_from_date DATETIME 
    )
AS /*  
 * Name:		genius_RT_load_by_day  
 * Author:		Neil Reilly  
 * Date:		2011-01-20
 * Description: Returns the details of every run of the PKG_ETL_Genius_RealTime_Source_Extract package for a given day
 * Revision:	
 **		10/22/2014	Robert Mc Gonigle Corrected parameter name typo.
 **                                   Kanban 1267, AccuRev 1008, INC0174584, CCB #4271.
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
            + ISNULL('<parameter name="@pdt_from_date" value = "'
                     + CAST(@pdt_from_date AS VARCHAR) + '"/>', '')
            + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
  
        SELECT  'load' AS a ,
                StartTime ,
                ISNULL(EndTime, GETDATE()) AS EndTime ,
                DATEDIFF(MINUTE, StartTime, ISNULL(EndTime, GETDATE())) duration_sec ,
                Duration ,
                CASE WHEN Status = 0 THEN 'Running'
                     WHEN STATUS = 1 THEN 'Successful'
                     WHEN Status = 2 THEN 'Failed'
                END AS status
        FROM    etl.audit.PackageExecutionLog
        WHERE   ETLLoadID IN (
                SELECT  ETLLoadID
                FROM    etl.audit.PackageExecutionLog
                WHERE   PackageName = 'PKG_ETL_Genius_RealTime_Source_Extract'
                        AND StartTime > @pdt_from_date
                        AND StartTime < @pdt_from_date + 1 )
        UNION ALL
        SELECT  'idle' AS a ,
                StartTime ,
                EndTime ,
                case when 15 - DATEDIFF(MINUTE, StartTime, EndTime) < 0 THEN 0 ELSE 15 - DATEDIFF(MINUTE, StartTime, EndTime) END AS duration_sec ,
                Duration ,
                CASE WHEN Status = 0 THEN 'Running'
                     WHEN STATUS = 1 THEN ''
                     WHEN Status = 2 THEN 'Failed'
                END AS status
        FROM    etl.audit.PackageExecutionLog
        WHERE   ETLLoadID IN (
                SELECT  ETLLoadID
                FROM    etl.audit.PackageExecutionLog
                WHERE   PackageName = 'PKG_ETL_Genius_RealTime_Source_Extract'
                        AND StartTime > @pdt_from_date
                        AND StartTime < @pdt_from_date + 1
                        AND EndTime IS NOT NULL )
  
		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id, @vs_object_name
    END   

