-- Database: ETL
-- Schema: rpt
-- Procedure: etl_load


CREATE PROCEDURE [rpt].[etl_load]
    (
      @pdt_start_date DATETIME = NULL ,
      @ps_user_id VARCHAR(100)
    )
AS /*      
 * Name:  rpt.etl_load    
 * Author:  N Reilly      
 * Date:  2011-01-17    
 * Description: Returns details of a given date's Master Package ETL run    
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
            + ISNULL('<parameter name="@pdt_start_date" value = "'
                     + CAST(@pdt_start_date AS VARCHAR) + '"/>', '')
            + '</parameters>'      
        SET @vx_param_XML = CAST(@vs_param_string AS XML)      
      
 /*Put your code here*/      
      
      
                --DECLARE @vn_etl_load_id AS INT     
                --  DECLARE @pdt_start_date AS DATETIME  --= '2011-04-17'    
    
                  --SELECT    @vn_etl_load_id = MAX(ETLLoadID)    
                  --FROM      etl.audit.PackageExecutionLog    
                  --WHERE     PackageName = 'MPKG_EDW'
      
        DECLARE @vn_etl_load_id AS INT ,
            @vdt_start_date AS DATETIME    
      
        SELECT  @vn_etl_load_id = MAX(ETLLoadID)
        FROM    etl.audit.PackageExecutionLog
        WHERE   PackageName = 'MPKG_EDW'     


        --IF EXISTS ( SELECT  *
        --            FROM    EDW_Staging.dbo.sysobjects
        --            WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' ) 

        ----IF @pdt_start_date IS NULL     
        --BEGIN                                      
        
        --    SELECT  @pdt_start_date =  CAST(FLOOR(CAST(MAX(LogicalDate) +1 AS FLOAT)) AS DATETIME) ,
        --            @vdt_start_date = CAST(FLOOR(CAST(MAX(LogicalDate) +1 AS FLOAT)) AS DATETIME)
        --    FROM    etl.audit.PackageExecutionLog
        --    WHERE   ETLLoadID = @vn_etl_load_id    

    
        --END     
        
        
        --IF NOT EXISTS ( SELECT  *
        --            FROM    EDW_Staging.dbo.sysobjects
        --            WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' ) 

        --IF @pdt_start_date IS NULL     
        BEGIN                                      
        
            --SELECT  @pdt_start_date =  CAST(FLOOR(CAST(MAX(LogicalDate)  AS FLOAT)) AS DATETIME) ,
            --        @vdt_start_date = CAST(FLOOR(CAST(MAX(LogicalDate)  AS FLOAT)) AS DATETIME)
            --FROM    etl.audit.PackageExecutionLog
            --WHERE   ETLLoadID = @vn_etl_load_id    

			
    
            SELECT  @pdt_start_date = CAST(FLOOR(CAST(MAX(sql_date) AS FLOAT)) AS DATETIME) ,
                    @vdt_start_date = CAST(FLOOR(CAST(MAX(sql_date) AS FLOAT)) AS DATETIME)
            FROM    etl.dbo.day
            WHERE   yesterday = 1       
    
        END     
    
        PRINT @pdt_start_date
        --SET @pdt_start_date = DATEADD(HOUR, 21, @pdt_start_date)    
    
        SELECT  PackageDesc ,
                DATEADD(HOUR, 21, @pdt_start_date) AS kickoff ,
                run_type ,
                PackageName ,
                ordering ,
                MIN(StartTime) AS StartTime ,
                MAX(EndTime) AS EndTime ,
                MAX(expected_end_time) AS expected_endtime ,
                status ,
                etl.dbo.fn_Get_Duration(GETDATE(),
                                        DATEADD(second, SUM(duration_sec),
                                                GETDATE())) AS duration ,
                DATEDIFF(minute, MIN(StartTime), MAX(EndTime)) AS duration_minutes
        FROM    (
                  --        DECLARE @vn_etl_load_id AS INT     
                  --DECLARE @vdt_start_date AS DATETIME = '2011-04-17 00:00'    
    
                  --SELECT    @vn_etl_load_id = MAX(ETLLoadID)    
                  --FROM      etl.audit.PackageExecutionLog    
                  --WHERE     PackageName = 'MPKG_EDW'
                  SELECT  DISTINCT
                            PackageDesc ,
                            'actual' AS run_type ,
                            CASE WHEN a.Status = 0 THEN 2
                                 WHEN a.Status = 1 THEN 2
                                 WHEN a.Status = 2 THEN 3
                                 ELSE 4
                            END AS ordering ,
                            esp.PackageName ,
                            ISNULL(a.StartTime, e.StartTime) AS StartTime ,
                            CASE WHEN a.Status = 0
                                 THEN ISNULL(a.EndTime, GETDATE())
                                 WHEN a.Status != 0 THEN a.EndTime
                                 ELSE ISNULL(a.EndTime, e.EndTime)
                            END AS EndTime ,
                            CASE WHEN a.Status = 0
                                 THEN DATEADD(SECOND, e.duration_sec,
                                              a.StartTime)
                                 WHEN a.Status != 0 THEN a.EndTime
                                 ELSE ISNULL(a.EndTime, e.EndTime)
                            END AS expected_end_time ,
                            CASE WHEN a.Status = 0 THEN 'Running'
                                 WHEN a.Status = 1 THEN 'Success'
                                 WHEN a.Status = 2 THEN 'Fail'
                                 ELSE 'Queued'
                            END AS status ,
                            CASE WHEN a.Status = 0 THEN 'Running'
                                 WHEN a.Status = 1 THEN a.Duration
                                 WHEN a.Status = 2 THEN a.Duration
                                 ELSE 'Queued'
                            END AS duration ,
                            ISNULL(DATEDIFF(SECOND, a.StartTime, a.EndTime),
                                   e.duration_sec) AS duration_sec
                  FROM      etl.admin.EtlSsisPackage esp
                            LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                            LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                            INNER JOIN ( SELECT PackageName ,
                                                MIN(StartTime + 1) AS StartTime ,
                                                MAX(EndTime + 1) AS EndTime ,
                                                SUM(DATEDIFF(SECOND, StartTime,
                                                             EndTime)) AS duration_sec
                                         FROM   etl.audit.PackageExecutionLog
                                         WHERE  ETLLoadID = ( SELECT
                                                              MAX(ETLLoadID)
                                                              FROM
                                                              etl.audit.PackageExecutionLog
                                                              WHERE
                                                              PackageName = 'MPKG_EDW'
                                                              AND StartTime < GETDATE()
                                                              - 1
                                                            )
                                                AND PackageName != 'MPKG_EDW'
                                         GROUP BY PackageName
                                       ) e ON esp.PackageName = e.PackageName
                            LEFT JOIN etl.audit.PackageExecutionLog a ON esp.PackageName = a.packagename
                                                              AND a.ETLLoadID = @vn_etl_load_id --  AND a.Status = 1    
                  WHERE     esp.PackageName != 'MPKG_EDW'
                  UNION ALL    
                                      
                  SELECT  DISTINCT
                            PackageDesc ,
                            'expected' AS run_type ,
                            1 AS ordering ,
                            a.PackageName ,    

                            DATEADD(MINUTE,
                                    AVG(DATEDIFF(Minute, LogicalDate + 1,
                                                 a.StartTime)) , --- 85,
                                    @vdt_start_date) AS StartTime ,
                            DATEADD(MINUTE,
                                    AVG(DATEDIFF(Minute, LogicalDate + 1,
                                                 a.EndTime)), --- 85,
                                    @vdt_start_date) AS EndTime ,
                            DATEADD(MINUTE,
                                    AVG(DATEDIFF(Minute, LogicalDate + 1,
                                                 a.EndTime)) , --- 85,
                                    @vdt_start_date) AS expected_end_time ,
                            'Estimate' AS status ,
                            etl.dbo.fn_Get_Duration(GETDATE(),
                                                    DATEADD(second,
                                                            AVG(DATEDIFF(SECOND,
                                                              a.StartTime,
                                                              a.EndTime)),
                                                            GETDATE())) AS duration ,
                            AVG(DATEDIFF(SECOND, a.StartTime, a.EndTime)) AS duration_sec
                  FROM      etl.admin.EtlSsisPackage esp
                            LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                            LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                            LEFT JOIN etl.audit.PackageExecutionLog a ON a.PackageName = esp.packagename
                  WHERE     a.ETLLoadID IN (
                            SELECT  DISTINCT
                                    ETLLoadID
                            FROM    etl.audit.PackageExecutionLog
                            WHERE   PackageName = 'MPKG_EDW'
                                    AND StartTime > GETDATE() - 30
                                    AND FailureTask IS  NULL
                                    AND ETLLoadID != @vn_etl_load_id )
                            AND a.PackageName != 'MPKG_EDW'
                            AND a.Status = 1
                            AND a.ETLLoadID NOT IN ( 0 )
                            AND a.ParentLogID NOT IN ( 0 )
                  GROUP BY  PackageDesc ,
                            a.PackageName
                ) AS rpt_results
        WHERE   STATUS != 'Queued'
        GROUP BY run_type ,
                PackageDesc ,
                PackageName ,
                status ,
                ordering     
      
 /*Sproc Logging*/      
        SET @vn_rows_processed = @@ROWCOUNT      
        SET @vdt_end_datetime = GETDATE()      
      
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id    
    END 