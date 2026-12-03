-- Database: Accounting
-- Schema: AT
-- Procedure: usp_GetFileSuffix_BySubjectArea_IBNR


--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	



CREATE  procedure   [AT].[usp_GetFileSuffix_BySubjectArea_IBNR] 
				@SubjectArea varchar(50),
				@SourceSystem varchar(25)
as				
/**********************************************************************************
**     Name:    at.[usp_GetFileSuffix_BySubjectArea] 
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
begin try 

declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the SubjectArea 
--  It will pass back the list of Legal Entities with the file suffix appended
----------------------------------------------------------------------------------------

if @SubjectArea is null or @SubjectArea = ' ' 
	begin
		set @vsPrintMessage = 'Subject Area Parameter Not Set Correctly '  
		exec etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
	end
else
	begin			
		select distinct act.FileSuffix as 'FileSuffix'
		from at.AccountingTreatment act
		inner join at.AccountingTreatmentCustomizations cus
				on act.AccountingTreatmentID = cus.AccountingTreatmentID
		where SubjectArea like '%'+ @SubjectArea + '%'-- returns the File Suffix for a given subject area
			and cus.SourceSystem = @SourceSystem  -- for a given Source System
	end    
 end try
 
begin catch     
       exec etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
end catch 








