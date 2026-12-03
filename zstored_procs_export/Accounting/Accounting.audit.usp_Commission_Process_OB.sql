-- Database: Accounting
-- Schema: audit
-- Procedure: usp_Commission_Process_OB


CREATE PROCEDURE [audit].[usp_Commission_Process_OB] --'20170501'
@PERIOD1 datetime
AS
/**********************************************************************************
	**     Name:     [audit].[usp_Commission_Process_OB] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger aggregated Commission for all source systems  
	** This query gets the Aggregated commission on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/12/2019    Sekhar Tekumudi   Initial Version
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

Select  Substring(convert(varchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),4,2) as  'Report_Period',
		lk.AccountingtreatmentId, 
		lk.AccountCode, 
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'null')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(RDU.Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(RDU.OrigAmount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_sourcetable
   from ( 
/* OPENBOX */

SELECT   'OPENBOX' collate Latin1_General_CI_AI AS GD1   
		,'LYC' collate Latin1_General_CI_AI AS  mbu		
		,'' collate Latin1_General_CI_AI AS l01
		,CLASS.T2Code collate Latin1_General_CI_AI as l02
		,'' collate Latin1_General_CI_AI as l03 
		,'' collate Latin1_General_CI_AI as l06
		,'' collate Latin1_General_CI_AI AS l07 
		,'' collate Latin1_General_CI_AI as l10
		,(RS.COMM * -1)  as OrigAmount
		,(RS.COMM_USD * -1)  as Amount
		,'PMCOM' as Journalsource
		FROM EDW_PREPROD.dbo.MAP_CONTRACT MC
			Left Outer Join EDW_PREPROD.dbo.ATT_CNTRCT_SEC SEC
				On  SEC.BE_ID = MC.CNTRCT_SEC collate Latin1_General_CI_AI
			Inner Join EDW_PREPROD.WHSUSR.RS_RI_Acct RS
				On rs.CONTRACT_OID = mc.BE_ID  collate Latin1_General_CI_AI
			Left Outer Join EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR ORIGCUR 
				On ORIGCUR.BE_ID = RS.TIRS_ORIG_TIRS_ORIG_CURR_	collate Latin1_General_CI_AI	 
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
				on MT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID collate Latin1_General_CI_AI
			Left Outer Join  SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS
				 ON  MC.DIV_NAME collate Latin1_General_CI_AI=CLASS.ProductGroupName
				AND MC.DEPT_NAME collate Latin1_General_CI_AI = CLASS.ProductDepartmentName
				AND MC.SUB_DEPT_NAME collate Latin1_General_CI_AI = CLASS.SectionName
	Where 
	MC.PLCY_SRC='OPENBOX' And 
	MC.END_DATE='12/31/9999' And
	SEC.END_DATE ='12/31/9999' 	
    And RS.REV_CD In ('LR12','LR15','LR22','LR23','LR28','LR16','LR17') 
	and REPLACE(Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('0' + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME)),2),'/',0) = @PERIOD3
And RS.COMM <> 0
) RDU
inner join Audit.Audit_lookup_table lk on 
RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
and RDU.Journalsource = lk.journalsource
where Sourcesystem='OPENBOX' AND lk.AccountingtreatmentId=100316
group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 ,RDU.l10, RDU.Journalsource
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
	   isnull(l_10,'null') as L10, 	
	   JournalSource,    
	   cast (sum(amount) as decimal(20,2))  as 'Amount',
	   cast (sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast (sum(Otheramount) as decimal(20,2)) as 'OtherAmount'
	into #Audit_Targettab_1  
	from 	
	(
	Select  A.AccountingtreatmentId,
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
where period = @PERIOD3	and a.JournalSource = 'PMCOM'  AND b.AccountingtreatmentId=100316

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
where period = @PERIOD3	and a.JournalSource = 'PMCOM'  AND b.AccountingtreatmentId=100316 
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

