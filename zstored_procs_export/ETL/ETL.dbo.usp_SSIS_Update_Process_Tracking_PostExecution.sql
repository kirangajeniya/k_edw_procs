-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Update_Process_Tracking_PostExecution







CREATE PROCEDURE [dbo].[usp_SSIS_Update_Process_Tracking_PostExecution]
@psPackageName VARCHAR(250),
@pnPackageProcessID INT

AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Update_Process_Tracking_PostExecution_
* Parameters:	@psPackageName VARCHAR(250),
*				@pnProcessingGroup SMALLINT
*				@pnProcessID INT
				
				
*				
*			
*  
* Purpose: Updates Tracking table on completion of process
*              
* SP Name: usp_SSIS_Update_Package_Process_Tracking_Flag
* Example: 
*			
* Created By: rmotiani
* Created On: 22/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON


DECLARE @vsPackageName AS VARCHAR(250),---@vnProcessingGroup AS SMALLINT,
@vnPackageProcessID AS INT,
@vsSQL AS varchar(4000)

SELECT @vsPackageName=@psPackageName,---@vnProcessingGroup=@pnProcessingGroup,
@vnPackageProcessID=@pnPackageProcessID,

@vsSQL=
'
UPDATE edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName
SET ProcessFlag=1,EndTime=getdate(),Duration=etl.dbo.fn_Get_Duration(StartTime,getdate())
WHERE PackageProcessID=@vnPackageProcessID

'

SET @vsSQL=REPLACE(REPLACE(@vsSQL,'@vsPackageName',@vsPackageName),'@vnPackageProcessID',@vnPackageProcessID)

EXEC(@vsSQL)




SET NOCOUNT OFF



END







