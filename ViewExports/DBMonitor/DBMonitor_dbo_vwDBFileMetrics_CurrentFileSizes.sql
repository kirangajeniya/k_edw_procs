
CREATE VIEW dbo.vwDBFileMetrics_CurrentFileSizes
AS

	/**************************************************************************
		Author: Eric Cobb - http://www.sqlnuggets.com/
		License:
				MIT License
				Copyright (c) 2017 Eric Cobb
				View full license disclosure: https://github.com/ericcobb/SQL-Server-Metrics-Pack/blob/master/LICENSE
		Purpose: 
				This view queries the DatabaseFileMetrics table to return the most recently recorded
				data and log file metrics.
	***************************************************************************/

	SELECT [DatabaseName]
		  ,[FileName]
		  ,[FileType]
		  ,[CurrentSize]
		  ,[SpaceUsed]
		  ,[PercentUsed]
		  ,[FreeSpace]
		  ,[PercentFree]
		  ,[AutoGrowth]
		  ,[CaptureDate]
	FROM (SELECT [DatabaseName]
			  ,[FileName]
			  ,[FileType]
			  ,[CurrentSize] = Cast([CurrentSizeMB] AS varchar(25))+' MB'
			  ,[SpaceUsed] = Cast([SpaceUsedMB] AS varchar(25))+' MB'
			  ,[PercentUsed] = Cast([PercentUsed] AS varchar(25))+'%'
			  ,[FreeSpace] = Cast([FreeSpaceMB] AS varchar(25))+' MB'
			  ,[PercentFree] = Cast([PercentFree] AS varchar(25))+'%'
			  ,[AutoGrowth]
			  ,[CaptureDate]
			  ,ROW_NUMBER() OVER (PARTITION BY [DatabaseID],[FileID] ORDER BY [CaptureDate] DESC) AS rn
		  FROM [dbo].[DatabaseFileMetrics]
		) fm
	WHERE fm.rn = 1;


