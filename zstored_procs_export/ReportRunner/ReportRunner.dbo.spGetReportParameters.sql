-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spGetReportParameters



CREATE  PROC [dbo].[spGetReportParameters]
	@MTD VARCHAR(10) OUTPUT,
	@MPTD VARCHAR(10) OUTPUT,
	@PM2TD VARCHAR(10) OUTPUT,
	@YTD VARCHAR(20) OUTPUT,
	@ITD VARCHAR(20) OUTPUT,
	@LDOM VARCHAR(10) OUTPUT,
	@FDOM VARCHAR(10) OUTPUT
AS
SELECT 	
	@MTD=varMTD,@MPTD=varMPTD,@PM2TD=varPM2TD,@YTD=varYTD,@ITD=varITD,@LDOM=varLDOM,@FDOM=varFDOM
FROM
	dbo.AppSettings



