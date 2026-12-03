-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Drop_Package_Process_Tracking_Table



CREATE PROCEDURE [dbo].[usp_SSIS_Drop_Package_Process_Tracking_Table]
@psPackageName VARCHAR(250),@pnETLLoadID int


AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Drop_Package_Process_Tracking_Table
* Parameters:	@psPackageName VARCHAR(250),
* Purpose: Drops Tracking table once all the processes have been executed
*              
* SP Name: usp_SSIS_Drop_Package_Processes_Tracking_Table
* Example: 
*			
* Created By: rmotiani
* Created On: 22/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vsPackageName AS VARCHAR(250),
@vsSQL AS nvarchar(4000)

SELECT @vsPackageName=@psPackageName
SET @vsSQL=
'
IF EXISTS (select * from edw_staging.dbo.sysobjects where name = ''EtlSsisPackageProcessTracking_@vsPackageName'') 
BEGIN



INSERT INTO ETL.audit.ProcessExecutionLog
(

	PackageProcessID,
	StartTime,
	EndTime,
	Duration,
	ETLLoadID
)


SELECT
PackageProcessID,
StartTime,
EndTime,
Duration,
@pnETLLoadID

FROM edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName


     
DROP TABLE edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName  



END
'


SET @vsSQL=REPLACE(REPLACE(@vsSQL,'@vsPackageName',@vsPackageName),'@pnETLLoadID',@pnETLLoadID)

----PRINT @vsSQL

EXEC edw_staging.dbo.sp_executesql @vsSQL 

SET NOCOUNT OFF

END






