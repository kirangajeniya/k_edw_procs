-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Run_Month_End_Process









CREATE PROCEDURE [SSIS].[usp_LLYDS_Run_Month_End_Process]

@pnNumberDate INT OUTPUT

AS

BEGIN


/**********************************************
Created by: Emil Pinkhasov
Parameters: @pnNumberDate OUTPUT

Purpose: Returns value for pnNumberDate=1 if the process needs to run
further returns accountingperiod based on SRC_LLOYDS_DB.lloyds.LOOKUP_MONTH_END  

declare @pnNumberDate int
exec [SSIS].[usp_LLYDS_Run_Month_End_Process] @pnNumberDate=@pnNumberDate OUTPUT
print @pnNumberDate

Modification History rmotiani 05/14/2011. Modified logic to introduce @pnNumberDate = 2
@pnNumberDate = 0----not month end
@pnNumberDate = 1----day after month end
@pnNumberDate = 2----day on month end


**********************************************/


SET NOCOUNT ON

DECLARE 
@vdtCurrentDate DATETIME,
--@vdtCloseDate_OnNextDay DATETIME,
@vdtCloseDate DATETIME,
@vsAccountingPeriod VARCHAR(10)


SET @pnNumberDate = 0


SELECT @vdtCurrentDate=CONVERT(datetime, CONVERT(varchar(10), GETDATE(), 101))
--for test
--SELECT @vdtCurrentDate=CONVERT(datetime, CONVERT(varchar(10), GETDATE() +18, 101)) --this should be one day ahead of closing date
 
 --SELECT CONVERT(datetime, CONVERT(varchar(10), GETDATE()+ 18, 101))


--SELECT @vdtCloseDate_OnNextDay=Closedate,@vsAccountingPeriod=ReportingMonth FROM SRC_LLOYDS_DB.lloyds.LOOKUP_MONTH_END  
--WHERE CloseDate=DATEDIFF("d",1,@vdtCurrentDate)


--SELECT @vdtCloseDate=Closedate FROM SRC_LLOYDS_DB.lloyds.LOOKUP_MONTH_END  
--WHERE CloseDate=@vdtCurrentDate

SELECT @vsAccountingPeriod = ReportingMonth
	, @vdtCloseDate = CloseDate
FROM [dbo].[tvf_GetReportingPeriodDetails] (GETDATE())

IF DATEDIFF("d",@vdtCloseDate,@vdtCurrentDate)=1 SET @pnNumberDate = 1
IF DATEDIFF("d",@vdtCloseDate,@vdtCurrentDate)=0 SET @pnNumberDate = 2

--SELECT @vdtCloseDate,@vsAccountingPeriod,@vdtCurrentDate ,@pnNumberDate 

SELECT @vsAccountingPeriod AS vsAccountingPeriod



END








