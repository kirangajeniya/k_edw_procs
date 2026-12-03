-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_SetAccountingTreatment_Schedule_bySubjectArea




CREATE Procedure [dbo].[usp_SetAccountingTreatment_Schedule_bySubjectArea] 
		@SubjectArea varchar(25) 

				
as				
/**********************************************************************************
**     Name:    dbo.[usp_SetAccountingTreatment_Schedules_bySubjectArea] 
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




----  Reset all Scheduled Monthly Treatments to Pending 
Update accounting.admin.AccountingTreatmentCustomizations 
Set Frequency = 0 
where Frequency not in (1,7)  -- leave the Daily and the Quarterly  

  If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Update 1 Failed from proc  Accounting.dbo.usp_SetAccountingTreatment_Claims_Schedules '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	End	

--  Update where Frequency  to schdule only the Claims Packages
--  To run monthly 

Update accounting.admin.AccountingTreatmentCustomizations
 Set Frequency = 2       
	Where AccountingTreatmentid in 
		(Select a.AccountingTreatmentid  
			FROM admin.AccountingTreatment a
			INNER JOIN admin.AccountingTreatmentCustomizations z
              ON a.AccountingTreatmentID = z.AccountingTreatmentID
				LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etl
              on z.loadpackageid = etl.packageid
			LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etle
              on z.extractpackageid = etle.packageid
			Where  a.SubjectArea = @SubjectArea 
			    and a.Active = 1  
			and z.Frequency not in (1,7) )     
			
			 
     If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Update 2 Failed from proc  Accounting.dbo.usp_SetAccountingTreatment_Claims_Schedules '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	  End	

---  Report on What was updated

SELECT 
       a.AccountingTreatmentID,
       a.SubjectArea,
       a.Treatment,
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
 Where  a.SubjectArea = @SubjectArea  
     and a.Active = 1 
     --and z.Frequency not in (1,7)       
GROUP BY
		etl.Priority,
		etl.Dependencies,
       a.SubjectArea,
       a.Treatment,
       a.FileSuffix,
       z.Frequency,
       a.accountingtreatmentid,
       etl.PackageName,
       etle.PackageName    
ORDER BY
       etl.Priority,
       etl.Dependencies,
       SubjectArea,
       a.Treatment
       
     If @@Error <> 0 
		Begin 
  		Set @ErrorMessage =  'Select Failed from proc  Accounting.dbo.usp_SetAccountingTreatment_Claims_Schedules '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 



