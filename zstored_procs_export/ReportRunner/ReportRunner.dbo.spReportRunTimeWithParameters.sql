-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spReportRunTimeWithParameters


CREATE PROC [dbo].[spReportRunTimeWithParameters]
@RunDate varchar(20) 
AS

BEGIN

SELECT TOP 10
l.ReportID,
CONVERT(DATE, EntryDate) AS RunDate,
ReportName,
--[startDate],
--[completionDate],
COALESCE(RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate])        / 3600 AS VARCHAR(2)), 2) + ' Hours '
    + RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate]) % 3600 /   60 AS VARCHAR(2)), 2) + ' Minutes '
    + RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate]) %   60        AS VARCHAR(2)), 2) + ' Seconds', '00') AS Execution_time,
COALESCE(RIGHT( CAST(DATEDIFF(S, StartDate, [completionDate])        / 3600 AS VARCHAR(2)), 2) + 
    + RIGHT( CAST(DATEDIFF(S, StartDate, [completionDate]) % 3600 /   60 AS VARCHAR(2)), 2)  , '00')  AS TimeInHours
FROM [dbo].[ReportLog] l
INNER JOIN dbo.Reports r ON l.ReportID = r.ReportID
WHERE CONVERT(DATE, EntryDate) BETWEEN DATEADD(DAY,1,EOMONTH(@RunDate,-1)) AND EOMONTH(@RunDate)
ORDER BY 
      RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate])        / 3600 AS VARCHAR(2)), 2) + 
    + RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate]) % 3600 /   60 AS VARCHAR(2)), 2) + 
    + RIGHT('0' + CAST(DATEDIFF(S, StartDate, [completionDate]) %   60        AS VARCHAR(2)), 2) DESC

END 

