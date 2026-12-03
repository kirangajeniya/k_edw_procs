-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetFileSuffix_BySubjectArea_v6



CREATE  PROCEDURE   [dbo].[usp_GetFileSuffix_BySubjectArea_v6] 
				@SubjectArea varchar(50),
				@SourceSystem varchar(25)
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
**     01/13/2011   CJ                        Updated for SourceSystem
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
		FROM Accounting.admin.AccountingTreatment_v6 act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations_v6 cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE SubjectArea like '%'+ @SubjectArea + '%'-- returns the File Suffix for a given subject area
			and cus.SourceSystem = @SourceSystem  -- for a given Source System
	End    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 








