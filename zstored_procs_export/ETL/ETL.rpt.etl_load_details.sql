-- Database: ETL
-- Schema: rpt
-- Procedure: etl_load_details


CREATE PROCEDURE rpt.etl_load_details
    (
      @ps_user_id VARCHAR(100)
    )
AS /*      
 * Name:  rpt.etl_load_details    
 * Author:  N Reilly      
 * Date:  2011-05-10    
 * Description: Returns details ssis errors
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
      
        SET @vs_object_name = 'etl.dbo.sysssislog'        
      
        SET @vdt_start_datetime = GETDATE()      
        SET @vn_proc_ID = @@PROCID       
        SET @vn_error = 0      
        SET @vn_rows_processed = 0       
        SET @vs_sproc_name = OBJECT_NAME(@@PROCID)        
      
      
        SET @vs_param_string = '<parameters>' + '</parameters>'      
        SET @vx_param_XML = CAST(@vs_param_string AS XML)      
      
 /*Put your code here*/      
      
SET NOCOUNT ON

DECLARE @vsMessage VARCHAR(8000), @vsSubject AS VARCHAR(8000), @vsServerName AS VARCHAR(250)


,@vnParentLogID				INT = 0
,@vsDescription				VARCHAR(4000) = NULL
----,@vsPackageName				VARCHAR(50)
,@vsPackageGuid				UNIQUEIDENTIFIER
,@vsMachineName				VARCHAR(50)
,@vsPackageExecutionID		UNIQUEIDENTIFIER
,@vdtlogicalDate			DATETIME=getdate()
,@vsoperator				VARCHAR(50)
,@vnETLLoadID				INT = 0
,@vnlogID					INT = 0
,@vdt_starttime_MPKG_EDW	DATETIME
,@vdt_starttime_MPKG_EDW_MINI_BUILD DATETIME

SELECT @vdt_starttime_MPKG_EDW = isnull(max(StartTime),'2001-01-01 00:00:00.000')
  FROM [ETL].[audit].[PackageExecutionLog]
  where PackageName = 'MPKG_EDW'
  
SELECT @vdt_starttime_MPKG_EDW_MINI_BUILD = isnull(max(StartTime),'2000-01-01 00:00:00.000')
  FROM [ETL].[audit].[PackageExecutionLog]
  where PackageName = 'MPKG_EDW_MINI_BUILD'
  
/*************************************************
Note: The OnError event may not be triggered with Checkpoint. Which means that error description
in packageexecutionlog may be stale (from previous error). Run the on error event to take care of this
*************************************************/

if @vdt_starttime_MPKG_EDW_MINI_BUILD > @vdt_starttime_MPKG_EDW
	begin
		SELECT @vnlogID=MAX(LogID) FROM etl.audit.PackageExecutionLog WHERE PackageName= 'MPKG_EDW_MINI_BUILD'
		SELECT 
		'MPKG_EDW_MINI_BUILD: Completed Successfully ' AS a,
		'StartTime: ' + ISNULL(CONVERT(VARCHAR,StartTime,120),'')  AS b,
		'EndTime: ' + ISNULL(CONVERT(VARCHAR,EndTime,120),'') AS c,
		'Duration: ' + ISNULL(Duration,'') AS d,
		'ETLLoadID: ' + ISNULL(CONVERT(VARCHAR,ETLLoadID),'') AS e
		FROM etl.audit.PackageExecutionLog
		WHERE ---PackageName=@psPackageName AND 
		LogID=@vnLogID
	end
else
	begin
		SELECT @vnlogID=MAX(LogID) FROM etl.audit.PackageExecutionLog WHERE PackageName= 'MPKG_EDW'
		SELECT 
		'MPKG_EDW: Completed Successfully ' AS a,
		'StartTime: ' + ISNULL(CONVERT(VARCHAR,StartTime,120),'')  AS b,
		'EndTime: ' + ISNULL(CONVERT(VARCHAR,EndTime,120),'') AS c,
		'Duration: ' + ISNULL(Duration,'') AS d,
		'ETLLoadID: ' + ISNULL(CONVERT(VARCHAR,ETLLoadID),'') AS e
		FROM etl.audit.PackageExecutionLog
		WHERE ---PackageName=@psPackageName AND 
		LogID=@vnLogID
	end


	
		
 /*Sproc Logging*/   
        SET @vn_rows_processed = @@ROWCOUNT      
        SET @vdt_end_datetime = GETDATE()      
      
        EXEC etl.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime,
            @vdt_end_datetime, @vn_rows_processed, @vn_error, @vx_param_XML,
            @ps_user_id    
    END 

