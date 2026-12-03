-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Get_Package_Processes










CREATE PROCEDURE [dbo].[usp_SSIS_Get_Package_Processes]
@psPackageName VARCHAR(250),
@pnProcessingGroup SMALLINT

AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Get_Package_Processes
* Parameters:	@psPackageName VARCHAR(250),
*				@pnProcessingGroup SMALLINT
*				


*				
*			
*  
* Purpose: Returns processess as result set executed by a package. These are fed into a FLOP inside SSIS
*              
* SP Name: usp_SSIS_Get_Package_Processes
* Example: 
*			
* Created By: rmotiani
* Created On: 22/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON


DECLARE @vsPackageName AS VARCHAR(250),@vnProcessingGroup AS SMALLINT,
@vsSQL AS varchar(4000)

SELECT @vsPackageName=@psPackageName,@vnProcessingGroup=@pnProcessingGroup,

@vsSQL=
'
SELECT 
PackageProcessID AS vnPackageProcessID,
ProcessArguments AS vsProcessArguments,
ProcessExecutable AS vsProcessExecutable,
ProcessTypeCode AS vsProcessTypeCode,
ProcessName AS vsProcessName
FROM edw_staging.dbo.EtlSsisPackageProcessTracking_@vsPackageName
WHERE ProcessingGroup=''@vnProcessingGroup''
AND ProcessFlag=0
ORDER BY ProcessingOrder

'

SET @vsSQL=REPLACE(REPLACE(@vsSQL,'@vsPackageName',@vsPackageName),'@vnProcessingGroup',@vnProcessingGroup)

EXEC(@vsSQL)




SET NOCOUNT OFF



END




