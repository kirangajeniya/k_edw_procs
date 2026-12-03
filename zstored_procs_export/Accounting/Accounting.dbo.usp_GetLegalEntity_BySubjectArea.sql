-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetLegalEntity_BySubjectArea




CREATE Procedure [dbo].[usp_GetLegalEntity_BySubjectArea] 
				@SubjectArea varchar(50),
				@SourceSystem varchar(25)
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetLegalEntity_BySubjectArea] 
**     Desc:    Selects the list of Legal Entities from the Sub Ledger table and Account Treatment Tables
**                 By Subject Area.  Subject Area is passed in as a variable. 
** 
**     Tables:  dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**            
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     01/13/2011   CJ                         Updated for Source System
**
**********************************************************************************/
Begin Try 

Declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the SubjectArea and Period to be extracted.
--  It will pass back the Legal Entity  with the file suffix appended
--  CJ Modified to return onlyLegal Entities that have records within the Sub Ledger
----------------------------------------------------------------------------------------

If @SubjectArea is null or @SubjectArea = ' ' 
	Begin
		set @vsPrintMessage = 'Subject Area Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
	end
else
	Begin			
		Select distinct cus.LegalEntity as 'LegalEntity'
		FROM Accounting.admin.AccountingTreatment act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE SubjectArea = @SubjectArea
		    and cus.SourceSystem = @SourceSystem
		and cus.LegalEntity in ( Select LegalEntity 
										 from  dbo.SubLedger sub
										  where cus.AccountingTreatmentID = sub.AccountingTreatmentID
										  group by LegalEntity 
										  having COUNT(*) > 0)
		Order by cus.LegalEntity  --Get the list of legal entities where they 
								  -- exist on the account treatments table and
								  -- they have ahd activity or rows onthesub ledger table 		
	End    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 







