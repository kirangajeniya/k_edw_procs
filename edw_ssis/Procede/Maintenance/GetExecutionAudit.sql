DECLARE @DT DATE = '2024-04-19'

--==============================================================================--
;WITH CTE AS
(
SELECT DISTINCT LogID AS ID FROM [DW].[ETL].[audit].[PackageExecutionLog]
  Where CAST(StartTime AS DATE) =  @DT AND 
   ( 
	PackageName LIKE '%Outward%' OR
	PackageName LIKE '%cede%' OR
	PackageName LIKE '%Inward%'
   )
UNION
SELECT DISTINCT ParentLogID AS ID FROM [DW].[ETL].[audit].[PackageExecutionLog]
  Where CAST(StartTime AS DATE) =  @DT AND 
   ( 
	PackageName LIKE '%Outward%' OR
	PackageName LIKE '%cede%' OR
	PackageName LIKE '%Inward%'
   )
) 
SELECT StartTime, EndTime, PackageName, LogID,ParentLogID, MachineName, Status, FailureTask, Duration FROM [DW].[ETL].[audit].[PackageExecutionLog]
  Where --CAST(StartTime AS DATE) =  @DT AND 
	LogID IN (SELECT ID FROM CTE)
	--AND ParentLogID IN (SELECT ID FROM CTE)
  ORDER BY LogID, StartTime DESC

  /*
  1) RI Extract - 21:05
  2) LG_Procede_Outward - around 03:04
  3) PKG_ETL_DataStandard_Load_Procede_Tables - around 08:40 ??????
  4) PKG_ETL_Procede_Backup_Environment - around 11:15
  5) LG_Procede_Schedule - around 11:45
  6) PKG_ETL_Procede_Monitor_RD
  7) PKG_ETL_Procede_UI_Batch_Programs
  8) PKG_ETL_Procede_Backup_Environment 19:00
  */