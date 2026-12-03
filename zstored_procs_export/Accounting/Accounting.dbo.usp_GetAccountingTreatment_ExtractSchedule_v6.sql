-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetAccountingTreatment_ExtractSchedule_v6



CREATE  PROCEDURE   [dbo].[usp_GetAccountingTreatment_ExtractSchedule_v6] 
			@Frequency int,
			@SourceSystem Varchar(25)
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetAccountingTreatment_ExtractSchedule_SRC] 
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
**     03/14/2011   VB				          Added Source System Parameter.
**     04/24/2013   VB				          Added Cash to the Mix to ONLY run as DRAGON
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

Select Distinct case when a.SubjectArea like '%Claim%' then 'Claim' ELSE  a.SubjectArea END 
         			 ,Case when b.Frequency = 1 then  'Daily'
					          when b.Frequency = 2 then 'MonthEndDay1'
					          when b.Frequency = 3 then 'MonthEndDay2' 
					          when b.Frequency = 4 then 'MonthEndDay3' 
							  when b.Frequency = 5 then 'MonthEndDay4' 
							  when b.Frequency = 6 then 'MonthEndDay5' 
							  when b.Frequency = 7 then 'Quarterly' 
							  when b.Frequency = 8 then 'YearEnd' 	
							  when b.Frequency = 9 then 'AdHoc'  
							  Else                                 ''
						end											as Frequency	   
					,Cast(c.PackageName + '.dtsx' as varchar(100)) as PackageName 			
					,Priority
					,Dependencies
					, CASE
						When b.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
						Else b.SourceSystem
					End SourceSystem
from admin.AccountingTreatment_V6 a
join admin.AccountingTreatmentCustomizations_v6 b
	on a.AccountingTreatmentid = b.AccountingTreatmentid
Join ETL.admin.EtlSsisPackage_Schedule c  
	on b.ExtractPackageID = c.packageID  
Where ApplicationName = 'Accounting'
    and Package_Type = 'Extract' 
    and b.Frequency <> 0  
    and b.Frequency = @Frequency
    and a.Active = 1
    and a.SubjectArea != 'CASH'
    And
    CASE
		When b.SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
		Else b.SourceSystem
	End  = @SourceSystem
--UNION ALL
--Select Distinct a.SubjectArea 
--         			 ,Case when b.Frequency = 1 then  'Daily'
--					          when b.Frequency = 2 then 'MonthEndDay1'
--					          when b.Frequency = 3 then 'MonthEndDay2' 
--					          when b.Frequency = 4 then 'MonthEndDay3' 
--							  when b.Frequency = 5 then 'MonthEndDay4' 
--							  when b.Frequency = 6 then 'MonthEndDay5' 
--							  when b.Frequency = 7 then 'Quarterly' 
--							  when b.Frequency = 8 then 'YearEnd' 	
--							  when b.Frequency = 9 then 'AdHoc'  
--							  Else                                 ''
--						end											as Frequency	   
--					,Cast(c.PackageName + '.dtsx' as varchar(100)) as PackageName 			
--					,Priority
--					,Dependencies
--					,'DRAGON' SourceSystem
--from admin.AccountingTreatment_v6 a
--join admin.AccountingTreatmentCustomizations_v6 b
--	on a.AccountingTreatmentid = b.AccountingTreatmentid
--Join ETL.admin.EtlSsisPackage_Schedule_v6 c  
--	on b.ExtractPackageID = c.packageID  
--Where ApplicationName = 'Accounting'
--    and Package_Type = 'Extract' 
--    and b.Frequency <> 0  
--    and b.Frequency = @Frequency
--    and a.Active = 1
--    and a.SubjectArea='CASH'
--	and 'DRAGON'  = @SourceSystem
--Order by Frequency, Priority, Dependencies, SubjectArea, PackageName

 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed from proc  Accounting.dbo.usp_GetAccountingTreatment_ExtractSchedule_SRC '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch







