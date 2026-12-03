-- Database: ReportRunner
-- Schema: dbo
-- Procedure: USP_UpdateReportLog

CREATE PROCEDURE [dbo].[USP_UpdateReportLog]
@RptID int,
@ReportStatus varchar(200),
@LogID int

AS
Begin

	Update [ReportRunner].[dbo].[ReportLog] 
	set completionDate = GetDate(),
		ReportStatus = @ReportStatus
	Where ReportID = @RptID and logID = @LogID

End


