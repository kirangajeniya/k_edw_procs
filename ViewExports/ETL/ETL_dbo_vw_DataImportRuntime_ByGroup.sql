
CREATE VIEW [dbo].[vw_DataImportRuntime_ByGroup]
AS
SELECT LogID
      ,Source
      ,ProcessingGroup
	  ,SUM(DATEDIFF(ss, StartTime, EndTime)) as RunTimeSec
FROM 
	ETL.audit.DataImportProcessLog
WHERE
	LogID = (select max(LogID) from ETL.audit.DataImportProcessLog)
AND
	ActivityType = 'Transfer'
GROUP BY 
	LogID
	,Source
	,ProcessingGroup

