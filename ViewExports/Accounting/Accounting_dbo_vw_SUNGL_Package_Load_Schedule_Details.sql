



CREATE view [dbo].[vw_SUNGL_Package_Load_Schedule_Details] 
as

Select Distinct 
b.SourceSystem,
a.AccountingTreatmentid, 
Treatment, 
JournalSource, 
LoadPackageid,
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
from admin.AccountingTreatment a
join admin.AccountingTreatmentCustomizations b
	on a.AccountingTreatmentid = b.AccountingTreatmentid
Join ETL.admin.EtlSsisPackage_Schedule c  
	on b.LoadPackageID = c.packageID  
Where ApplicationName = 'Accounting'
and b.Frequency is not null
and b.Frequency > 0
and a.Active = 1 
Group by  b.SourceSystem, a.AccountingTreatmentid, Treatment, JournalSource, LoadPackageid,Priority, Dependencies, PackageName, b.Frequency  




