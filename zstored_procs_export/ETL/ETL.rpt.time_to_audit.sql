-- Database: ETL
-- Schema: rpt
-- Procedure: time_to_audit





	/*****************************************************************************
	**		Name:	rpt.time_to_audit
	**		Desc:	Returns the estimated time to the audit email appears.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  27/03/2017  Robert Mc Gonigle  Initial creation on behalf of Venkata Potti.
	**                                   AccuRev 3415. INC0362437, CCB #8399.
	******************************************************************************/
	
CREATE  PROC [rpt].[time_to_audit]
AS
    BEGIN

/*Below selected Processing Group and ProcessID are list of processes before audit check in POSTLOAD package. Before Audit Check each process execute sequencially. SO if we get end date null related processes Average time sum we need to subtract current run process minutes. So, we can get Approximate Audit Check report time. Below code is doing that logic*/
IF EXISTS ( SELECT  1
FROM    EDW_Staging.sys.tables
WHERE   name = 'EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad' ) 
Begin
Declare @Env varchar(10);
Declare @Day int;
select @Env=domain from etl.support.server_domain
select @Day=Case when @Env='PRD' then 6 else 60 end;
With AuditCheck_Info As
                                          (
SELECT distinct esp.ProcessName,pl.starttime,pl.endtime,logs.average_runtime
FROM etl.admin.EtlSsisPackageProcess espp
LEFT JOIN etl.admin.EtlSsisProcess esp
ON espp.ProcessID = esp.ProcessID
JOIN
(SELECT  logs.PackageProcessID,package.PackageName,process.ProcessName,
AVG(DATEDIFF(MINUTE, StartTime, endtime)) AS average_runtime
FROM    etl.audit.ProcessExecutionLog logs
JOIN ETL.admin.EtlSsisPackageProcess packageprocess--get processing order, group etc
on  logs.PackageProcessID=packageprocess.PackageProcessID
JOIN ETL.admin.EtlSsisPackage package--get package name
ON	packageprocess.packageid=package.packageid
JOIN etl.admin.EtlSsisProcess process--get process information
ON packageprocess.processid=process.processid
WHERE   logs.StartTime > getdate() -@Day and PackageName='PKG_ETL_ALL_PostLoad'
GROUP BY logs.PackageProcessID,package.PackageName,process.ProcessName)logs
on esp.ProcessName=logs.ProcessName
JOIN EDW_Staging.dbo.EtlSsisPackageProcessTracking_PKG_ETL_ALL_PostLoad pl
on esp.ProcessName=pl.ProcessName
WHERE espp.ProcessingGroup in(1,2,3,5,6) and espp.ProcessID in('27','49','50','51','52','53','54','55','56','57','59','60','61','62','63','64','65','66','67','69','71','78','79','95','100','106','107','109','111','118','119','120','121','123','124','125','126','127','128','129','143') 
                                                 ) 
,
Remain_Time_Audit_Check as 
               (
select sum(average_runtime) as Wait_time_Audit_check,(select  case when datediff(mi,STARTTIME,getdate())-average_runtime>20 then 0 else datediff(mi,STARTTIME,getdate()) end as Duration from AuditCheck_Info where starttime is not null and endtime is null) as Curr_Pack_Mins from AuditCheck_Info where endtime is null
)
select COALESCE(convert(varchar(10),(Wait_time_Audit_check-Curr_Pack_Mins)),'AuditCheck Process Executed') as Audit_Report_Will_Out_In_Mins,
COALESCE(convert(varchar(20),Format(dateadd(mi,Wait_time_Audit_check-Curr_Pack_Mins,getdate()),N'yyyy-MM-dd HH:mm')),'AuditCheck Process Executed') as Audit_Report_Approximate_EST_Time
from Remain_Time_Audit_Check  END
ELSE 
Print 'POSTLOAD Package is not running currently'



    END;

 





