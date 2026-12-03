-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_InsertPackageScheduleRunOutput







CREATE Procedure [dbo].[usp_SUNGL_InsertPackageScheduleRunOutput] 
					@PackageName varchar(250)				
					
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_SUNGL_InsertPackageScheduleRunOutput] 
**     Desc:   Inserts a log of packages running  
**     Tables: admin.EtlSsisPackage_Schedule_Run_Output
**            
**		Used By the LG_SUNGL SSIS Packages    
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
		  ,@AccountingPeriod datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		


INSERT INTO [ETL].[admin].[EtlSsisPackage_Schedule_Run_Output]
           ([RunDate]
           ,[ApplicationName]
           ,[PackageID]
           ,[PackageName]
           ,[PackageRunOutput])
     VALUES
           (getdate()
           ,'Accounting'
           ,0 
           ,@PackageName
           ,'Begin Package Eecution')

   
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 


