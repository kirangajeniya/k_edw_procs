-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Get_Execution_Info











CREATE PROCEDURE [dbo].[usp_SSIS_Get_Execution_Info]
    @psPackageName VARCHAR(50) ,
    @pnErrorFlag BIT = 0
----@vsMessage VARCHAR(8000) OUTPUT
AS 
    BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Get_Execution_Info
* Parameters:	
*			
*  
* Purpose: Gets Error information from PackageExecutionLog
* Source:

* SP Name: [usp_SSIS_Get_Execution_Info]
*  
DECLARE @vsMessage VARCHAR(4000)
EXEC [dbo].[usp_SSIS_Get_Execution_Info] @psPackageName='MPKG_EDW',@pnErrorFlag=0,@vsMessage=@vsMessage OUTPUT
PRINT @vsMessage
*			
* Created By: rmotiani
* Created On: 04/08/2009
* Modified by:

*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsMessage VARCHAR(8000) ,
            @vsSubject AS VARCHAR(8000) ,
            @vsServerName AS VARCHAR(250) ,
            @vnParentLogID INT = 0 ,
            @vsDescription VARCHAR(4000) = NULL
----,@vsPackageName				VARCHAR(50)
            ,
            @vsPackageGuid UNIQUEIDENTIFIER ,
            @vsMachineName VARCHAR(50) ,
            @vsPackageExecutionID UNIQUEIDENTIFIER ,
            @vdtlogicalDate DATETIME= GETDATE() ,
            @vsoperator VARCHAR(50) ,
            @vnETLLoadID INT = 0 ,
            @vnlogID INT = 0

        SELECT  @vnlogID = MAX(LogID)
        FROM    etl.audit.PackageExecutionLog
        WHERE   PackageName = @psPackageName
        SELECT  @vsServerName = CASE WHEN @@SERVERNAME LIKE '%NJT%'
                                     THEN 'NJ UAT'
                                     WHEN @@SERVERNAME LIKE '%NJP%'
                                     THEN 'NJ PROD'
                                     WHEN @@SERVERNAME LIKE '%NJC%'
                                     THEN 'NJ PROD'
                                     WHEN @@SERVERNAME LIKE '%BMT%'
                                     THEN 'BM TEST'
                                     WHEN @@SERVERNAME LIKE '%NJR%'
                                     THEN 'NJ DR'
                                END
					  
					  
				


/*************************************************
Note: The OnError event may not be triggered with Checkpoint. Which means that error description
in packageexecutionlog may be stale (from previous error). Run the on error event to take care of this
*************************************************/


        IF @pnErrorFlag = 1 
            BEGIN
                EXEC [dbo].[usp_SSIS_Event_Package_OnError] @vnlogID, NULL

                SET @vsSubject = @vsServerName + ' - '
                    + 'Job Failure Notification'

                IF @psPackageName = 'MPKG_EDW' 
				BEGIN
					
                    UPDATE  etl.support.etl_alerter
                    SET     number_of_consecutive_alerts = 1
                    WHERE   etl_alerter_key = 2	
					
					UPDATE audit.scoreboard SET alert_sent = 1 WHERE alert_sent IS NULL 

				END
                ELSE 
                    UPDATE  etl.support.etl_alerter
                    SET     number_of_consecutive_alerts = 1
                    WHERE   etl_alerter_key = 11	

	--EXEC etl.support.fire_alert_email 'master_package'
	
            END
        ELSE 
            BEGIN
                SET @vsSubject = @vsServerName + ' - '
                    + 'Job Success Notification'
                UPDATE  etl.support.etl_alerter
                SET     schedule_override = 1
                WHERE   etl_alerter_key = 5
                UPDATE  etl.support.etl_alerter
                SET     number_of_consecutive_alerts = 0
                WHERE   etl_alerter_key = 2
            END


----Also update the child error package descriptions



--IF @pnErrorFlag=1
--BEGIN
--/*****************************************
--Check whether the master package had started
--******************************************/
--SELECT TOP 1 
--@vsPackageGuid=SourceID	,
--@vsPackageExecutionID=Executionid,
--@vsMachineName=Computer,
--@vsoperator=Operator
--FROM etl.dbo.sysssislog
--WHERE source=@psPackageName AND EVENT='OnError' ORDER BY id DESC

--IF NOT EXISTS (SELECT * FROM etl.audit.PackageExecutionLog WHERE ExecutionGuid=@vsPackageExecutionID)
--BEGIN

--SET @vsMessage='Unspecified Error. Check sysssislog table'
--END



--END



        SELECT  @vsMessage = @psPackageName
                + CASE @pnErrorFlag
                    WHEN 0 THEN ': Completed Successfully'
                    ELSE ': Failed with the following information:'
                  END + CHAR(13) + CASE @pnErrorFlag
                                     WHEN 0 THEN ''
                                     ELSE 'Error Description: '
                                          + ISNULL(Description, '') + CHAR(13)
                                   END + 'StartTime: '
                + ISNULL(CONVERT(VARCHAR, StartTime, 120), '') + CHAR(13)
                + 'EndTime: ' + ISNULL(CONVERT(VARCHAR, EndTime, 120), '')
                + CHAR(13) + CASE @pnErrorFlag
                               WHEN 0 THEN ''
                               ELSE 'Failure Task: ' + ISNULL(FailureTask, '')
                                    + CHAR(13)
                             END + 'Duration: ' + ISNULL(Duration, '')
                + CHAR(13) + 'ETLLoadID: ' + ISNULL(CONVERT(VARCHAR, ETLLoadID),
                                                    '')
        FROM    etl.audit.PackageExecutionLog
        WHERE   ---PackageName=@psPackageName AND 
                LogID = @vnLogID


        SELECT  @vsSubject AS vsSubject ,
                @vsMessage AS vsMessage



        SET NOCOUNT OFF



    END





