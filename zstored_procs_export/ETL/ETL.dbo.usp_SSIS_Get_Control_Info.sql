-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Get_Control_Info







CREATE PROCEDURE [dbo].[usp_SSIS_Get_Control_Info]



AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_SSIS_Get_Control_Info
* Parameters:	
*			
*  
* Purpose: Gets control info
* Source:
            
* SP Name: [usp_SSIS_Get_Control_Info]
*  
*			
* Created By: rmotiani
* Created On: 02/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vdtLogicalDate AS Datetime,@vdtCDCDate AS Datetime,
@vdtTIRSCDCDate AS DATETIME,@vnTIRSFullRefreshFlag AS BIT



SELECT @vdtLogicalDate=CAST(CONVERT(VARCHAR,etldata,120) AS datetime)
FROM EDW_Staging.dbo._ETLControl WHERE etlkey='BUILD_DATE'

SELECT @vdtCDCDate=CAST(CONVERT(VARCHAR,etldata,120) AS datetime)
FROM EDW_Staging.dbo._ETLControl WHERE etlkey='CDC_DATE'

SELECT @vdtTIRSCDCDate=CAST(CONVERT(VARCHAR,etldata,120) AS datetime)
FROM EDW_Staging.dbo._ETLControl WHERE etlkey='TIRS_CDC_DATE'

SELECT @vnTIRSFullRefreshFlag=CONVERT(BIT,etldata)
FROM EDW_Staging.dbo._ETLControl WHERE etlkey='TIRS_Full_Refresh_Flag'

SELECT @vdtLogicalDate AS vdtLogicalDate,@vdtCDCDate AS vdtCDCDate,@vdtTIRSCDCDate AS vdtTIRSCDCDate,
@vnTIRSFullRefreshFlag AS vnTIRSFullRefreshFlag




SET NOCOUNT OFF



END

