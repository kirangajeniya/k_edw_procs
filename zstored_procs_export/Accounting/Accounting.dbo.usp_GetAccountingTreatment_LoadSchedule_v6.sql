-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetAccountingTreatment_LoadSchedule_v6



CREATE  PROCEDURE  [dbo].[usp_GetAccountingTreatment_LoadSchedule_v6] 
		@Frequency int,
		@SourceSystem Varchar(25)
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetAccountingTreatment_LoadSchedule_Src]] 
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
**     03/14/2011   VB				          Added Source System as part of the Parameters and filter.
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

--Declare @Frequency int 
--Set @Frequency =  1


Select  DISTINCT
Case  when Cast(PackageName as varchar(100)) is null then ' ' else cast(PackageName as varchar(100)) end	as PackageName	   
,LoadPackageID
,PRIORITY
,DEPENDENCIES
from dbo.vw_SUNGL_Package_Load_Schedule_v6 T inner join [admin].[AccountingTreatmentCustomizations_V6] c
on t.packageid = c.LoadPackageID
where T.Frequency = @Frequency
And T.SourceSystem = @SourceSystem 
Order by Priority, Dependencies

 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed from proc  Accounting.dbo.usp_GetAccountingTreatment_Schedule_Src '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 















