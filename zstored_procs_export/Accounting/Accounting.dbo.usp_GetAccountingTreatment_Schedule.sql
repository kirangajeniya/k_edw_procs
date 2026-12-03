-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetAccountingTreatment_Schedule


Create Procedure [dbo].[usp_GetAccountingTreatment_Schedule] 
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetAccountingTreatment_Schedule] 
**     Desc:    Gets the current run schedule for each accounting treatment 
** 
**     Tables:  admin.AccountingTreatment, admin.AccountingTreatmentCustomizations,
**                 ETL.Admin.EtlSsisPackage_Schedule
**
**    Run frequencies         
**		 --1 – Daily
**     --2 – MonthEndDay1
**     --3 – MonthEndDay2
**     --4 – MonthEndDay3
**     --5 – MonthEndDay4
**     --6 – MonthendDay5
**     --7 – Quarterly
**     --8 – Year End    
**     --9 – AdHoc 
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
Begin Try 
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		

Select Distinct a.SubjectArea, a.AccountingTreatmentid, a.Treatment 
,Case when b.Frequency = 1 then 'Daily                '
       when b.Frequency = 2 then 'Month End Day 1'
       when b.Frequency = 3 then 'Month End Day 2'  
       when b.Frequency = 4 then 'Month End Day 3'  
       when b.Frequency = 5 then 'Month End Day 4'  
       when b.Frequency = 6 then 'Month End Day 5'   
       when b.Frequency = 7 then 'Quarterly          '  
       when b.Frequency = 8 then 'Year End          '  
       when b.Frequency = 9 then 'Ad Hoc            '  
end										as Frequency   
--,PackageName     
--,PackageDesc
from admin.AccountingTreatment a
join admin.AccountingTreatmentCustomizations b
	on a.AccountingTreatmentid = b.AccountingTreatmentid
Join ETL.admin.EtlSsisPackage_Schedule c  
	on b.PackageID = c.packageID  
Where ApplicationName = 'Accounting'
Order by SubjectArea, AccountingTreatmentID, Treatment

 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed from proc  Accounting.dbo.usp_GetAccountingTreatment_Schedule '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 

