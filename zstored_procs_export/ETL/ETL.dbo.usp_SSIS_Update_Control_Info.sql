-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Update_Control_Info





CREATE PROCEDURE [dbo].[usp_SSIS_Update_Control_Info]




AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Update_Control_Info
* Parameters:	
*			
*  
* Purpose: Updates CDC Date to Build Date
* Source: D:\ETL_Staging_Scripts\CDCDatesUpdate.sql  
            
* SP Name: [usp_SSIS_Update_Control_Info]
*  
*			
* Created By: rmotiani
* Created On: 02/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vdtLogicalDate AS Datetime,@vdtCDCdate AS Datetime



UPDATE EDW_Staging.dbo._ETLControl 
SET etldata=CONVERT(VARCHAR,getdate())
WHERE etlkey IN ('BUILD_DATE','CDC_DATE','TIRS_CDC_Date')





SET NOCOUNT OFF



END

