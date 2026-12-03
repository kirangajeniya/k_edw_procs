-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Update_Package_Process_Tracking_Flag


CREATE PROCEDURE [dbo].[usp_SSIS_Update_Package_Process_Tracking_Flag]
@psPackageName VARCHAR(250),
@pnProcessingGroup SMALLINT,
@pnProcessID INT

AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Update_Package_Process_Tracking_Flag
* Parameters:	@psPackageName VARCHAR(250),
*				@pnProcessingGroup SMALLINT
*				
				
				
*				
*			
*  
* Purpose: Updates ProcessFlag once the process has been executed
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
@vnProcessID AS INT,
@vsSQL AS varchar(4000)

SELECT @vsPackageName=@psPackageName,@vnProcessingGroup=@pnProcessingGroup,
@vnProcessID=@pnProcessID,

@vsSQL=
'
UPDATE edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName
SET ProcessFlag=1
WHERE ProcessingGroup=''@vnProcessingGroup''
AND ProcessID=@vnProcessID

'

SET @vsSQL=REPLACE(REPLACE(REPLACE(@vsSQL,'@vsPackageName',@vsPackageName),'@vnProcessingGroup',@vnProcessingGroup),
'@vnProcessID',@vnProcessID)

EXEC(@vsSQL)




SET NOCOUNT OFF



END


