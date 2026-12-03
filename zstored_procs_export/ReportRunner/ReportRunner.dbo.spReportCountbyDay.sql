-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spReportCountbyDay


CREATE proc [dbo].[spReportCountbyDay]
 AS
 Begin
Select 
ProcessDay,
count(distinct reportID) AS ReportCount
from ReportRunner.[dbo].[Reports]
where MonthEndReport = 1
Group by ProcessDay
ENd

