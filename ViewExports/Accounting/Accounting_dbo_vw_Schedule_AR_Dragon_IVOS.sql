Create View dbo.vw_Schedule_AR_Dragon_IVOS
as

SELECT 
       a.AccountingTreatmentID,
       a.SubjectArea,
       a.Treatment,
       z.JournalType,
       z.JournalSource,
       z.SourceSystem,
       Case when z.Frequency is null then 'Pending'
			   when z.Frequency = 0 then 'Pending'
			   when z.Frequency = 1 then 'Daily                '
			   when z.Frequency = 2 then 'Month End Day 1'
			   when z.Frequency = 3 then 'Month End Day 2'  
			   when z.Frequency = 4 then 'Month End Day 3'  
			   when z.Frequency = 5 then 'Month End Day 4'  
			   when z.Frequency = 6 then 'Month End Day 5'   
			   when z.Frequency = 7 then 'Quarterly          '  
			   when z.Frequency = 8 then 'Year End          '  
			   when z.Frequency = 9 then 'Ad Hoc            '  
			end										as Frequency   
       ,etl.PackageName				as LoadPackage
       ,etle.PackageName				as ExtractPackage
       ,etl.Priority
       ,etl.Dependencies 
FROM admin.AccountingTreatment a
       INNER JOIN admin.AccountingTreatmentCustomizations z
              ON a.AccountingTreatmentID = z.AccountingTreatmentID
       LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etl
              on z.loadpackageid = etl.packageid
       LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etle
              on z.extractpackageid = etle.packageid
 --Where  a.SubjectArea = @SubjectArea  
 Where a.Active = 1 
     and z.SourceSystem in ('DRAGON', 'IVOS', 'AR') 
     --and z.Frequency not in (1,7)       
GROUP BY
	     z.Frequency,	
	   a.SubjectArea,
       a.Treatment,
       a.FileSuffix,
       z.JournalType,
       z.JournalSource,
       z.SourceSystem,
       a.accountingtreatmentid,
       etl.PackageName,
       etle.PackageName,
       etl.Priority,
       etl.Dependencies    
--ORDER BY
--      z.Frequency,
--       SubjectArea,
--       a.Treatment,
--       z.JournalType,
--       z.JournalSource,
--       z.SourceSystem
