-- Database: Accounting
-- Schema: audit
-- Procedure: usp_Commission_Process


CREATE PROCEDURE [audit].[usp_Commission_Process] 
@PERIOD1 datetime
AS
/**********************************************************************************
	**     Name:     [audit].[usp_Commission_Process] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger aggregated Commission for all source systems  
	** This query gets the Aggregated commission on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     10/31/2018    Rajesh K Ramasamy   Initial Version
	**     02/14/2019 	 Sekhar Tekumudi       V.1.0 --added is procede=0 in the whare clause for VAULT
	**     03/12/2019 	 Sekhar Tekumudi       Removed OPENBOX Code


	**********************************************************************************/
BEGIN TRY
set nocount on

Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity   int 
			  ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_sourcetable', N'U') IS NOT NULL   
DROP TABLE #Audit_sourcetable
IF OBJECT_ID(N'tempdb..#Audit_Targettab_1', N'U') IS NOT NULL   
DROP TABLE #Audit_Targettab_1

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int
declare @TargetBatchID int 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
select @Srcbatchid= ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the Commission from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
lk.AccountingtreatmentId, 
lk.AccountCode, 
a.GD1 as SourceSystem, 
a.mbu as LegalEntity, 
a.l01,  
a.l02, 
a.l03, 
a.l06, 
a.l07 , 
isnull(a.l10,'') as l10,
a.Journalsource, 
round(Sum(a.COMMISION),2) as Amt , 
Round(Sum(a.COMMISSIONUSD),2) as AmtinUSD ,
Getdate() as 'LoadDate',
'9999-12-31 00:00:00.000' as 'EndDate'
into #Audit_sourcetable
FROM (
/* GENIUS AND DRAGON*/
select a.GD1, a.mbu, a.l01,  a.l02, a.l03, a.l06, a.l07 ,a.l10,  COMMISION, COMMISSIONUSD , 'PMCOM' as Journalsource
from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING a 
INNER JOIN EDW_PREPROD.DBO.ATT_REV_CD_EDW RC ON RC.BE_ID = a.REV_CD_OID	
where accounting_period_date = @PERIOD1 
and (COMMISION ! = 0 or COMMISSIONUSD != 0)
and RC.rev_cd_cd ='COM' 


UNION ALL
/* VAULT */
select case when a.GD1 = 'ONESHIELD' then 'VAULT' else a.GD1 end as GD1, 
a.mbu, a.l01,  a.l02, a.l03, a.l06, a.l07 ,a.l10,  transaction_amount, transaction_amount__USD_ , 'PMCOM' as Journalsource
from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING a 
INNER JOIN EDW_PREPROD.DBO.ATT_REV_CD_EDW RC ON RC.BE_ID = a.REV_CD_OID	
where accounting_period_date = @PERIOD1 
and (transaction_amount__USD_ ! = 0 or transaction_amount != 0)
and RC.rev_cd_cd in ('VLT_COM','COM') 
and a.gd1 = 'ONESHIELD'
AND is_procede=0
AND	RC.End_Date ='9999-12-31 00:00:00.000'

) A 
inner join Audit.Audit_lookup_table lk on 
a.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
and a.Journalsource = lk.journalsource
WHERE lk.Journal_desc not like '%Lead%' and Sourcesystem<>'OPENBOX' 
group by lk.AccountingtreatmentId, lk.AccountCode, a.GD1, a.mbu, a.l01,  a.l02, a.l03, a.l06, a.l07 ,a.l10, a.Journalsource
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
as 'Report_Period',
AccountingtreatmentId,
AccountCode,
Sourcesystem,
Legalentity, 	
l_01 as L01, 
l_02 as L02, 
l_03 as L03, 
l_06 as L06,
l_07 as L07, 
isnull(l_10,'') as L10, 	
JournalSource,    
cast((sum(amount)) as decimal(20,2)) as 'Amount',
cast((sum(reportingAmount_3)) as decimal(20,2)) as 'ReportingAmount_3', 
cast((sum(Otheramount)) as decimal(20,2) ) as 'OtherAmount',
Getdate() as 'LoadDate',
'9999-12-31 00:00:00.000' as 'EndDate' 
into #Audit_Targettab_1  
from 
(Select  A.AccountingtreatmentId,
A.accountcode,
A.sourcesystem,
A.legalentity, 	
l_01, 
l_02, 
l_03, 
l_06,
l_07, 	
isnull(l_10,'') as L_10, 	
A.JournalSource,
isnull(amount,0) as 'Amount'  , 
isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
isnull(Otheramount,0) as 'OtherAmount'
from at.subledger_sign a
INNER JOIN Audit.Audit_lookup_table B
ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
where period = @PERIOD3	and a.JournalSource = 'PMCOM'
and b.Journal_desc not like '%Lead%' 
 
union all	 
Select   A.AccountingtreatmentId,
A.accountcode,
A.sourcesystem,
A.legalentity, 	
l_01, 
l_02, 
l_03, 
l_06,
l_07, 	    
isnull(l_10,'') as L_10, 	
A.JournalSource,
round(isnull(amount,0),2)  as 'Amount'  , 
round(isnull(reportingAmount_3,0),2)  as 'ReportingAmount_3', 
round(isnull(Otheramount,0),2)  as 'OtherAmount'
from subledger_v6_sign   a
INNER JOIN 	Audit.Audit_lookup_table B
ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
where period = @PERIOD3	and a.JournalSource = 'PMCOM' 
and b.Journal_desc not like '%Lead%' 


) A

group by AccountingtreatmentId,
Sourcesystem,
AccountCode,
legalentity, 	
l_01, 
l_02, 
l_03 , 
l_06,
l_07 ,
l_10,
JournalSource
order by AccountingtreatmentId,
Sourcesystem,
JournalSource,
AccountCode,
legalentity, 	
l_01, 
l_02, 
l_03 , 
l_06,
l_07,
l_10

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Sourcetable_archive]
Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
a.AmountInUSD,	a.LoadDate,	getdate() as Enddate,A.BatchID 
from [Audit].[Audit_Sourcetable] A 
INNER JOIN #Audit_sourcetable B 
 on a.Report_period = b.Report_period
and a.AccountingTreatmentId = b.AccountingTreatmentId 
and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
where a.enddate = '9999-12-31 00:00:00.000'

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
;with ctetemp as 
( 
Select *  from [Audit].[Audit_Sourcetable] A 
where exists (
Select 1 from #Audit_sourcetable B 
where a.AccountingTreatmentId = b.AccountingTreatmentId 
and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Report_period = b.Report_period
and a.l01 = b.l01 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l02 = b.l02 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l03 = b.l03 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l06 = b.l06 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l07 = b.l07 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l10 = b.l10 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.enddate = '9999-12-31 00:00:00.000') 
) 
delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert	into [Audit].[Audit_Sourcetable]
Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate,(cast(@Srcbatchid as int) + 1) as BatchId
from	#Audit_sourcetable  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Targettable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Targettable_archive]
Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate,A.BatchID 
from [Audit].[Audit_Targettable] A 
INNER JOIN  #Audit_Targettab_1  B 
on a.Report_period = b.Report_period
and a.AccountingTreatmentId = b.AccountingTreatmentId 
and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
where a.enddate = '9999-12-31 00:00:00.000' 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Targettable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

;with ctetemp as 
( 
Select *  from [Audit].[Audit_Targettable] A 
where exists (
Select 1 from #Audit_Targettab_1 B 
where a.AccountingTreatmentId = b.AccountingTreatmentId 
and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
and a.Report_period = b.Report_period
and a.l01 = b.l01 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l02 = b.l02 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l03 = b.l03 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l06 = b.l06 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l07 = b.l07 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.l10 = b.l10 COLLATE SQL_Latin1_General_CP1_CI_AS  
and a.enddate = '9999-12-31 00:00:00.000') 
) 
delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   --Ledger Data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Targettable]
Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate,(cast(@Srcbatchid as int) + 1) as BatchId
from #Audit_Targettab_1  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Batch details to [Audit].[Audit_Batchtable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 
insert into [Audit].[Audit_Batchtable]  
Select	distinct (@Srcbatchid + 1) as BatchId, 
				 Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as Report_Period, 
				 'PMCOM' as Journalsource, 
				 getdate() as LoadStartDate,
				 '9999-12-31 00:00:00.000' as Enddate 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Drop the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_sourcetable
	DROP TABLE #Audit_Targettab_1

END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

