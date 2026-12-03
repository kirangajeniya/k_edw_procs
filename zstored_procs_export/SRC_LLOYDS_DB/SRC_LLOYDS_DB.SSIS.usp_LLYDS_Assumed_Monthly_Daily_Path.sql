-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Assumed_Monthly_Daily_Path


CREATE PROCEDURE [SSIS].[usp_LLYDS_Assumed_Monthly_Daily_Path]

@pnNumberDate INT OUTPUT

AS

BEGIN

SET NOCOUNT ON

DECLARE 
@vdtCurrentDate DATETIME,
@vdtCloseDate DATETIME,
@vsAccountingPeriod VARCHAR(10)

set @pnNumberDate = 1
--SELECT @vdtCurrentDate=CONVERT(datetime, CONVERT(varchar(10), GETDATE(), 101))
--for test
SELECT @vdtCurrentDate=CONVERT(datetime, CONVERT(varchar(10), GETDATE(), 101)) --this should be one day ahead of closing date
 
 --SELECT CONVERT(datetime, CONVERT(varchar(10), GETDATE()-5, 101))
 --SELECT CONVERT(datetime, CONVERT(varchar(10), GETDATE()+19, 101))

SELECT @vdtCloseDate=Closedate,@vsAccountingPeriod=ReportingMonth FROM SRC_LLOYDS_DB.lloyds.LOOKUP_MONTH_END  
WHERE CloseDate=DATEDIFF("d",1,@vdtCurrentDate)

/*************************************
Run this proc only if getdate()=closedate + 1 (next day after the close date
also ensure that the close date is not null in SRC_LLOYDS_DB.lloyds.LOOKUP_MONTH_END  
*************************************/
IF @@ROWCOUNT=0 set @pnNumberDate = 0   --- run the daily process
--if @pnNumberDate = 1 run the monthly process
end
