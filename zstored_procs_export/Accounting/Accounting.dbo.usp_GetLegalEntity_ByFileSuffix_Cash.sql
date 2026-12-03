-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetLegalEntity_ByFileSuffix_Cash



CREATE Procedure [dbo].[usp_GetLegalEntity_ByFileSuffix_Cash] 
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
		Select distinct CASE WHEN cus.[LegalEntity] IN('AWD','AWR') THEN 'ADU' 
							 WHEN cus.[LegalEntity] IN('AWL','ARL') THEN 'ALO' 
							 ELSE cus.[LegalEntity] 
					    END as 'LegalEntity'
		FROM Accounting.admin.AccountingTreatment act
		INNER JOIN Accounting.admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE FileSuffix = @FileSuffix 
		    and SubjectArea = 'CASH'
		    and Frequency = @Frequency 
		    and CASE WHEN cus.[LegalEntity] IN('AWD','AWR') THEN 'ADU' WHEN cus.[LegalEntity] IN('AWL','ARL') THEN 'ALO' ELSE cus.[LegalEntity] END 
								in ( Select LegalEntity 
										 from  dbo.SubLedger_Agg sub
										 INNER JOIN  admin.AccountingTreatment at
											on at.AccountingTreatmentID = sub.AccountingTreatmentID 
										  where cus.AccountingTreatmentID = sub.AccountingTreatmentID
										  and sub.SourceSystem = cus.SourceSystem
										  and sub.Period = @Period
										  and at.SubjectArea= 'CASH'
										  and at.FileSuffix = @FileSuffix  
										  group by LegalEntity 
										  having COUNT(*) > 0)
		Order by CASE WHEN cus.[LegalEntity] IN('AWD','AWR') THEN 'ADU' 
							 WHEN cus.[LegalEntity] IN('AWL','ARL') THEN 'ALO' 
							 ELSE cus.[LegalEntity] 
					    END
  
	End

 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
End Catch


