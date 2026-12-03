-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PRORL


CREATE PROCEDURE [audit].[usp_PRORL] 
@PERIOD1 datetime
AS

/**************************************************************************************************************************************************************************************************************************
	**     Name:    [audit].[usp_PRORL] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger aggregated Claim reserves LAE for all source systems  
	** This query gets the Aggregated LAE exp on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/09/2018    Rajesh K Ramasamy     Initial Version
	**	   04/08/2019 	 Sekhar Tekumudi       V.2.0 --added a SELECT STATEMENT IN THE SOURCE FOR GD1 AS policy_source in the where clause and Grouped two Account Codes into one

*************************************************************************************************************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON

	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_PRORL', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_PRORL
IF OBJECT_ID(N'tempdb..#Audit_TRG_PRORL', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_PRORL

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int
--set @PERIOD1 = '20180901' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the Claim reserves LAE from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
 		lk.AccountingtreatmentId, 
		CASE WHEN  LK.AccountCode IN (50701,50751) THEN '50751' ELSE AccountCode END AS AccountCode , 
		a.GD1 as SourceSystem, 
		a.LegalEntity , 
		a.l01,  
		a.l02, 
		a.l03, 
		a.l06, 
		a.l07, 
		isnull(a.l10,'') as l10, 
		a.Journalsource, 
		Sum(a.OtherAmount) as Amt , 
		Sum(a.AmountinUSD) as AmtinUSD ,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_PRORL
   from ( 
   		 
		--900121 
		  SELECT MPD.policy_source AS GD1,
		  RDC.mbu AS LegalEntity, RDC.l01,  RDC.l02, RDC.l03, RDC.l06, RDC.l07 ,isnull(RDC.L10,'null') as L10, 'PRORL' as Journalsource,
	CLM_RES_RI_USD AS AmountinUSD,
   CLM_RES_RI_ORIG  AS OtherAmount,
	(CAST((ISNULL(RDC.CLM_RES_RI_ORIG,0)  * RPTCURR1) AS DECIMAL(15,3)) * 1 * -1) as ReportingAmount_3
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT  MPD														-- MPD there are no Procede Adjustments in POLICY_SOURCe
	INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW           MCE          ON   MPD.BE_ID = MCE.MSTR_PLCY_PARENT
    LEFT JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM    RDC          ON   RDC.CLM_SECT_OID = MCE.BE_ID -- RDC There are Proced Adjustments
	LEFT JOIN  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR       ON   ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
	LEFT JOIN  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2         ON   ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
    LEFT JOIN  EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG ARF       ON   ARF.BE_ID = RDC.AMOUNT_RETAINED_FLAG_OID	
	WHERE YEAR([TRANSACTION_DATE])= Year(@Period1)
			AND MONTH ([TRANSACTION_DATE])= Month(@Period1)
			AND RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%'
			AND RDC.CLM_RES_RI_USD <> 0
			AND MCE.CLM_MSTR_REF <> '-9999'
			AND MCE.CLM_SECT <> '$NOOID'
			AND ACT2.END_DATE = '12/31/9999' 
			AND ACT2.CLM_MVMT_TYP2_CD <> '-9999'
			AND ARF.BE_NAME = 'Not Retained'
			AND ARF.END_DATE = '12/31/9999' 
			AND CASE WHEN ACT2.CLM_MVMT_TYP2_CD in ('DEF','LEG','LIT','EXP','ALA') THEN 'ALA'
					WHEN ACT2.CLM_MVMT_TYP2_CD in ('SUB','SAL') THEN 'IND'
					Else 'IND' END IN ('ALA')
		) A 
	inner join Audit.Audit_lookup_table lk on 
		a.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and a.Journalsource = lk.journalsource
	group by lk.AccountingtreatmentId, lk.AccountCode, a.GD1, a.LegalEntity, a.l01,  a.l02, a.l03, a.l06, a.l07 ,l10,  a.Journalsource
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Claims reserves from the Ledger table 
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
	into #Audit_TRG_PRORL  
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
	      and a.JournalSource = 'PRORL' 
		  --and b.Journal_desc like '%LAE%' 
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
	  and a.JournalSource = 'PRORL' 
	  --and b.Journal_desc like '%LAE%' 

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
--Insert the Source data to the [AT].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_PRORL B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
  
		where a.enddate = '9999-12-31 00:00:00.000'
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_PRORL B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_PRORL  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [AT].[Audit_Targettable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_PRORL  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			   
		where a.enddate = '9999-12-31 00:00:00.000'
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_targettable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_PRORL B 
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
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	    from #Audit_TRG_PRORL  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Update or Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, Report_Period, Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
	    from #Audit_TRG_PRORL  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Drop the temp tables: 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DROP TABLE #Audit_SRC_PRORL
DROP TABLE #Audit_TRG_PRORL

END TRY

Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch



