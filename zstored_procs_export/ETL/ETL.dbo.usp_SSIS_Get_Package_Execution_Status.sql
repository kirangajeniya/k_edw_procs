-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Get_Package_Execution_Status


-- Stored Procedure

CREATE PROCEDURE [dbo].[usp_SSIS_Get_Package_Execution_Status]


@psPackageName VARCHAR(50),
@pnETLLoadID INT,
@pnExecutionStatus TINYINT OUTPUT




AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Get_Package_Execution_Status
* Parameters:	
*			
*  
* Purpose: Gets Previous execution status for a given etlloadid. 
* The checkpoint logic for packages in parallel has some flaws. This stored proc returns status of previous execution for a given
* etlloadid. Returns value of Status column from audit.PackageExecutionLog:
*	Status = 0: Running (Incomplete)
*	Status = 1: Complete
*	Status = 2: Failed or not started
* Source:

* SP Name: [usp_SSIS_Get_Package_Execution_Status]
*  
DECLARE @pnExecutionStatus TINYINT
EXEC [dbo].[usp_SSIS_Get_Package_Execution_Status] @psPackageName='MPKG_EDW',@pnETLLoadID=318,@pnExecutionStatus=@pnExecutionStatus OUTPUT
PRINT @pnExecutionStatus
*			
*			
* Created By: rmotiani
* Created On: 04/08/2009
* Modified by: rmotiani 11/21/2009: Added subquery to get the latest Execution Status

*********************************************************************************************************/


SET NOCOUNT ON

SET @pnExecutionStatus=2

SELECT @pnExecutionStatus=[Status] FROM etl.audit.PackageExecutionLog 
WHERE LogID=(
SELECT MAX(LogID) FROM etl.audit.PackageExecutionLog
WHERE PackageName=@psPackageName AND ETLLoadID=@pnETLLoadID
)


SET NOCOUNT OFF



END


