-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetICPLegalEntity_ByPeriod



CREATE Procedure [dbo].[usp_GetICPLegalEntity_ByPeriod] 
				@Period varchar(50)
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetICPLegalEntity_ByPeriod] 
**     Desc:    Selects the list of ICP Legal Entities from the Sub Ledger table and Account Treatment Tables
**                 By Period.   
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
--  Use this procedure to Get the ICP Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the Period to be extracted.
--  It will pass back the Legal Entity  
--  CJ Modified to return onlyLegal Entities that have records within the Sub Ledger
----------------------------------------------------------------------------------------

If @Period is null or @Period = ' ' 
	Begin
		set @vsPrintMessage = 'Period Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
	end
else
	Begin			
		Select distinct cus.LegalEntity as 'LegalEntity'
		FROM Accounting.admin.AccountingTreatment act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE SubjectArea = 'ICP'
				and cus.LegalEntity in ( Select LegalEntity 
										 from  dbo.SubLedger sub
										  where cus.AccountingTreatmentID = sub.AccountingTreatmentID
										  and JournalType = 'ICP'
										  and period = @Period
										  group by LegalEntity 
										  having COUNT(*) > 0)
		Order by cus.LegalEntity
	End    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 






