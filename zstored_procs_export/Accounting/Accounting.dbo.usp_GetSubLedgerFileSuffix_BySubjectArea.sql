-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetSubLedgerFileSuffix_BySubjectArea



Create Procedure [dbo].[usp_GetSubLedgerFileSuffix_BySubjectArea] 
				@SubjectArea varchar(50),
				@Period  varchar(07)	
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetFileSuffix_BySubjectArea] 
**     Desc:    Selects the File Suffix from the Sub Ledger table and Account Treatment Tables
**                 By Subject Area.  Subject Area is passed in as a variable. 
** 
**     Tables:  dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**            
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
Begin Try 

Declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the SubjectArea 
--  It will pass back the list of Legal Entities with the file suffix appended
----------------------------------------------------------------------------------------

If @SubjectArea is null or @SubjectArea = ' ' 
	Begin
		set @vsPrintMessage = 'Subject Area Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
	end
else
	Begin			
		Select distinct act.FileSuffix as 'FileSuffix'
		FROM Accounting.admin.AccountingTreatment act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE SubjectArea = @SubjectArea -- returns the File Suffis for a given subject area
		  and act.FileSuffix in ( Select FileSuffix 
										 from  dbo.SubLedger sub
										 INNER JOIN  admin.AccountingTreatment at
											on at.AccountingTreatmentID = sub.AccountingTreatmentID 
										  where cus.AccountingTreatmentID = sub.AccountingTreatmentID
										  and sub.Period = @Period
										  and at.SubjectArea= @SubjectArea
										  group by FileSuffix
										  having COUNT(*) > 0)


	End    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 




