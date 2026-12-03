-- Database: Accounting
-- Schema: audit
-- Procedure: usp_ClaimReserve_RESLA


CREATE PROCEDURE [audit].[usp_ClaimReserve_RESLA]
@PERIOD1 datetime
AS

/**************************************************************************************************************************************************************************************************************************
	**     Name:    [audit].[usp_ClaimReserve_RESLA] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Claim Reserve LAE for all source systems  
	** This query gets the Claim Reserve LAE from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/15/2018    Rajesh K Ramasamy     Initial Version
*************************************************************************************************************************************************************************************************************************/
BEGIN TRY
 Set NoCount ON

	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	
 
IF OBJECT_ID(N'tempdb..#Audit_SRC_RESLA', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_RESLA
IF OBJECT_ID(N'tempdb..#Audit_TRG_RESLA', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_RESLA

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int
--set @PERIOD1 = '20180801'; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the Claim Reservs LAE from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
 		lk.AccountingtreatmentId, 
		lk.AccountCode, 
		a.GD1 as SourceSystem, 
		a.LegalEntity , 
		a.l01,  
		a.l02, 
		a.l03, 
		a.l06, 
		a.l07, 
		isnull(a.l10,'') as l10, 
		a.Journalsource, 
		Sum(a.OTHERAMOUNT) as Amt , 
		Sum(a.AMOUNT) as AmtinUSD ,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_RESLA
   from ( 
   		 SELECT CAST((ISNULL(CLM_ALAE_RES_USD_CALC, 0) + ISNULL(CLM_DEF_RES_USD_CALC, 0) + ISNULL(CLM_EXP_RES_USD_CALC, 0)
	 + ISNULL(CLM_LEG_RES_USD_CALC, 0) + ISNULL(CLM_LIT_RES_USD_CALC, 0)) AS DECIMAL(15, 2))  AS AMOUNT,
	   CAST((ISNULL(RDC.CLM_RES_ORIG ,0)) AS DECIMAL(15,2))  as  otheramount ,
       CONVERT(VARCHAR(10), UPPER(RDc.MBU)) AS LegalEntity,
       ISNULL(L01, '') AS L01,
       ISNULL(L02, '') AS L02,
       ISNULL(L03, '') AS L03,
       ISNULL(L04, '') AS L04,
       ISNULL(L05, '') AS L05,
       ISNULL(L06, '') AS L06,
       ISNULL(L07, '') AS L07,
       ISNULL(L08, '') AS L08,
       ISNULL(L09, '') AS L09,
       ISNULL(L10, '') AS L10,
       ((CAST((ISNULL(RDC.CLM_RES_ORIG, 0)) AS DECIMAL(15, 2)) ) * RPTCURR1) AS ReportingAmount_3,
       ((CAST((ISNULL(RDC.CLM_RES_ORIG, 0)) AS DECIMAL(15, 2)) ) * RPTCURR2) AS ReportingAmount_4,
	   gd1 as gd1,
	   'RESLA' as JournalSource 
  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
  LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
    ON ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
  WHERE RDC.accounting_period_date  = @Period1
   AND (CAST((ISNULL(CLM_ALAE_RES_USD_CALC, 0) + ISNULL(CLM_DEF_RES_USD_CALC, 0) + ISNULL(CLM_EXP_RES_USD_CALC, 0)
      + ISNULL(CLM_LEG_RES_USD_CALC, 0) + ISNULL(CLM_LIT_RES_USD_CALC, 0)) AS DECIMAL(15, 3)) <> 0 )
		) A 
	inner join Audit.Audit_lookup_table lk on 
		a.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and a.Journalsource = lk.journalsource
	and lk.journal_desc  not like '%RI -%'
	group by lk.AccountingtreatmentId, lk.AccountCode, a.GD1, a.LegalEntity, a.l01,  a.l02, a.l03, a.l06, a.l07 ,l10,  a.Journalsource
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
	   round(sum(amount),2)  as 'Amount',
	   round(sum(reportingAmount_3),2) as 'ReportingAmount_3', 
	   round(sum(Otheramount),2) as 'OtherAmount',
	   Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
	into #Audit_TRG_RESLA  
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
	where period = @PERIOD3	
	      and a.JournalSource = 'RESLA' 
		  and b.journal_desc  not like '%RI -%'
	union all	 
	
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
   
	 from subledger_v6_sign   a
	INNER JOIN 	Audit.Audit_lookup_table B 
	   ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
	  AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	  AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	where period = @PERIOD3	 
	  and a.JournalSource = 'RESLA' 
	  and b.journal_desc  not like '%RI -%'
	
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
--Insert the RDU Source data to the [AT].[Audit_Sourcetable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_RESLA B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
  
		where a.enddate = '9999-12-31 00:00:00.000'
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the old data from the Source table [AT].[Audit_Sourcetable]
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_RESLA B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the recent execution to the Source table [AT].[Audit_Sourcetable]
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			
	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_RESLA  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the older Ledger data to the [AT].[Audit_Targettable_archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_RESLA  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			   
		where a.enddate = '9999-12-31 00:00:00.000'
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older execution data from the current table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_RESLA B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the latest executed data to [Audit].[Audit_Targettable]
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	    from #Audit_TRG_RESLA  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Update or Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, Report_Period, Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
	  from	#Audit_TRG_RESLA  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Drop the temp tables: 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DROP TABLE #Audit_SRC_RESLA
DROP TABLE #Audit_TRG_RESLA

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY

Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

