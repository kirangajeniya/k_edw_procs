-- Database: Accounting
-- Schema: AT
-- Procedure: usp_GetSourceSystemSubjectAreaByFrequency


--execute [at].[usp_GetSourceSystemSubjectAreaByFrequency] 2,'FirstGen'
--execute [at].[usp_GetSourceSystemSubjectAreaByFrequency] 3,'FirstGen'

CREATE  PROCEDURE   [at].[usp_GetSourceSystemSubjectAreaByFrequency] 
				@Frequency varchar(25),
				@SourceSystem Varchar(25)
as				
/**********************************************************************************
**     Name:    at.[usp_GetSourceSystemSubjectAreaByFrequency] 
**     Desc:    Selects the list of Source Systems and Subject Areas from the Account Treatment Tables
**                 By Frequency.   
** 
**     Tables:  dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**            
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     01/14/2011   CJ				          Initial Version
**     03/14/2011   VB				          Pass Source System to SP
**     03/29/2011   VB				          Pass Subject Area Tooto SP
**   
**
**********************************************************************************/
Begin Try 

Declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the SourceSystem and Subject Areas from the Accounting Treatment tables. 
--  Pass in the Frequency
--  It will pass back the list of SourceSystem and Subject Areas that are scheduled to run for that Frequency  
----------------------------------------------------------------------------------------

If @Frequency is null or @Frequency = ' ' 
	Begin
		set @vsPrintMessage = 'Frequency Parameter Not Set Correctly '  
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
	end
else
	Begin			
		Select distinct cus.SourceSystem as 'SourceSystem', 
		CASE WHEN act.subjectarea like '%Claim%' THEN 'CLAIM' ELSE act.SubjectArea END as 'SubjectArea'
		FROM at.AccountingTreatment act
		INNER JOIN at.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE cus.Frequency = @Frequency
		And CASE
			When SourceSystem IN ('DRAGON','IVOS','AR') Then 'DRAGON'
			Else SourceSystem
		End  = @SourceSystem
		--And act.SubjectArea LIKE '%' + @strSubjectArea + '%' 
	End    
 End Try

Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch 















