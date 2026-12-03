-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetAccountingTreatment_MissingSchedule


CREATE Procedure [dbo].[usp_GetAccountingTreatment_MissingSchedule] 
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetAccountingTreatment_MisingSchedule] 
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


Select Distinct x.SubjectArea, x.AccountingTreatmentid, x.Treatment 
,Case when x.Frequency = 1 then 'Daily                '
       when x.Frequency = 2 then 'Month End Day 1'
       when x.Frequency = 3 then 'Month End Day 2'  
       when x.Frequency = 4 then 'Month End Day 3'  
       when x.Frequency = 5 then 'Month End Day 4'  
       when x.Frequency = 6 then 'Month End Day 5'   
       when x.Frequency = 7 then 'Quarterly          '  
       when x.Frequency = 8 then 'Year End          '  
       when x.Frequency = 9 then 'Ad Hoc            '  
end										as Frequency   
--,PackageName							as LoadPackageName   
--,PackageDesc							as LoadPackageDesc	
from (Select a.SubjectArea, a.AccountingTreatmentID, a.Treatment, b.Frequency, b.LoadPackageID
		from admin.AccountingTreatment a
		left join admin.AccountingTreatmentCustomizations b
				on a.AccountingTreatmentid = b.AccountingTreatmentid
				where  (LoadPackageid is null or LoadPackageid = 0)
				    and a.Active = 1 ) x
				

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

