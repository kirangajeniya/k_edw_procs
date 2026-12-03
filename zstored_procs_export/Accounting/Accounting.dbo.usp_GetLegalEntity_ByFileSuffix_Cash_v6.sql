-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetLegalEntity_ByFileSuffix_Cash_v6



CREATE  PROCEDURE  [dbo].[usp_GetLegalEntity_ByFileSuffix_Cash_v6] 
				@FileSuffix varchar(50),
				@Period varchar(07),
				@Frequency int
AS				
/**********************************************************************************
**     Name:    [dbo].[usp_GetLegalEntity_ByFileSuffix_Cash] 
**     Desc:    Gets the list of Legal Entities based on File Suffix, Subject Area, Source System and Frequency
**     Tables:  
**
** 		dbo.SubLedger
** 			Source Fact table of all direct and ceded premium subject to ICP
**
**		admin.AccountingTreatment
**			Contains definition of all accounting treatments
**
**
**		admin.AccountingTreatmentCustomizations
**			Contains Journal Customizations for SunGL entires for all treatments
**
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**							              Initial Version
**     06/01/2011    VB			          Add Frequency as a Parameter and also update the Queries. Also changed the Procedure Script from DROP/CREATE to ALTER.
**     02/05/2014    VB			          Updated for european consolidation
**********************************************************************************/

Begin Try 

Declare @vsPrintMessage varchar(255)

If @FileSuffix is null or @FileSuffix = ' ' 
	Begin
		set @vsPrintMessage = 'Subject Area Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
end

	Begin			
	Select DISTINCT SUB.LegalEntity from  dbo.SubLedger_v6 sub
    INNER JOIN  admin.AccountingTreatment_V6 at
    on at.AccountingTreatmentID = sub.AccountingTreatmentID 
    INNER JOIN Accounting.admin.AccountingTreatmentCustomizations_v6 cus
    ON cus.AccountingTreatmentID = sub.AccountingTreatmentID
    where 
	FileSuffix = @FileSuffix 
	and SubjectArea = 'CASH'
	and Frequency = @Frequency 
	and period = @period
    group by SUB.LegalEntity 
    having COUNT(*) > 0
		
	order by sub.legalentity	
		
	end 
		
		

 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch





