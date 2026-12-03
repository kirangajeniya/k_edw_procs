-- Database: ReportRunner
-- Schema: dbo
-- Procedure: USP_InsertReportLog


CREATE PROCEDURE [dbo].[USP_InsertReportLog]
@RptID int,
@RptProcessDay varchar(10),
@ReportOrder int,
@ReportStatus varchar(200),
@new_ID int Output

AS
Begin

	Insert Into [ReportRunner].[dbo].[ReportLog] (ReportID, ProcessDay, ReportOrder,ReportStatus, startDate)
	Values (@RptID, @RptProcessDay, @ReportOrder,@ReportStatus, GetDate())

	SELECT @new_ID  = SCOPE_IDENTITY()
End



