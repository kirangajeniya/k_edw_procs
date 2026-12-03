-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Update_Process_Tracking_PreExecution








CREATE PROCEDURE [dbo].[usp_SSIS_Update_Process_Tracking_PreExecution]
@psPackageName VARCHAR(250),
@pnPackageProcessID INT

AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Update_Process_Tracking_PreExecution
* Parameters:	@psPackageName VARCHAR(250),
*				@pnProcessingGroup SMALLINT
*				@pnPackageProcessID INT
				
				
*				
*			
*  
* Purpose: Updates Tracking table on beginning of process
*              
* SP Name: usp_SSIS_Update_Package_Process_Tracking_Flag
* Example: 
*			
* Created By: rmotiani
* Created On: 22/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON


DECLARE @vsPackageName AS VARCHAR(250),@vnProcessingGroup AS SMALLINT,
@vnPackageProcessID AS INT,
@vsSQL AS varchar(4000)

SELECT @vsPackageName=@psPackageName,---@vnProcessingGroup=@pnProcessingGroup,
@vnPackageProcessID=@pnPackageProcessID,


@vsSQL=
'
UPDATE edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName
SET StartTime=getdate()
WHERE PackageProcessID=@vnPackageProcessID
AND StartTime IS NULL

'


SET @vsSQL=REPLACE(REPLACE(@vsSQL,'@vsPackageName',@vsPackageName),'@vnPackageProcessID',@vnPackageProcessID)

EXEC(@vsSQL)




SET NOCOUNT OFF



END








