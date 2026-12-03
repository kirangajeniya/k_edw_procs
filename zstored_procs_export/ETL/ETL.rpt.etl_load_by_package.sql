-- Database: ETL
-- Schema: rpt
-- Procedure: etl_load_by_package

  
CREATE PROCEDURE [rpt].[etl_load_by_package] --'Attribute and RS Build Post Load', '2011-01-16 00:00'  
    (
      @ps_package_desc VARCHAR(100) ,
      @pdt_start_time DATETIME = NULL  
    )
AS /*    
 * Name:  rpt.etl_load_by_package  
 * Author:  N Reilly    
 * Date:  2011-01-17  
 * Description: Returns details of a given package name's Master Package ETL run  
 * Revision:   
 * ****************************************************************************************************************/    
    BEGIN    
        SET NOCOUNT ON    
        SET XACT_ABORT ON    
    
/*Template variables:*/    
        DECLARE @v_sproc_name VARCHAR(500)    
        DECLARE @v_object_name VARCHAR(75)    
        DECLARE @v_user_message VARCHAR(8000)    
    
        DECLARE @v_error INT    
        DECLARE @v_error_severity INT    
        DECLARE @v_error_state INT    
    
/*Sproc Logging*/    
        DECLARE @v_startTime DATETIME     
        DECLARE @v_endTime DATETIME     
        DECLARE @v_procID INT    
        DECLARE @v_rows_processed INT    
        DECLARE @v_paramString VARCHAR(MAX)    
        DECLARE @v_paramXML XML   
           
/*Template variables END*/    
    
        SET @v_object_name = 'audit.PackageExecutionLog'    
    
        SET @v_startTime = GETDATE()    
        SET @v_procID = @@PROCID     
        SET @v_error = 0    
        SET @v_rows_processed = 0     
        SET @v_sproc_name = OBJECT_NAME(@@PROCID)    
    
    
        SET @v_paramString = '<parameters>'
            + ISNULL('<parameter name="@ps_package_desc" value = "'
                     + CAST(@ps_package_desc AS VARCHAR) + '"/>', '')
            + ISNULL('<parameter name="@pdt_start_time" value = "'
                     + CAST(@pdt_start_time AS VARCHAR) + '"/>', '')
            + '</parameters>'    
        SET @v_paramXML = CAST(@v_paramString AS XML)    
    
 /*Put your code here*/    
   
        -- DECLARE @pdt_start_time AS DATETIME = '2011-01-16 21:00',  
        --@ps_package_desc VARCHAR(100) = 'Attribute and RS Build Post Load'  
          
        DECLARE @vi_etl_load_id AS INT   
		--SET @ps_package_desc = 'Attribute and RS Build Post Load'
        SELECT  @vi_etl_load_id = MAX(ETLLoadID)
        FROM    etl.audit.PackageExecutionLog
        WHERE   PackageName = 'MPKG_EDW'   
    
        IF @pdt_start_time IS NULL 
            BEGIN                                    
      
                SELECT  @pdt_start_time = MIN(LogicalDate) + 1
                FROM    etl.audit.PackageExecutionLog
                WHERE   ETLLoadID = @vi_etl_load_id  
  
            END   
  
        --SET @pdt_start_time = DATEADD(HOUR, 21, @pdt_start_time)  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' ) 
            BEGIN
                SELECT  CASE WHEN packagename = 'PKG_ETL_ALL_PreLoad'
                             THEN 'Pre load'
                             WHEN packagename LIKE '%Source_Extract%'
                             THEN 'Extract'
                             WHEN ( PackageDesc LIKE '%Load%'
                                    OR PackageDesc LIKE '%Staging Load%'
                                  )
                                  AND PackageDesc NOT LIKE '%Kalido%'
                                  AND PackageDesc NOT LIKE '%Force%'
                                  AND PackageDesc NOT LIKE '%RS Build%'
                             THEN 'Staging'
                             WHEN packagename LIKE '%Kalido_Ref_Data%'
                             THEN 'Kalido'
                             WHEN packagename IN (
                                  'PKG_ETL_ALL_Kalido_Attribute_RS_Build',
                                  'PKG_ETL_ALL_PostLoad' ) THEN 'RS Build'
                             WHEN packagename = 'PKG_RPT_Dashboard'
                             THEN 'Dashboard'
                             WHEN packagename LIKE '%ETL_SalesForce%'
                             THEN 'Sales Force'
                             ELSE 'Unknown'
                        END AS stage ,
                        PackageDesc ,
                        ProcessName ,
                        @pdt_start_time AS kickoff ,
                        run_type ,
                        PackageName ,
                        ordering ,
                        MIN(StartTime) AS StartTime ,
                        MAX(EndTime) AS EndTime ,
                        MAX(expected_end_time) AS expected_endtime ,
                        status ,
                        etl.dbo.fn_Get_Duration(GETDATE(),
                                                DATEADD(second,
                                                        SUM(duration_sec),
                                                        GETDATE())) AS duration ,
                        DATEDIFF(minute, MIN(StartTime), MAX(EndTime)) AS duration_minutes
                FROM    (
        
        --      DECLARE @vi_etl_load_id AS INT   
    
        --SELECT  @vi_etl_load_id = MAX(ETLLoadID)  
        --FROM    etl.audit.PackageExecutionLog  
        --WHERE   PackageName = 'MPKG_EDW'   
                          SELECT    'Attribute and RS Build Post Load' AS PackageDesc ,
                                    [ProcessName] ,
                                    'actual' AS run_type ,
                                    2 AS ordering ,
                                    'PKG_ETL_ALL_PostLoad' AS PackageName ,
                                    [StartTime] ,
                                    ISNULL([EndTime], GETDATE()) AS EndTime ,
                                    [EndTime] AS expected_end_time ,
                                    CASE WHEN starttime IS NOT NULL
                                              AND [EndTime] IS NULL
                                         THEN 'Running'
                                         WHEN starttime IS NOT NULL
                                              AND [EndTime] IS NOT NULL
                                         THEN 'Success'
                                         ELSE 'Queued'
                                    END AS status ,
                                    [Duration] ,
                                    0 AS duration_sec
                          FROM      [EDW_Staging].[dbo].[EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad]
                          UNION ALL
                          SELECT  DISTINCT
                                    PackageDesc ,
                                    p.ProcessName ,
                                    'actual' AS run_type ,
                                    CASE WHEN a.Status = 0 THEN 2
                                         WHEN a.Status = 1 THEN 2
                                         WHEN a.Status = 2 THEN 3
                                         ELSE 4
                                    END AS ordering ,
                                    esp.PackageName ,
                                    ISNULL(pel.StartTime, e.StartTime) AS StartTime ,
                                    CASE WHEN a.Status = 0
                                         THEN ISNULL(pel.EndTime, GETDATE())
                                         WHEN a.Status != 0 THEN pel.EndTime
                                         ELSE ISNULL(pel.EndTime, e.EndTime)
                                    END AS EndTime ,
                                    CASE WHEN a.Status = 0
                                         THEN DATEADD(SECOND, e.duration_sec,
                                                      pel.StartTime)
                                         WHEN a.Status != 0 THEN pel.EndTime
                                         ELSE ISNULL(pel.EndTime, e.EndTime)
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
                                    ISNULL(DATEDIFF(SECOND, pel.StartTime,
                                                    pel.EndTime),
                                           e.duration_sec) AS duration_sec
                          FROM      etl.admin.EtlSsisPackage esp
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                                    LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID
                                    LEFT JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--                          SELECT * FROM etl.admin.EtlSsisProcess esp  
--INNER JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID  
--INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'  
                                    INNER JOIN ( SELECT ProcessName ,
                                                        espp.PackageProcessID ,  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'  
                                                        MIN(StartTime + 1) AS StartTime ,
                                                        MAX(EndTime + 1) AS EndTime ,
                                                        SUM(DATEDIFF(SECOND,
                                                              StartTime,
                                                              EndTime)) AS duration_sec
                                                 FROM   etl.admin.EtlSsisProcess esp
                                                        INNER JOIN etl.admin.EtlSsisPackageProcess espp ON esp.ProcessID = espp.ProcessID
                                                        INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
                                         --FROM   etl.audit.PackageExecutionLog  
                                                 WHERE  ETLLoadID = ( SELECT
                                                              MAX(ETLLoadID)
                                                              FROM
                                                              etl.audit.PackageExecutionLog
                                                              WHERE
                                                              PackageName = 'MPKG_EDW'
                                                              AND StartTime < GETDATE()
                                                              - 1
                                                              AND Status = 1
                                                              )  
                                               -- AND PackageName != 'MPKG_EDW'  
                                                 GROUP BY ProcessName ,
                                                        espp.PackageProcessID
                                               ) e ON pel.PackageProcessID = e.PackageProcessID
                                    LEFT JOIN etl.audit.PackageExecutionLog a ON esp.PackageName = a.packagename
                                                              AND a.ETLLoadID = @vi_etl_load_id
                          WHERE     esp.PackageName != 'MPKG_EDW'
                                    AND pel.ETLLoadID = @vi_etl_load_id
                          UNION ALL
                          SELECT  DISTINCT
                                    PackageDesc ,
                                    ProcessName ,
                                    'expected' AS run_type ,
                                    1 AS ordering ,
                                    a.PackageName ,
                                    pel.StartTime + 1 AS StartTime ,
                                    pel.EndTime + 1 AS EndTime ,
                                    pel.EndTime + 1 AS expected_end_time ,
                                    'Estimate' AS status ,
                                    a.Duration ,
                                    DATEDIFF(SECOND, pel.StartTime,
                                             pel.EndTime) AS duration_sec
                          FROM      etl.admin.EtlSsisPackage esp
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                                    LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                                    LEFT JOIN etl.audit.PackageExecutionLog a ON a.PackageName = esp.packagename
                                    LEFT JOIN etl.audit.ProcessExecutionLog pel ON pel.PackageProcessID = ep.PackageProcessID
                                                              AND a.ETLLoadID = pel.ETLLoadID  
                              
---                          SELECT * FROM etl.admin.EtlSsisProcess esp  
--INNER JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID  
--INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'                              
                          WHERE     a.ETLLoadID = ( SELECT  MAX(ETLLoadID)
                                                    FROM    etl.audit.PackageExecutionLog
                                                    WHERE   PackageName = 'MPKG_EDW'
                                                            AND StartTime < GETDATE()
                                                            - 1
                                                  )
                                    AND a.PackageName != 'MPKG_EDW'
                                    AND a.ETLLoadID != 21483
                        ) AS rpt_results
                WHERE   STATUS != 'Queued'
                        AND PackageDesc = @ps_package_desc
                GROUP BY CASE WHEN packagename = 'PKG_ETL_ALL_PreLoad'
                              THEN 'Pre load'
                              WHEN packagename LIKE '%Source_Extract%'
                              THEN 'Extract'
                              WHEN ( PackageDesc LIKE '%Load%'
                                     OR PackageDesc LIKE '%Staging Load%'
                                   )
                                   AND PackageDesc NOT LIKE '%Kalido%'
                                   AND PackageDesc NOT LIKE '%Force%'
                                   AND PackageDesc NOT LIKE '%RS Build%'
                              THEN 'Staging'
                              WHEN packagename LIKE '%Kalido_Ref_Data%'
                              THEN 'Kalido'
                              WHEN packagename IN (
                                   'PKG_ETL_ALL_Kalido_Attribute_RS_Build',
                                   'PKG_ETL_ALL_PostLoad' ) THEN 'RS Build'
                              WHEN packagename = 'PKG_RPT_Dashboard'
                              THEN 'Dashboard'
                              WHEN packagename LIKE '%ETL_SalesForce%'
                              THEN 'Sales Force'
                              ELSE 'Unknown'
                         END ,
                        run_type ,
                        PackageDesc ,
                        PackageName ,
                        ProcessName ,
                        status ,
                        ordering
                ORDER BY StartTime
            END 
       
        IF NOT EXISTS ( SELECT  *
                        FROM    EDW_Staging.dbo.sysobjects
                        WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' ) 
            BEGIN
                SELECT  CASE WHEN packagename = 'PKG_ETL_ALL_PreLoad'
                             THEN 'Pre load'
                             WHEN packagename LIKE '%Source_Extract%'
                             THEN 'Extract'
                             WHEN ( PackageDesc LIKE '%Load%'
                                    OR PackageDesc LIKE '%Staging Load%'
                                  )
                                  AND PackageDesc NOT LIKE '%Kalido%'
                                  AND PackageDesc NOT LIKE '%Force%'
                                  AND PackageDesc NOT LIKE '%RS Build%'
                             THEN 'Staging'
                             WHEN packagename LIKE '%Kalido_Ref_Data%'
                             THEN 'Kalido'
                             WHEN packagename IN (
                                  'PKG_ETL_ALL_Kalido_Attribute_RS_Build',
                                  'PKG_ETL_ALL_PostLoad' ) THEN 'RS Build'
                             WHEN packagename = 'PKG_RPT_Dashboard'
                             THEN 'Dashboard'
                             WHEN packagename LIKE '%ETL_SalesForce%'
                             THEN 'Sales Force'
                             ELSE 'Unknown'
                        END AS stage ,
                        PackageDesc ,
                        ProcessName ,
                        @pdt_start_time AS kickoff ,
                        run_type ,
                        PackageName ,
                        ordering ,
                        MIN(StartTime) AS StartTime ,
                        MAX(EndTime) AS EndTime ,
                        MAX(expected_end_time) AS expected_endtime ,
                        status ,
                        etl.dbo.fn_Get_Duration(GETDATE(),
                                                DATEADD(second,
                                                        SUM(duration_sec),
                                                        GETDATE())) AS duration ,
                        DATEDIFF(minute, MIN(StartTime), MAX(EndTime)) AS duration_minutes
                FROM    (
        
        --      DECLARE @vi_etl_load_id AS INT   
    
        --SELECT  @vi_etl_load_id = MAX(ETLLoadID)  
        --FROM    etl.audit.PackageExecutionLog  
        --WHERE   PackageName = 'MPKG_EDW'   
    
  --  SELECT 'Attribute and RS Build Post Load' AS PackageDesc,
  --  [ProcessName],
  --  'actual' AS run_type,
  --  2 AS ordering,
  --  'PKG_ETL_ALL_PostLoad' AS PackageName
  --    ,[StartTime]
  --    ,ISNULL([EndTime], GETDATE() ) AS EndTime
  --    ,[EndTime] AS expected_end_time,
  --    CASE WHEN starttime is NOT NULL AND [EndTime] is null THEN 'Running'  
  --                               WHEN starttime is NOT NULL AND [EndTime] is NOT null THEN 'Success'  
  --                               ELSE 'Queued'  
  --                          END AS status  
  --    ,[Duration], 0 as duration_sec
  --FROM [EDW_Staging].[dbo].[EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad]
  --      UNION ALL 
                          SELECT  DISTINCT
                                    PackageDesc ,
                                    p.ProcessName ,
                                    'actual' AS run_type ,
                                    CASE WHEN a.Status = 0 THEN 2
                                         WHEN a.Status = 1 THEN 2
                                         WHEN a.Status = 2 THEN 3
                                         ELSE 4
                                    END AS ordering ,
                                    esp.PackageName ,
                                    ISNULL(pel.StartTime, e.StartTime) AS StartTime ,
                                    CASE WHEN a.Status = 0
                                         THEN ISNULL(pel.EndTime, GETDATE())
                                         WHEN a.Status != 0 THEN pel.EndTime
                                         ELSE ISNULL(pel.EndTime, e.EndTime)
                                    END AS EndTime ,
                                    CASE WHEN a.Status = 0
                                         THEN DATEADD(SECOND, e.duration_sec,
                                                      pel.StartTime)
                                         WHEN a.Status != 0 THEN pel.EndTime
                                         ELSE ISNULL(pel.EndTime, e.EndTime)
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
                                    ISNULL(DATEDIFF(SECOND, pel.StartTime,
                                                    pel.EndTime),
                                           e.duration_sec) AS duration_sec
                          FROM      etl.admin.EtlSsisPackage esp
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                                    LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID
                                    LEFT JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--                          SELECT * FROM etl.admin.EtlSsisProcess esp  
--INNER JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID  
--INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'  
                                    INNER JOIN ( SELECT ProcessName ,
                                                        espp.PackageProcessID ,  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'  
                                                        MIN(StartTime + 1) AS StartTime ,
                                                        MAX(EndTime + 1) AS EndTime ,
                                                        SUM(DATEDIFF(SECOND,
                                                              StartTime,
                                                              EndTime)) AS duration_sec
                                                 FROM   etl.admin.EtlSsisProcess esp
                                                        INNER JOIN etl.admin.EtlSsisPackageProcess espp ON esp.ProcessID = espp.ProcessID
                                                        INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
                                         --FROM   etl.audit.PackageExecutionLog  
                                                 WHERE  ETLLoadID = ( SELECT
                                                              MAX(ETLLoadID)
                                                              FROM
                                                              etl.audit.PackageExecutionLog
                                                              WHERE
                                                              PackageName = 'MPKG_EDW'
                                                              AND StartTime < GETDATE()
                                                              - 1
                                                              AND Status = 1
                                                              )  
                                               -- AND PackageName != 'MPKG_EDW'  
                                                 GROUP BY ProcessName ,
                                                        espp.PackageProcessID
                                               ) e ON pel.PackageProcessID = e.PackageProcessID
                                    LEFT JOIN etl.audit.PackageExecutionLog a ON esp.PackageName = a.packagename
                                                              AND a.ETLLoadID = @vi_etl_load_id
                          WHERE     esp.PackageName != 'MPKG_EDW'
                                    AND pel.ETLLoadID = @vi_etl_load_id
                          UNION ALL
                          SELECT  DISTINCT
                                    PackageDesc ,
                                    ProcessName ,
                                    'expected' AS run_type ,
                                    1 AS ordering ,
                                    a.PackageName ,
                                    pel.StartTime + 1 AS StartTime ,
                                    pel.EndTime + 1 AS EndTime ,
                                    pel.EndTime + 1 AS expected_end_time ,
                                    'Estimate' AS status ,
                                    a.Duration ,
                                    DATEDIFF(SECOND, pel.StartTime,
                                             pel.EndTime) AS duration_sec
                          FROM      etl.admin.EtlSsisPackage esp
                                    LEFT JOIN etl.admin.EtlSsisPackageProcess ep ON esp.PackageID = ep.PackageID
                                    LEFT JOIN etl.admin.EtlSsisProcess p ON ep.ProcessID = p.ProcessID
                                    LEFT JOIN etl.audit.PackageExecutionLog a ON a.PackageName = esp.packagename
                                    LEFT JOIN etl.audit.ProcessExecutionLog pel ON pel.PackageProcessID = ep.PackageProcessID
                                                              AND a.ETLLoadID = pel.ETLLoadID  
                              
---                          SELECT * FROM etl.admin.EtlSsisProcess esp  
--INNER JOIN etl.admin.EtlSsisPackageProcess espp ON p.ProcessID = espp.ProcessID  
--INNER JOIN etl.audit.ProcessExecutionLog pel ON espp.PackageProcessID = pel.PackageProcessID  
--WHERE ETLLoadID = 22525 AND ProcessName = 'usp_STG_TBL_EP_GP'                              
                          WHERE     a.ETLLoadID = ( SELECT  MAX(ETLLoadID)
                                                    FROM    etl.audit.PackageExecutionLog
                                                    WHERE   PackageName = 'MPKG_EDW'
                                                            AND StartTime < GETDATE()
                                                            - 1
                                                  )
                                    AND a.PackageName != 'MPKG_EDW'
                                    AND a.ETLLoadID != 21483
                        ) AS rpt_results
                WHERE   STATUS != 'Queued'
                        AND PackageDesc = @ps_package_desc
                GROUP BY CASE WHEN packagename = 'PKG_ETL_ALL_PreLoad'
                              THEN 'Pre load'
                              WHEN packagename LIKE '%Source_Extract%'
                              THEN 'Extract'
                              WHEN ( PackageDesc LIKE '%Load%'
                                     OR PackageDesc LIKE '%Staging Load%'
                                   )
                                   AND PackageDesc NOT LIKE '%Kalido%'
                                   AND PackageDesc NOT LIKE '%Force%'
                                   AND PackageDesc NOT LIKE '%RS Build%'
                              THEN 'Staging'
                              WHEN packagename LIKE '%Kalido_Ref_Data%'
                              THEN 'Kalido'
                              WHEN packagename IN (
                                   'PKG_ETL_ALL_Kalido_Attribute_RS_Build',
                                   'PKG_ETL_ALL_PostLoad' ) THEN 'RS Build'
                              WHEN packagename = 'PKG_RPT_Dashboard'
                              THEN 'Dashboard'
                              WHEN packagename LIKE '%ETL_SalesForce%'
                              THEN 'Sales Force'
                              ELSE 'Unknown'
                         END ,
                        run_type ,
                        PackageDesc ,
                        PackageName ,
                        ProcessName ,
                        status ,
                        ordering
                ORDER BY StartTime
            END 
                   
    
 /*Sproc Logging*/    
        SET @v_rows_processed = @@ROWCOUNT    
        SET @v_endTime = GETDATE()    
    
        EXEC ETL.rpt.log_sproc_call @v_procID, @v_startTime, @v_endTime,
            @v_rows_processed, @v_error, @v_paramXML, @ps_user_id = 'test'  
    END     
 