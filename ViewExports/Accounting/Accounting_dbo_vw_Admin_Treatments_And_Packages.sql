CREATE View [dbo].[vw_Admin_Treatments_And_Packages]
as
/**********************************************************************************
**     Name:   [dbo].[vw_Admin_Treatments_And_Packages] 
**     Desc:    View Covering sub views that summarize the Darwin Data by subject area
** 
**		Used By the usp_Insert_Subledger_DRW to insert summarized Cash AR Treatments to the SubLedger Table    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
										   Initial Version
**	   04/27/2011	VB					  Updated the View to order by Priority.
**********************************************************************************/


Select Distinct 
c.SourceSystem as AdminSourceSystem,
a.SubjectArea, 
a.Treatment, 
a.AccountingTreatmentID,
cont.AccountCode,
c.JournalType,
c.JournalSource,
--c.SourceSystem,
c.LegalEntity,
a.FileSuffix, 
p.Packagename,
CASE
	When c.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
	Else c.SourceSystem
End SourceSystem,
p.Priority,
c.Frequency
,Case when c.Frequency = 1 then 'Daily                '
       when c.Frequency = 2 then 'Month End Day 1'
       when c.Frequency = 3 then 'Month End Day 2'  
       when c.Frequency = 4 then 'Month End Day 3'  
       when c.Frequency = 5 then 'Month End Day 4'  
       when c.Frequency = 6 then 'Month End Day 5'   
       when c.Frequency = 7 then 'Quarterly          '  
       when c.Frequency = 8 then 'Year End          '  
       when c.Frequency = 9 then 'Ad Hoc            '  
end										as FrequencyName  
From  Accounting.admin.AccountingTreatment a
 Join   Accounting.admin.AccountingTreatmentCustomizations c
  on  a.AccountingTreatmentid = c.Accountingtreatmentid
 join Accounting.admin.AccountingTreatmentControl cont
  on a.AccountingTreatmentid = cont.AccountingTreatmentid
  and cont.Active = 1    
Join  ETL.admin.EtlSsisPackage_Schedule  p
  on c.LoadPackageid = p.packageid	
 where a.Active = 1 
	--And c.Frequency = 2 
	--and 
	--CASE
	--		When c.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
	--		Else c.SourceSystem
	--End= 'Dragon'
Group by  c.SourceSystem, 
			  a.SubjectArea, 
			  c.Frequency, 
			  a.Treatment, 
			  a.AccountingTreatmentID,
			  c.LegalEntity,
			  cont.AccountCode,
			  c.JournalType,
			   c.JournalSource,
			  a.FileSuffix,
			  p.Packagename,
			  p.Priority
--Order by 
--		CASE
--			When c.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
--			Else c.SourceSystem
--		End,
--		c.Frequency,p.Priority

