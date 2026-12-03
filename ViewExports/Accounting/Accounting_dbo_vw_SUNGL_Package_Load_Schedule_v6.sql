

CREATE  VIEW     [dbo].[vw_SUNGL_Package_Load_Schedule_v6] 
as
/**********************************************************************************
**     Name:  dbo.[vw_SUNGL_Package_Load_Schedule] 
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     02/21/2011   				          Initial Version
**     04/24/2012    VB				          Update the Query to make Cash Treatments run as Dragon Day 1 as last step
**
**********************************************************************************/

Select Distinct 
PackageName + '.dtsx'				as PackageName	 
,b.Frequency  
,Case when b.Frequency = 1 then 'Daily                '
       when b.Frequency = 2 then 'Month End Day 1'
       when b.Frequency = 3 then 'Month End Day 2'  
       when b.Frequency = 4 then 'Month End Day 3'  
       when b.Frequency = 5 then 'Month End Day 4'  
       when b.Frequency = 6 then 'Month End Day 5'   
       when b.Frequency = 7 then 'Quarterly          '  
       when b.Frequency = 8 then 'Year End          '  
       when b.Frequency = 9 then 'Ad Hoc            '  
end										as FrequencyName  
,Priority
,Dependencies
,CASE
	When b.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
	Else b.SourceSystem
End SourceSystem
,c.packageid
from admin.AccountingTreatment_v6 a
inner join admin.AccountingTreatmentCustomizations_v6 b
	on a.AccountingTreatmentid = b.AccountingTreatmentid
inner Join ETL.admin.EtlSsisPackage_Schedule c  
	on b.LoadPackageID = c.packageID  
Where ApplicationName = 'Accounting'
and b.Frequency is not null
and b.Frequency > 0
and a.Active = 1 
and a.SubjectArea != 'Cash' --AND C.PACKAGENAME LIKE '%IBNR%'
Group by Priority, Dependencies, PackageName, b.Frequency ,b.SourceSystem,c.packageid
UNION ALL
Select Distinct 
PackageName + '.dtsx'				as PackageName	 
,b.Frequency  
,Case when b.Frequency = 1 then 'Daily                '
       when b.Frequency = 2 then 'Month End Day 1'
       when b.Frequency = 3 then 'Month End Day 2'  
       when b.Frequency = 4 then 'Month End Day 3'  
       when b.Frequency = 5 then 'Month End Day 4'  
       when b.Frequency = 6 then 'Month End Day 5'   
       when b.Frequency = 7 then 'Quarterly          '  
       when b.Frequency = 8 then 'Year End          '  
       when b.Frequency = 9 then 'Ad Hoc            '  
end										as FrequencyName  
,Priority
,Dependencies
,'DRAGON' as SourceSystem
,c.packageid
from admin.AccountingTreatment_v6 a
inner join admin.AccountingTreatmentCustomizations_v6 b
	on a.AccountingTreatmentid = b.AccountingTreatmentid
inner Join ETL.admin.EtlSsisPackage_Schedule c  
	on b.LoadPackageID = c.packageID  
Where ApplicationName = 'Accounting'
and b.Frequency is not null
and b.Frequency > 0
and a.Active = 1 
and a.SubjectArea='Cash' --AND C.PACKAGENAME LIKE '%IBNR%'
Group by Priority, Dependencies, PackageName, b.Frequency,c.packageid










