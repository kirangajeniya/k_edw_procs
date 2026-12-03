-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetLegalEntity_ByFileSuffix_OB




CREATE Procedure [dbo].[usp_GetLegalEntity_ByFileSuffix_OB] 
				@FileSuffix varchar(50),
				@SubjectArea varchar(50),
				@Period varchar(07)--,
				--@BusinessType Varchar(50)
AS
/**********************************************************************************
**     Name:    [dbo].[usp_GetLegalEntity_ByFileSuffix_OB] 
**     Desc:    Selects the Legal Entity based on File Suffix
**                 By Subject Area, File Suffix and Period
** 
**     Tables:  dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**            
**		Used Bby SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     02/09/2011   VB				          OB Version
**     02/09/2011   VB				          Added The Business Type to the SP to get Direct or Assumed
**     04/08/2011   VB				          Removed The Business Type to the SP to get Direct or Assumed as Subject Area Identifies it.
**
**********************************************************************************/	

Begin Try 

Declare @vsPrintMessage varchar(255)

If @FileSuffix is null or @FileSuffix = ' ' 
	Begin
		set @vsPrintMessage = 'Subject Area Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
end
	--If @BusinessType = 'Direct'
	--Begin
		
		Select distinct cus.LegalEntity as 'LegalEntity'
		FROM Accounting.admin.AccountingTreatment act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE FileSuffix = @FileSuffix 
		    and SubjectArea = @SubjectArea
		    and cus.LegalEntity in ( Select LegalEntity 
										 from  dbo.SubLedger sub
										 INNER JOIN  admin.AccountingTreatment at
											on at.AccountingTreatmentID = sub.AccountingTreatmentID 
										  where cus.AccountingTreatmentID = sub.AccountingTreatmentID
										  and sub.Period = @Period
										  and at.SubjectArea= @SubjectArea
										  and at.FileSuffix = @FileSuffix  
										  group by LegalEntity 
										  having COUNT(*) > 0)
			And cus.SourceSystem = 'OPENBOX'
							
		Order by cus.LegalEntity


 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 





