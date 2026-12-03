-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetFileSuffix_BySubjectArea_OB_v6



CREATE  PROCEDURE  [dbo].[usp_GetFileSuffix_BySubjectArea_OB_v6] 
				@SubjectArea varchar(50)
				--@BusinessType Varchar(50)
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetFileSuffix_BySubjectArea_OB] 
**     Desc:    Selects the File Suffix from the Sub Ledger table and Account Treatment Tables
**                 By Subject Area.  Subject Area is passed in as a variable. 
** 
**     Tables:  dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**            
**		Used Bby SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     02/09/2011   VB				          OB Version
**     08/04/2011   VB				          Back to Orignal Version. Removed Business Type
**
Select AT.AccountingTreatmentID,AT.SubjectArea,AT.Treatment,AccountCode,Period,COUNT(*) RecCount From SubLedger SL
	Inner Join admin.AccountingTreatment AT
		on AT.AccountingTreatmentID = SL.AccountingTreatmentID
Where SourceSystem = 'OPENBOX' And Period='2011001' And SubjectArea = 'Premium'
Group by AT.AccountingTreatmentID,AT.SubjectArea,AT.Treatment,AccountCode,Period
Order by Treatment ,Period,AccountCode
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
			WHERE cus.SourceSystem = 'OPENBOX' And SubjectArea LIKE '%'+ @SubjectArea + '%' -- returns the File Suffis for a given subject area
	End    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 









