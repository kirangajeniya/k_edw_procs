-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Create_Package_Process_Tracking_Table


CREATE PROCEDURE [dbo].[usp_SSIS_Create_Package_Process_Tracking_Table]
@ps_package_name VARCHAR(250)


AS


BEGIN

SET NOCOUNT ON

DECLARE @vs_package_name AS VARCHAR(250),
@vs_SQL AS nvarchar(4000),@vs_print_message NVARCHAR(2000)=''

BEGIN TRY

SELECT @vs_package_name=@ps_package_name
SET @vs_SQL=
'
IF EXISTS (select * from edw_staging.dbo.sysobjects where name = ''EtlSsisPackageProcessTracking_@vs_package_name'')      
DROP TABLE edw_staging.dbo.EtlSsisPackageProcessTracking_@vs_package_name  


SELECT 
packageprocess.PackageProcessID,
processtype.ProcessTypeCode,
process.ProcessExecutable,
process.ProcessArguments,
packageprocess.ProcessingGroup,
packageprocess.ProcessingOrder,
CONVERT(bit,0) AS ProcessFlag,
process.ProcessName,
--Process measures
CONVERT(datetime,NULL) AS StartTime,
CONVERT(datetime,NULL) AS EndTime,
CONVERT(VARCHAR(10),NULL) AS Duration
INTO edw_staging.dbo.EtlSsisPackageProcessTracking_@vs_package_name
FROM ETL.admin.EtlSsisPackageProcess packageprocess--get processing order, group etc
JOIN ETL.admin.EtlSsisPackage package--get package name
ON	packageprocess.packageid=package.packageid
JOIN etl.admin.EtlSsisProcess process--get process information
ON packageprocess.processid=process.processid
JOIN etl.admin.EtlSsisProcessType processtype--get the processtype
ON process.processtypeid=processtype.processtypeid
WHERE package.PackageName=''@vs_package_name''
AND (process.Active=1 AND package.Active=1 AND packageprocess.Active=1)---Pick only active records

'


SET @vs_SQL=REPLACE(@vs_SQL,'@vs_package_name',@vs_package_name)--append package name to table name


SET @vs_print_message='Creating Tracking table...'

EXEC edw_staging.dbo.sp_executesql @vs_SQL 

END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message
END CATCH



SET NOCOUNT OFF

END



