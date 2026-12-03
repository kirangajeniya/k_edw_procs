-- Database: ReportRunner
-- Schema: dbo
-- Procedure: UPDATE_REPORT_NAME_WITH_ID



CREATE PROC [dbo].[UPDATE_REPORT_NAME_WITH_ID]
@ReportID int,
@ReportName varchar(100)

AS

Update [ReportRunner].[dbo].[Reports]
set ReportName	= CONVERT(varchar(20),@ReportID) + ' - ' + @ReportName
Where ReportID = @ReportID

