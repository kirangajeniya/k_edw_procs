





CREATE View [dbo].[vw_Subledger_Stats_by_Treatment_Package]
as
Select Distinct s.Period,
c.SourceSystem as AdminSourceSystem,
s.SourceSystem as SubledgerSourceSystem,
a.SubjectArea, 
a.Treatment, 
s.AccountingTreatmentID,
s.JournalType, 
s.JournalSource, 
s.AccountCode,
s.LegalEntity,
a.FileSuffix, 
p.Packagename,
Case when c.Frequency = 1 then 'Daily                '
       when c.Frequency = 2 then 'Month End Day 1'
       when c.Frequency = 3 then 'Month End Day 2'  
       when c.Frequency = 4 then 'Month End Day 3'  
       when c.Frequency = 5 then 'Month End Day 4'  
       when c.Frequency = 6 then 'Month End Day 5'   
       when c.Frequency = 7 then 'Quarterly          '  
       when c.Frequency = 8 then 'Year End          '  
       when c.Frequency = 9 then 'Ad Hoc            '  
end										as FrequencyName,  
count(*) as TreatmentRowCount
From Accounting.dbo.subledger s
left join Accounting.admin.AccountingTreatment a
  on s.AccountingTreatmentid = a.Accountingtreatmentid
left Join   Accounting.admin.AccountingTreatmentCustomizations c
    on s.AccountingTreatmentid = c.Accountingtreatmentid
   and s.SourceSystem = c.SourceSystem 
Join  ETL.admin.EtlSsisPackage_Schedule  p
  on c.LoadPackageid = p.packageid	
and (s.AccountingTreatmentid <> 5)
Group by  s.Period,
			  c.SourceSystem, 
			  s.SourceSystem,
			  a.SubjectArea, 
			  c.Frequency, 
			  a.Treatment, 
			  s.AccountingTreatmentID,
			  s.JournalType, 
			  s.JournalSource, 
			  s.AccountCode,
			  s.LegalEntity,
			  a.FileSuffix,
			  p.Packagename


Union all 

Select  
s.Period,
c.SourceSystem as AdminSourceSystem,
s.SourceSystem as SubledgerSourceSystem,
a.SubjectArea, 
a.Treatment, 
s.AccountingTreatmentID,
s.JournalType, 
s.JournalSource, 
s.AccountCode, 
s.LegalEntity,
a.FileSuffix,
p.Packagename,
Case when c.Frequency = 1 then 'Daily                '
       when c.Frequency = 2 then 'Month End Day 1'
       when c.Frequency = 3 then 'Month End Day 2'  
       when c.Frequency = 4 then 'Month End Day 3'  
       when c.Frequency = 5 then 'Month End Day 4'  
       when c.Frequency = 6 then 'Month End Day 5'   
       when c.Frequency = 7 then 'Quarterly          '  
       when c.Frequency = 8 then 'Year End          '  
       when c.Frequency = 9 then 'Ad Hoc            '  
end										as FrequencyName,  
count(*) as TreatmentRowCount
From Accounting.dbo.subledger_AR s
join Accounting.admin.AccountingTreatment a
  on s.AccountingTreatmentid = a.Accountingtreatmentid
join   Accounting.admin.AccountingTreatmentCustomizations c
  on s.AccountingTreatmentid = c.Accountingtreatmentid
Join  ETL.admin.EtlSsisPackage_Schedule  p
  on c.LoadPackageid = p.packageid	  
--Where s.Period >= '2010012'
Group by  s.Period,
			  c.SourceSystem, 
			  s.SourceSystem,
			  a.SubjectArea, 
			  c.Frequency, 
			  a.Treatment, 
			  s.AccountingTreatmentID,
			  s.JournalType, 
			  s.JournalSource, 
			  s.AccountCode,
			  s.LegalEntity,
			  a.FileSuffix,
			  p.Packagename








