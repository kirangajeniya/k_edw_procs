-- Database: Accounting
-- Schema: audit
-- Procedure: usp_Lookuptab_refresh



CREATE PROC [AudiT].[usp_Lookuptab_refresh]
AS
/**********************************************************************************
	**     Name:    [audit].[usp_Lookuptab_refresh] 
	**     Desc:    Inserts to the Look up Audit table :  Audit_lookup_table 
	** ----------------------------------------------------------------------------------------
	** Use this procedure to refresh the Audit Look up table for all source systems and for the current period  
	** This query gets the AccountingTreatmentId, Sourcesystem, Account Code, JournalSource on Monthly basis from AccountingTreatment, at.AccountingTreatmentControl 
	** and at.AccountingTreatmentCustomizations  tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     10/31/2018    Rajesh K Ramasamy     Initial Version
	**********************************************************************************/

Begin Try
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables if any 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity   int 
			  ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

Truncate table Audit.Audit_lookup_table

Insert into Audit.Audit_lookup_table 

Select distinct AccountingtreatmentId,  Sourcesystem, Journalsource , AccountCode ,  getdate() as 'Load_date', ltrim(rtrim(Journal_Desc)) AS Journal_Desc
from ( 
	Select distinct cust.accountingtreatmentId, cust.sourcesystem, cust.journalsource, cont.AccountCode COLLATE Latin1_General_CI_AI AS AccountCode  , ltrim(rtrim(CUST.dESCRIPTION)) AS Journal_Desc 
			  FROM at.AccountingTreatmentCustomizations cust 
			 INNER JOIN at.AccountingTreatment acct -- Primary Table that describes an Accounting Treatment
				ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
			 INNER JOIN at.AccountingTreatmentControl cont -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
				ON acct.AccountingTreatmentID = cont.AccountingTreatmentID 
			 where cont.Active  = 1 and cont.Multiplier  = 1  
			  
		union 
			select distinct cust.accountingtreatmentId, cust.sourcesystem, cust.journalsource, cont.AccountCode COLLATE Latin1_General_CI_AI AS AccountCode  , ltrim(rtrim(CUST.dESCRIPTION)) AS Journal_Desc 
			 FROM [admin].[AccountingTreatmentCustomizations_v6] cust 
			 inner JOIN [admin].AccountingTreatment_v6 acct -- Primary Table that describes an Accounting Treatment
				ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
			 inner JOIN [admin].AccountingTreatmentControl_v6 cont -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
			    ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
			  where cont.Active  = 1  and cont.Multiplier  = 1  
			  			 
	) A 

End try 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch



