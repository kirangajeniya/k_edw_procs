
CREATE VIEW [dbo].[vw_DataImportRuntime_ByTable]
AS
SELECT [LogID]
      ,[Source]
      ,[ProcessingGroup]
	  ,DATEDIFF(ss, [StartTime], [EndTime]) as RunTimeSec
      ,[TableName]
      ,[StartTime]
      ,[EndTime]
FROM 
	[ETL].[audit].[DataImportProcessLog]
WHERE
	LogID = (select max(LogID) from [ETL].[audit].[DataImportProcessLog])
AND
	ActivityType = 'Transfer'

