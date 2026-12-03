-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetAccountingTreatment_Schedules



CREATE Procedure [dbo].[usp_GetAccountingTreatment_Schedules] 
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetAccountingTreatment_Schedules] 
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



SELECT 
       a.AccountingTreatmentID,
       a.SubjectArea,
       a.Treatment,
       a.FileSuffix,
       ISNULL(s.JournalSource,z.JournalSource) AS JournalSource,
       COUNT((s.AccountingTreatmentID)) AS RowsLoaded,
       ISNULL(CONVERT(VARCHAR,CONVERT(DATE,DateAdded)),'') AS LoadDate,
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
       ,etl.PackageName				as LoadPackage,
        etle.PackageName				as ExtractPackage
FROM admin.AccountingTreatment a
       INNER JOIN admin.AccountingTreatmentCustomizations z
              ON a.AccountingTreatmentID = z.AccountingTreatmentID
       LEFT JOIN dbo.SubLedger s
              ON s.AccountingTreatmentID = a.AccountingTreatmentID
       LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etl
              on z.loadpackageid = etl.packageid
       LEFT JOIN  ETL.admin.EtlSsisPackage_Schedule etle
              on z.extractpackageid = etle.packageid
GROUP BY
       a.SubjectArea,
       a.Treatment,
       a.FileSuffix,
       s.JournalSource,
       z.JournalSource,
       z.Frequency,
       a.accountingtreatmentid,
       etl.PackageName,
       etle.PackageName,
       CONVERT(DATE,DateAdded)
ORDER BY
       SubjectArea,
       Treatment


 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed from proc  Accounting.dbo.usp_GetAccountingTreatment_Schedules '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 


