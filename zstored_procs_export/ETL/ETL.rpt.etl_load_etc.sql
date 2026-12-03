-- Database: ETL
-- Schema: rpt
-- Procedure: etl_load_etc


CREATE PROCEDURE [rpt].[etl_load_etc]
    (
      @ps_user_id VARCHAR(100)
    )
AS /*  
 * Name:		rpt.etl_load_etc  
 * Author:		Neil Reilly  
 * Date:		2011-01-18
 * Description: Returns the ETC for today's master_package ETL load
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
  
  
        SET @vs_param_string = '<parameters>' + '</parameters>'  
        SET @vx_param_XML = CAST(@vs_param_string AS XML)  
  
 /*Put your code here*/  
    
        DECLARE @vn_delay AS INT ,
            @vdt_etc_datetime AS DATETIME

        SELECT  @vdt_etc_datetime = MAX(LogicalDate) + 2
        FROM    etl.audit.PackageExecutionLog
        WHERE   ETLLoadID = ( SELECT    MAX(ETLLoadID)
                              FROM      etl.audit.PackageExecutionLog
                              WHERE     PackageName = 'MPKG_EDW'
                            )

        SELECT  @vn_delay = CASE WHEN DATEDIFF(MINUTE, prev.endtime,
                                               cur.endtime) > 0
                                 THEN DATEDIFF(MINUTE, prev.endtime,
                                               cur.endtime)
                                 ELSE DATEDIFF(MINUTE, prev.starttime,
                                               cur.starttime)
                            END
        FROM    ( SELECT    MAX(PackageName) AS packagename ,
                            DATEADD(minute,
                                    AVG(DATEDIFF(MINUTE, LogicalDate,
                                                 starttime)),
                                    @vdt_etc_datetime - 2) AS starttime ,
                            DATEADD(minute,
                                    AVG(DATEDIFF(MINUTE, LogicalDate,
                                                 GETDATE())),
                                    @vdt_etc_datetime - 2) AS endtime
                  FROM      etl.audit.PackageExecutionLog
                  WHERE     ETLLoadID IN (
                            SELECT  DISTINCT
                                    ETLLoadID
                            FROM    etl.audit.PackageExecutionLog
                            WHERE   PackageName = 'MPKG_EDW'
                                    AND startTime > GETDATE() - 30 )
                            AND PackageName != 'MPKG_EDW'
                            AND Status = 0
                ) AS cur
                INNER JOIN ( SELECT PackageName AS packagename ,
                                    DATEADD(minute,
                                            AVG(DATEDIFF(MINUTE, LogicalDate,
                                                         starttime)),
                                            @vdt_etc_datetime - 2) AS starttime ,
                                    DATEADD(minute,
                                            AVG(DATEDIFF(MINUTE, LogicalDate,
                                                         endtime)),
                                            @vdt_etc_datetime - 2) AS endtime
                             FROM   etl.audit.PackageExecutionLog
                             WHERE  ETLLoadID IN (
                                    SELECT  DISTINCT
                                            ETLLoadID
                                    FROM    etl.audit.PackageExecutionLog
                                    WHERE   PackageName = 'MPKG_EDW'
                                            AND startTime > GETDATE() - 30
                                            AND Status = 1 )
                                    AND PackageName != 'MPKG_EDW'
                                    AND Status = 1
                                    AND ETLLoadID != 24699
                             GROUP BY PackageName
                           ) AS prev ON cur.packagename = prev.packagename                 

        SELECT  DATEADD(MINUTE,
                        AVG(DATEDIFF(MINUTE, LogicalDate, EndTime))
                        + ISNULL(@vn_delay, 0), @vdt_etc_datetime) AS ETC
        FROM    etl.audit.PackageExecutionLog
        WHERE   ETLLoadID IN ( SELECT  DISTINCT
                                        ETLLoadID
                               FROM     etl.audit.PackageExecutionLog
                               WHERE    PackageName = 'MPKG_EDW'
                                        AND startTime > GETDATE() - 30 )
                AND PackageName = 'MPKG_EDW'    
                							AND ETLLoadID != 24699
		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id
    END   
