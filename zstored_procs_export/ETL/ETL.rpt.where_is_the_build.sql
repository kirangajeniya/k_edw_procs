-- Database: ETL
-- Schema: rpt
-- Procedure: where_is_the_build



CREATE  PROC [rpt].[where_is_the_build]
AS
    BEGIN
	
DECLARE @temp_Table_MPLoad TABLE
            (
              PackageProcessID INT ,
              ProcessFlag BIT ,
              ProcessName VARCHAR(250) ,
              StartTime DATETIME ,
              EndTime DATETIME ,
              Duration VARCHAR(10)
            );
        IF EXISTS ( SELECT  1
                    FROM    EDW_Staging.sys.tables
                    WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_Direct_Kalido_Ref_Data' )
            INSERT  INTO @temp_Table_MPLoad
                    SELECT  PackageProcessID ,
                            ProcessFlag ,
                            ProcessName ,
                            StartTime ,
                            EndTime ,
                            Duration
                    FROM    EDW_Staging.dbo.EtlSsisPackageProcessTracking_PKG_ETL_Direct_Kalido_Ref_Data;
        IF EXISTS ( SELECT  1
                    FROM    EDW_Staging.sys.tables
                    WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' )
            INSERT  INTO @temp_Table_MPLoad
                    SELECT  PackageProcessID ,
                            ProcessFlag ,
                            ProcessName ,
                            StartTime ,
                            EndTime ,
                            Duration
                    FROM    EDW_Staging.dbo.EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad e;
        IF EXISTS ( SELECT  1
                    FROM    EDW_Staging.sys.tables
                    WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_Kalido_Attribute_RS_Build' )
            INSERT  INTO @temp_Table_MPLoad
                    SELECT  PackageProcessID ,
                            ProcessFlag ,
                            ProcessName ,
                            StartTime ,
                            EndTime ,
                            Duration
                    FROM    EDW_Staging.dbo.EtlSsisPackageProcessTracking_PKG_ETL_ALL_Kalido_Attribute_RS_Build;
        DECLARE @count INT;
        BEGIN 
            Declare @Env varchar(10),
@Min int,
@operator nvarchar(20),
@lastrun datetime,
@logDay int;
select @Env=domain from etl.support.server_domain
select @Min=Case when @Env='PRD' then 1275 else 300 end
select @logDay=Case when @Env='PRD' then 3 else 60 end
select @operator=case when @Env='PRD' then 'AWACGBL\srv-edw' else 'AWACGBL\srv-edw-uat' end;
select @lastrun=case when @Env!='PRD' and getdate()>=DATEADD(Mi,@Min,DATEADD(DAY,DATEDIFF(DAY,0,getdate()),0)) then dateadd(Mi,@Min,dateadd(day,datediff(day,0,GETDATE()-1),0)) else dateadd(Mi,@Min,dateadd(day,datediff(day,0,GETDATE()-1),0)) end;/*As UAT build take more than a day to complete, I am setting lastrun as previous day.if we search result on second day, it will give results from MP start day.so, if we run MP on 15th due to this lastrun condition we can get results from 14th.if it fails on 16th, it show results from 15th.*/
select @lastrun=case when @Env='PRD' and getdate()>=DATEADD(Mi,@Min,DATEADD(DAY,DATEDIFF(DAY,0,getdate()),0)) then dateadd(Mi,@Min,dateadd(day,datediff(day,0,GETDATE()-0),0)) else dateadd(Mi,@Min,dateadd(day,datediff(day,0,GETDATE()-1),0)) end;
            SELECT  @count = COUNT(*)
            FROM    @temp_Table_MPLoad;
            IF ( @count > 0 )
                BEGIN
                    SELECT  pkg.PackageName AS "Package Name"  ,
                            CASE Status
                              WHEN 0 THEN 'Running'
                              WHEN 1 THEN 'Success'
                              WHEN 2 THEN 'Fail'
                            END "Package Execution Result",
pkg.Description,
                            pkg.StartTime AS "Start Time" ,
                            pkg.EndTime AS "End Time" ,
                            b.avg_runtime AS "Average_Runtime" ,
                            DATEDIFF(mi, pkg.StartTime, GETDATE()) AS "Executed_Time_Current_Load" ,
                            b.avg_runtime - DATEDIFF(mi, pkg.StartTime,
                                                     GETDATE()) AS Remain_Time_Complete ,
                            CASE WHEN LEN(pkg.Duration) = 0
                                      OR LEN(pkg.Duration) IS NULL
                                 THEN 'Package Is Executing'                       
WHEN LEN(pkg.Duration) > 1
                                 THEN CAST(( CAST(SUBSTRING(pkg.Duration, 1, 2) AS INT)
                                             * 60
                                             + CAST(SUBSTRING(pkg.Duration, 4,
                                                              2) AS INT)
                                             + CAST(SUBSTRING(pkg.Duration, 7,
                                                              2) AS INT) / 60 ) AS VARCHAR)
                            END "Duration_CurrentLoad_Minutes" ,
                            Logs.ProcessName ,
                            Logs.average_runtime AS Process_Avg_Run_Time ,
                            Logs.average_runtime - DATEDIFF(mi,
                                                            Process.StartTime,
                                                            GETDATE()) AS Process_Remain_Time_Complete ,
                            Process.StartTime AS Process_StartTime ,
                            Process.EndTime AS Process_EndTime ,
                            Process.Duration AS Process_Duration
                    FROM    audit.PackageExecutionLog pkg
                            LEFT JOIN ( SELECT  PackageName ,
                                                AVG(DATEDIFF(MINUTE, StartTime,
                                                             EndTime)) AS avg_runtime
                                        FROM    audit.PackageExecutionLog
                                        WHERE   StartTime > @lastrun-360
                                        GROUP BY PackageName
                                      ) AS b ON b.PackageName = pkg.PackageName
                            LEFT JOIN ( SELECT  Logs.PackageProcessID ,
                                                package.PackageName ,
                                                Process.ProcessName ,
                                                AVG(DATEDIFF(MINUTE, StartTime,
                                                             EndTime)) AS average_runtime
                                        FROM    ETL.audit.ProcessExecutionLog Logs
                                                JOIN ETL.admin.EtlSsisPackageProcess packageprocess --get processing order,group etc
                                                ON Logs.PackageProcessID = packageprocess.PackageProcessID
                                                JOIN ETL.admin.EtlSsisPackage package --get package name
                                                ON packageprocess.PackageID = package.PackageID
                                                JOIN ETL.admin.EtlSsisProcess Process --get process information
                                                ON packageprocess.ProcessID = Process.ProcessID
                                        WHERE   Logs.StartTime > getdate()-@logDay
                                        GROUP BY Logs.PackageProcessID ,
                                                package.PackageName ,
                                                Process.ProcessName
                                      ) AS Logs ON pkg.PackageName = Logs.PackageName
                            LEFT JOIN @temp_Table_MPLoad Process ON Logs.PackageProcessID = Process.PackageProcessID
                    WHERE   pkg.StartTime >= @lastrun
                            AND Operator = @operator
                            AND Status IN ( 0, 2 )
                            AND pkg.PackageName != 'PKG_ETL_Fineos'
                            AND Process.Duration IS NULL
                            AND Process.StartTime IS NOT NULL
                    ORDER BY [START TIME]; 
                END; 
            ELSE
                SELECT  pkg.PackageName AS "Package Name" ,
                        b.average_runtime AS "Average_Runtime" ,
                        DATEDIFF(mi, StartTime, GETDATE()) AS "Executed_Time_Current_Load" ,
                        b.average_runtime - DATEDIFF(mi, StartTime, GETDATE()) AS Remain_Time_Complete ,
                        StartTime AS "Start Time" ,
                        EndTime AS "End Time" ,
                        CASE WHEN LEN(Duration) = 0
                                  OR LEN(Duration) IS NULL
                             THEN 'Package Is Executing'
                             WHEN LEN(Duration) > 1
                             THEN CAST(( CAST(SUBSTRING(Duration, 1, 2) AS INT)
                                         * 60
                                         + CAST(SUBSTRING(Duration, 4, 2) AS INT)
                                         + CAST(SUBSTRING(Duration, 7, 2) AS INT)
                                         / 60 ) AS VARCHAR)
                        END "Duration_CurrentLoad_Minutes" ,
                        CASE Status
                          WHEN 0 THEN 'Runnig'
                          WHEN 1 THEN 'Success'
                          WHEN 2 THEN 'Fail'
                        END "Package Execution Result",
pkg.Description
                FROM    audit.PackageExecutionLog pkg
                        LEFT JOIN ( SELECT  PackageName ,
                                            AVG(DATEDIFF(MINUTE, StartTime,
                                                         EndTime)) AS average_runtime
                                    FROM    audit.PackageExecutionLog
                                    WHERE   StartTime > @lastrun-360
                                    GROUP BY PackageName
                                  ) AS b ON b.PackageName = pkg.PackageName
                WHERE   pkg.StartTime >= @lastrun
                        AND Operator = @operator
                        AND Status IN ( 0, 2 )
                        AND pkg.PackageName != 'PKG_ETL_Fineos'
                ORDER BY [START TIME]; 
        END;

    END;

 




