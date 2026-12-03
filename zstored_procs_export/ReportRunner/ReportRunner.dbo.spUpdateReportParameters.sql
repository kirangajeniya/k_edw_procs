-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spUpdateReportParameters



CREATE PROC [dbo].[spUpdateReportParameters]
	@MTD_Param VARCHAR(7),
	@MPTD_Param VARCHAR(7),
	@PM2TD_Param VARCHAR(7),
	@YTD_Param VARCHAR(15),
	@ITD_Param VARCHAR(15),
	@LDOM_Param VARCHAR(50),
	@FDOM_Param VARCHAR(10)
AS
BEGIN
	SET NOCOUNT ON
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'MPTD',@MPTD_Param) WHERE ParameterMonthEnd LIKE '%MPTD%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'PM2TD',@PM2TD_Param) WHERE ParameterMonthEnd LIKE '%PM2TD%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'MTD',@MTD_Param) WHERE ParameterMonthEnd LIKE '%MTD%' 
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'YTD',@YTD_Param) WHERE ParameterMonthEnd LIKE '%YTD%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'ITD',@ITD_Param) WHERE ParameterMonthEnd LIKE '%ITD%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'LDOM',@LDOM_Param) WHERE ParameterMonthEnd LIKE '%LDOM%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterValue,'FDOM',@FDOM_Param) WHERE ParameterValue LIKE '%FDOM%'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'FDOM',@FDOM_Param) WHERE ParameterMonthEnd = 'FDOM'
	
	-- New addition to get the prior year December period for calculating 
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'SUNPYEND',CAST(CAST(LEFT(@MTD_Param,4) as INT) - 1 as VARCHAR(4)) + '012') WHERE ParameterMonthEnd ='SUNPYEND'
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'SUNMTD',REPLACE(@MTD_Param,'/','0')) WHERE ParameterMonthEnd ='SUNMTD'

	-- New addition to get the month end close date
	DECLARE @MonthEndCloseDate VARCHAR(10)
	SELECT @MonthEndCloseDate=CONVERT(VARCHAR(10),CloseDate,101) FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END WHERE ReportingMonth=@MTD_Param
	UPDATE Parameters SET ParameterValue=REPLACE(ParameterMonthEnd,'MECD',@MonthEndCloseDate) WHERE ParameterMonthEnd = 'MECD'
	SET NOCOUNT OFF
END
