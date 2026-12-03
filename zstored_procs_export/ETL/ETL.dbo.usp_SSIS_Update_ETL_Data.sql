-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Update_ETL_Data




CREATE PROCEDURE [dbo].[usp_SSIS_Update_ETL_Data]

@psETLKeyToUpdate varchar(50),
@psETLKeyToUpdateFrom varchar(50)


AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Update_ETL_Data
* Parameters:	
*			
*  
* Purpose: Updates CDC Date to Build Date
* Source: D:\ETL_Staging_Scripts\CDCDatesUpdate.sql  
            
* SP Name: [usp_SSIS_Update_CDC_Date]
*  
*			
* Created By: rmotiani
* Created On: 02/06/2009
* Modified by: rmotiani 01/22/2010: Added logic for TIRS failure

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vsETLKeyToUpdate AS varchar(50),
@vsETLKeyToUpdateFrom varchar(50), @vnTIRSStatus TINYINT

SELECT @vsETLKeyToUpdate=@psETLKeyToUpdate,@vsETLKeyToUpdateFrom=@psETLKeyToUpdateFrom

/******************************
Do not update tirs_cdc_date incase the LG_TIRS_Source_Extract_Kalido_Ref_Data fails
*******************************/

IF @vsETLKeyToUpdate='TIRS_CDC_Date'
BEGIN 
SELECT @vnTIRSStatus = Status FROM ETL.audit.PackageExecutionLog
WHERE LogID IN (SELECT MAX(LogID) FROM ETL.audit.PackageExecutionLog
WHERE PackageName='LG_TIRS_Source_Extract_Kalido_Ref_Data'
)

IF @vnTIRSStatus <> 1 RETURN 0----do not update
END

UPDATE    EDW_Staging.dbo._ETLControl
SET              etlData = (SELECT etldata FROM EDW_Staging.dbo._ETLControl WHERE ETLKey=@vsETLKeyToUpdateFrom)
WHERE etlKey=@vsETLKeyToUpdate

SET NOCOUNT OFF



END






