-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PRCDE_Cash_Premium_100251



CREATE PROCEDURE [audit].[usp_PRCDE_Cash_Premium_100251]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PRCDE_Cash_losses_100254]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Procede Cash Indemnity for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     02/15/2020    Pavan Modem			Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_PROWI', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_PROLO

IF OBJECT_ID(N'tempdb..#Audit_TRG_PROWI', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_PROLO

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--set @PERIOD1 = '20181101' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Source query:  To extract the RI Premium from the RSA table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 

 Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		100251 AccountingtreatmentId, 
		'9999  ' AccountCode,  
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'') as l10,
		RDU.Journalsource,
		cast(Sum(AmountUSD) as decimal(20,2)) as AmtinUSD , 
		cast(Sum(AmountOrig) as decimal(20,2)) as OtherAmount,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
			   
	  into #Audit_Source_PROWI
   from ( 			
select MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,'PROWI' JournalSource,SUM(RDA.TOT_ALLOC_AMT_USD)  AmountUSD
		,SUM(RDA.TOT_ALLOC_AMT_ORIG)  AmountOrig from 
EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT  RDA
		Left Outer Join EDW_PREPROD.dbo.ATT_PYMNT_TYP_EDW PTE
			on PTE.BE_ID = RDA.PYMNT_TYP_ID

	Where 
	 
Convert(Varchar(4),Year(accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(accounting_period_date)),3) = @PERIOD3  and -- '2020001'  And
RDA.TRANS_REF2 -- PICK Both Premium Payable and Comm all WIRES 
IN
			(
				'TL-PROCEDE-WP-D'
				,'TL-PROCEDE-WP-R',
				'TL-PROCEDE-PPD-D'
				,'TL-PROCEDE-PPD-R'
				,'TL-PROCEDE-EPR-D'
				,'TL-PROCEDE-EPR-R'
				,'TL-PROCEDE-COM-D'
				,'TL-PROCEDE-COM-R'
			
			)
					And RDA.TOT_ALLOC_AMT_USD <> 0
		And PTE.PYMNT_TYP_CD ='W' -- PICK ONLY WIRE Transactions

		And CHARINDEX('-RI_',RDA.AuditNumber,1) > 0
		group by MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1
		) RDU
	inner join Audit.Audit_lookup_table lk on 
		  lk.sourcesystem COLLATE Latin1_General_CI_AI  ='ALL'
	and RDU.Journalsource = lk.journalsource
	and lk.accountcode ='9999'
  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource



-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
	   as 'Report_Period',
	   AccountingtreatmentId,
	   '9999  ' AccountCode,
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
	into #Audit_Target_PROWI  
	from 
	(select accountcode,100251 as AccountingtreatmentId, Legalentity,JournalSource,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,GeneralDesc as Sourcesystem,
	sum(amount) amount,sum(otheramount) Otheramount,sum(reportingAmount_3) reportingAmount_3
	 from dbo.SubLedger_v6
where period = @PERIOD3 -- 2020001 
and accountingtreatmentId = 100251
and accountcode in ('23001') -- ('14003','14051')
group by Legalentity,accountcode,JournalSource,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,GeneralDesc
--order by 3,1
--order by 2
	   ) A
   group by AccountingtreatmentId,
		Sourcesystem,
--		AccountCode,
		legalentity, 	
	    l_01, 
	    l_02, 
	    l_03 , 
	    l_06,
	    l_07,
		l_10, 
		JournalSource
order by AccountingtreatmentId,
		Sourcesystem,
		JournalSource,
--		AccountCode,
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
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_PROWI B 
			  on a.Report_period = b.Report_period
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 


			
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the older data from [Audit].[Audit_Sourcetable]   
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_Source_PROWI B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 

	) 
	delete from ctetemp 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Insert	into [Audit].[Audit_Sourcetable]
(Report_Period,AccountingTreatmentId,AccountCode,SourceSystem,Legalentity,L01,L02,L03,L06,L07,L10,JournalSource,Amount,AmountInUSD,LoadDate,EndDate,BatchID)
		Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource , AmtinUSD, OtherAmount,
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, 100 as BatchId 
	  from	#Audit_Source_PROWI  

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_PROWI  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
		where a.enddate = '9999-12-31 00:00:00.000'

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the old data from the current tables
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_Target_PROWI  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Targettable]
(Report_Period,AccountingTreatmentId,AccountCode,Sourcesystem,Legalentity,L01,L02,L03,L06,L07,L10,JournalSource,Amount,ReportingAmount_3,OtherAmount,LoadDate,EndDate,BatchID)
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, 100 as BatchId 
	    from #Audit_Target_PROWI  

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PROWI' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
--DROP TABLE #Audit_SRC_PROLA
--	DROP TABLE #Audit_TRG_PROLA 

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

