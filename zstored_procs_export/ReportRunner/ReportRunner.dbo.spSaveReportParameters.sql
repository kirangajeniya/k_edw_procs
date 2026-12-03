-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spSaveReportParameters


CREATE PROC [dbo].[spSaveReportParameters]
	@MTD VARCHAR(10),
	@MPTD VARCHAR(10),
	@PM2TD VARCHAR(10),
	@YTD VARCHAR(20),
	@ITD VARCHAR(20),
	@LDOM VARCHAR(10),
	@FDOM VARCHAR(10)
AS
UPDATE
	dbo.AppSettings
SET
	varMTD=@MTD,
	varMPTD=@MPTD,
	varPM2TD=@PM2TD,
	varYTD=@YTD,
	varITD=@ITD,
	varLDOM=@LDOM,
	varFDOM=@FDOM
