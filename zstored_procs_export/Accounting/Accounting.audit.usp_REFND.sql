-- Database: Accounting
-- Schema: audit
-- Procedure: usp_REFND

CREATE PROCEDURE [audit].[usp_REFND] 
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_REFND]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/04/2019    Sekhar Tekumudi     Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	
	
--DECLARE @PERIOD1 datetime
--SET @PERIOD1='20180701'
IF OBJECT_ID(N'tempdb..#Audit_Source_REFND', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_REFND

IF OBJECT_ID(N'tempdb..#Audit_Target_REFND', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_REFND

IF OBJECT_ID(N'tempdb..#sourcet1', N'U') IS NOT NULL   
DROP TABLE #sourcet1

IF OBJECT_ID(N'tempdb..#sourcet2', N'U') IS NOT NULL   
DROP TABLE #sourcet2

IF OBJECT_ID(N'tempdb..#Source', N'U') IS NOT NULL   
DROP TABLE #Source

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--set @PERIOD1 = '20180801' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  


SELECT 
LEFT (CAST( PAYMENT_DEPOSIT_DATE AS VARCHAR(10)),4) +'0'+ SUBSTRING(CAST( PAYMENT_DEPOSIT_DATE AS VARCHAR(10)), 6,2) period, 

		CASE 
			WHEN bill_payment.payment_amt IS NULL THEN 0 
			ELSE CAST(bill_payment.payment_amt AS DECIMAL(16,2)) 
		END AS Amount,
		acc_v6.V6_AccountCode
		 ,v6.MBU_CODE, v6.L01_ENTITY AS L01	
		
		 		   ,' '																as [L02],   -- US Business Type Darwin Derrived from SubID
				   ' '   															as [L03],   -- Line of Business Darwin Derrived from Subid
				   ' '																as [L04],   -- Stays blank
				   ' '																as [L05],   -- Stays blank
				   ' '																as [L06],   -- Stays blank
				   ' '																as [L07],   -- Stays blank
				   ' '			  													as [L08],   -- Branch/office
					' '																as [L09],   -- Assumed/Direct
					' '																as [L10],   -- ASLOB Code
					'AR'															as [GeneralDesc]

					into #sourcet1
FROM  SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT bill_payment 
JOIN	SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE payment_type
			ON bill_payment.payment_type = payment_type.payment_type_id  
JOIN	SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT bank_account
			ON bill_payment.bank_acct_id = bank_account.bank_acct_id			 
JOIN DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
			ON legal.LegalEntityCode = bank_account.CARRIER
JOIN Accounting.dbo.MBU_LegalEntity_Map_V6 v6 ON legal.SUNGLLegalEntityCode = v6.V4_LEGAL_ENTITY

JOIN [Accounting].[dbo].[CASH_Accounts_Map_V6] acc_v6 ON bank_account.Bank_Acct_GL_Number = acc_v6.V4_AccountCode
		--WHERE LEFT (CAST( PAYMENT_DEPOSIT_DATE AS VARCHAR(10)),4) +'0'+ SUBSTRING(CAST( PAYMENT_DEPOSIT_DATE AS VARCHAR(10)), 6,2) =? -- '2016010'
		AND bill_payment.payment_type =14



		select   
	1 as CartRow, 
	acct.AccountingTreatmentID, 
	cont.AccountCode, 
    cont.SunGardAccountCode,
	cont.CreditDebit, 
	cont.ContraCreditDebit, 
	cont.Multiplier,
	cust.LegalEntity, 
	cust.LegalEntity  as EdwLegalEntityCode,
	upper(cust.SourceSystem) as PolicySource, 
	cust.JournalType, 
	cust.JournalTypeYE, 
	cust.JournalSource, 
	cust.TransactionReference  as TransactionReference,
	cust.Description ATDesc
	into #sourcet2
from 
  admin.AccountingTreatmentCustomizations_V6 cust with(nolock)
 
inner join admin.AccountingTreatment_V6 acct with(nolock)	
on acct.AccountingTreatmentID = cust.AccountingTreatmentID
inner join admin.AccountingTreatmentControl_V6 cont with(nolock)
on cont.AccountingTreatmentID = acct.AccountingTreatmentID
where 
	acct.Treatment = 'Dragon AR-Refund'	-- This makes sure we are running the Premium Booking Accounting Treatment
AND 
    acct.SubjectArea = 'AR'
AND
	cont.Active = 1

	select period,AccountingTreatmentID,AccountCode,SourceSystem,LegalEntity,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount
	into #Source from 
	(
	select period,AccountingTreatmentID,case when right(b.AccountCode,2)='XX' then a.V6_AccountCode else AccountCode end as AccountCode,a.GeneralDesc as SourceSystem,
	MBU_CODE AS LegalEntity,L01,L02,L03,L06,L07,L10,b.JournalSource,Amount*Multiplier as Amount,Amount*Multiplier as OtherAmount
	from #sourcet1 a join #sourcet2 b on a.MBU_CODE=b.LegalEntity
	) a
	

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		RDU.AccountingtreatmentId, 
		RDU.AccountCode, 
		RDU.SourceSystem, 
		RDU.LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'null')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(RDU.Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(RDU.OtherAmount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_Source_REFND
   from ( 
		 
	select AccountingTreatmentID,AccountCode,SourceSystem,LegalEntity,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount
	from #Source where period=@period3
) RDU

  group by RDU.AccountingtreatmentId, RDU.AccountCode, RDU.SourceSystem, RDU.LegalEntity, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
  --SELECT * FROM #Audit_Source_REFND
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
	   as 'Report_Period',
	   AccountingtreatmentId,
	   AccountCode,
	   Sourcesystem,
	   Legalentity, 	
	   l01 as L01, 
	   l02 as L02, 
	   l03 as L03, 
	   l06 as L06,
	   l07 as L07, 	
	   isnull(l10,'null') as L10, 	
	   JournalSource,    
	   cast (sum(amount) as decimal(20,2))  as 'Amount',
	   cast (sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast (sum(Otheramount) as decimal(20,2)) as 'OtherAmount'
	into #Audit_Target_REFND  
	from 
	(Select 
	 a.AccountingtreatmentId,
	   A.accountcode,
	   A.sourcesystem,
	   A.legalentity, 	
	   l01, 
	   l02, 
	   l03, 
	   l06,
	   l07, 	    
	   isnull(l10,'null') as l10, 	    
	   A.JournalSource,
	   isnull(amount,0) as 'Amount'  , 
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	   FROM subledger_AR_V6 a	 
	 where period = @PERIOD3 and a.AccountingtreatmentId=100265		
	   and a.JournalSource = 'REFND'  

) A
   group by AccountingtreatmentId,
		Sourcesystem,
		AccountCode,
		legalentity, 	
	    l01, 
	    l02, 
	    l03 , 
	    l06,
	    l07,
		l10, 
		JournalSource
order by AccountingtreatmentId,
		Sourcesystem,
		JournalSource,
		AccountCode,
		legalentity, 	
	    l01, 
	    l02, 
	    l03, 
	    l06,
	    l07,
		l10
	
		--SELECT * FROM #Audit_Target_CASH_PROCC

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_REFND B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 			
					
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			
 ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_Source_REFND B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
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
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, LEFT(AccountCode,10) as AccountCode ,SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_REFND  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_REFND  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			 where a.enddate = '9999-12-31 00:00:00.000'

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the old data from the current tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_Target_REFND  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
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
	-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_Target_REFND  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'REFND' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_REFND
	DROP TABLE #Audit_Target_REFND
	DROP TABLE #sourcet1
	DROP TABLE #sourcet2
	DROP TABLE #Source
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

