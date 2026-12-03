-- Database: Accounting
-- Schema: audit
-- Procedure: usp_CASHR_CANADA_AR

CREATE PROCEDURE [audit].[usp_CASHR_CANADA_AR] 
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_CASHR_CANADA_AR]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/06/2019    Sekhar Tekumudi     Initial Version
	**     04/08/2019    Sekhar Tekumudi     Made code Changes for Grouping of Account Codes into one

*****************************************************************************************************************************/

BEGIN TRY  
 set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_Source_CASHR', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_CASHR

IF OBJECT_ID(N'tempdb..#Audit_Target_CASHR', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_CASHR

IF OBJECT_ID(N'tempdb..#DFT1Source1', N'U') IS NOT NULL   
DROP TABLE #DFT1Source1

IF OBJECT_ID(N'tempdb..#DFT1Source2', N'U') IS NOT NULL   
DROP TABLE #DFT1Source2


IF OBJECT_ID(N'tempdb..#DFT1Together', N'U') IS NOT NULL   
DROP TABLE #DFT1Together  
  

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


select 
		'11' as queryid ,
		Convert(Varchar(11),bill_payment.Payment_ID) Payment_ID,
		 Payment_Deposit_Date, 
		Convert(int,(Convert(Varchar(08),Payment_Deposit_Date,112))	)		as TransactionDate,  
		Convert(int,(Convert(Varchar(08),Payment_Deposit_Date,112))	)		as TransactionReference, 
		Convert(Varchar(40),Payment_Type_Desc)			as Payment_Type 
		,legal.SUNGLLegalEntityCode	as	LegalEntity
		,Cast(' ' as varchar(15))         as Line_Of_Business, 	
		Cast(Customer_Bill_Item.POLICY_NUMBER as varchar(15))			as PLCY_NBR,
		Cast(' ' as varchar(15))			as BranchCD,
		Cast(' ' as varchar(15))			as ASLOB,
		Cast(' ' as varchar(15))			as PolicyState,
		Cast(' ' as varchar(15))			as BusinessType,  
	    Cast(' ' as Varchar(15))         as AssumedDirect
		,Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_APPLIED_DATE)), DATEADD(m,1,PAYMENT_APPLIED_DATE))) as Char(04))  + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_APPLIED_DATE)), DATEADD(m,1,PAYMENT_APPLIED_DATE))))) +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_APPLIED_DATE)), DATEADD(m,1,PAYMENT_APPLIED_DATE))) as char(02))) as AccountingPeriod
		,SUM(Cast(NET_DUE_AMOUNT_ORIGINAL as Decimal(16,4))) NET_DUE_AMOUNT_ORIGINAL
		,SUM(Cast(NET_DUE_AMT as Decimal(16,2))) [NET_DUE_AMT(USD)]
		,Convert(Varchar(3),bill_payment.CURRENCY_ISO_CODE) CURRENCY_ISO_CODE
		,SUM(Cast(bill_payment.PAYMENT_AMT_ORIGINAL as Decimal(16,4))) bill_payment_PAYMENT_AMT_ORIGINAL
		,SUM(Cast(bill_payment.PAYMENT_AMT_SETTLEMENT as Decimal(16,4))) bill_payment_PAYMENT_AMT_SETTLEMENT
		,Convert(Varchar(3),isNull(CURRENCY_ISO_CODE_SETTLEMENT,bill_payment.CURRENCY_ISO_CODE)) CURRENCY_ISO_CODE_SETTLEMENT
--		,SUM(Cast(PAYMENT_AMT as Decimal(16,2))) [PAYMENT_AMT(USD)]
,SUM(Cast(Payment_Applied.PAYMENT_APPLIED_AMT as Decimal(16,2))) [PAYMENT_AMT(USD)]
		,SUM(Cast(Payment_Applied.PAYMENT_APPLIED_AMT_ORIGINAL as Decimal(16,4))) PAYMENT_AMT_ORIGINAL
		,SUM(Cast(Payment_Applied.FX_AMOUNT as Decimal(16,4))) FX_AMOUNT
		,SUM(Cast(bill_payment.TOTAL_FX_AMOUNT as Decimal(16,4))) TOTAL_FX_AMOUNT
		,mbu.L01_ENTITY as L_01
                                      ,mbu.MBU_CODE  MBU 
		, ' '																as L_02,   
		   ' '   															as L_03,   
		   ' '																as L_04,   
		   ' '																as L_05,  
		   ' '																as L_06,   
		   ' '																as L_07,   
		   ' '			  													as L_08,   
		   ' '																as L_09,   
		   ' '																as L_10
		,Convert(Decimal(15,3),0) OtherAmount,Convert(Varchar(50),BankAc.BANK_ACCT_NAME) BANK_ACCT_NAME_Orig,
		case when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Bank of Montreal Concentration Account CAD') THEN 'BMO CANADA CONCENTRATION CAD (1939-375)'
									when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Bank of Montreal Concentration Account USD') THEN 'BMO CANADA CONCENTRATION USD (4711-244)'
									else  Convert(Varchar(50),BankAc.BANK_ACCT_NAME) 
												 END   BANK_ACCT_NAME
	INTO #DFT1Source1
	From  
	SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT bill_payment 
		join SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE payment_type
			on bill_payment.payment_type = payment_type.payment_type_id  
		Join SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED	Payment_Applied
			on Payment_Applied.PAYMENT_ID = bill_payment.PAYMENT_ID		
		Join SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM Customer_Bill_Item
			on Customer_Bill_Item.BILL_ITEM_ID = Payment_Applied.BILL_ITEM_ID				
		join DM_DataStandard.AR.LegalEntityMapSunGL legal              
			ON legal.LegalEntityCode = Customer_Bill_Item.CARRIER
		Join SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT BankAc
			on BankAc.BANK_ACCT_ID = bill_payment.BANK_ACCT_ID		
		left outer Join dbo.MBU_LegalEntity_Map_V6 mbu on 
			     mbu.V4_LEGAL_ENTITY = legal.LegalEntityCode
Where 
	bill_payment.payment_type between 1 and 4
	And legal.SUNGLLegalEntityCode ='DNA'
                  and bankac.BANK_ACCT_GL_NUMBER in ('10357','10358','10359','10360','10361','10362','10363')

And 
(
	(Customer_Bill_Item.CURRENCY_ISO_CODE ='CAD' AND bill_payment.CURRENCY_ISO_CODE = 'CAD')
	OR
	(Customer_Bill_Item.CURRENCY_ISO_CODE ='USD' AND bill_payment. CURRENCY_ISO_CODE IN( 'USD','CAD'))
)
		
	Group BY 
			bill_payment.PAYMENT_ID,
			Customer_Bill_Item.DEPARTMENT_CODE,
			Customer_Bill_Item.BUSINESSUNITCODE,
			Customer_Bill_Item.BUSINESS_TYPE,
			legal.SUNGLLegalEntityCode,
			mbu.MBU_CODE ,
			PAYMENT_DEPOSIT_DATE,PAYMENT_APPLIED_DATE,
			WRITE_OFF,
			write_off_date
			,Payment_Applied.bill_item_id	
			,Payment_Type_Desc
			,bill_payment.CURRENCY_ISO_CODE
			,CURRENCY_ISO_CODE_SETTLEMENT
			,BankAc.BANK_ACCT_NAME
,Customer_Bill_Item.POLICY_NUMBER
,L01_ENTITY
Order by Convert(nvarchar(10),mbu.MBU_CODE),Convert(nvarchar(50),BankAc.BANK_ACCT_NAME)

SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								--'USD' AS CONVERSIONCODE, 
								--1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cnt.Bank_Acct_Name,
								cnt.Company,
								cus.LegalEntity as legalEntity
,cnt.AccountDescription	
,cus.Description	as ATDesc
,cus.TransactionReference	as TransRef

INTO  #DFT1Source2 
						FROM  admin.AccountingTreatmentCustomizations_V6 cus
						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID					   
						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
						where  at.SubjectArea     = 'AR'
						   AND at.Treatment = 'CANADA AR'
							AND cnt.Company is null
And cnt.AccountDescription != 'FOREIGN EXCHANGE GAIN/LOSS - REALIZED'
And cnt.AccountDescription != '**WRITEOFF**'
Order by Convert(Nvarchar(10),cus.LegalEntity)


SELECT AccountingPeriod,AccountingTreatmentID,AccountCode,
case when  CURRENCY_ISO_CODE IN( 'USD','CAD') then 'AR' ELSE SourceSystem END AS GD1,
case when  CURRENCY_ISO_CODE IN( 'USD','CAD')  then 'UDN' ELSE MBU END AS MBU,
case when  CURRENCY_ISO_CODE IN( 'USD','CAD') then 'DNC' ELSE L_01 END AS L_01,
L_02,L_03,L_06,L_07,L_10,JournalSource,
case when CURRENCY_ISO_CODE IN( 'USD','CAD') then [PAYMENT_AMT(USD)] * Multiplier ELSE 0.0 END AS Amount,
-- [PAYMENT_AMT(USD)] * Multiplier AS Amount,
case when  CURRENCY_ISO_CODE IN( 'USD','CAD') then PAYMENT_AMT_ORIGINAL * Multiplier ELSE OtherAmount END AS OtherAmount
 into #DFT1Together from
#DFT1Source1 a join  #DFT1Source2 b on a.LegalEntity=b.legalEntity

--SELECT  * FROM #DFT1Together
--SELECT TOP 10 * FROM #DFT1Source1 
--SELECT TOP 10 * FROM #DFT1Source2 



Select DISTINCT Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		RDU.AccountingtreatmentId, 
		CASE WHEN RDU.AccountCode IN(10202,10206) THEN '10202' ELSE RDU.AccountCode END AS AccountCode ,
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l_01,  
		RDU.l_02, 
		RDU.l_03, 
		RDU.l_06, 
		RDU.l_07 , 
		isnull(RDU.l_10,'null')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(OtherAmount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_Source_CASHR
   from ( 
  	    
		select AccountingTreatmentid,AccountCode,GD1,MBU,L_01,L_02,L_03,L_06,L_07,L_10,JournalSource,Amount,OtherAmount FROM 	#DFT1Together where AccountingPeriod=@PERIOD3 
) RDU
  inner join Audit.Audit_lookup_table lk on 
				rdu.GD1 COLLATE SQL_Latin1_General_CP1_CI_AS  = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS  
			and rdu.Journalsource COLLATE Latin1_General_CI_AI  = lk.journalsource COLLATE Latin1_General_CI_AI
			and rdu.AccountCode COLLATE Latin1_General_CI_AI  = lk.AccountCode COLLATE Latin1_General_CI_AI 		 	
	
   --group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
   WHERE LK.JournalSource='CASHR'
group by RDU.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l_01,  RDU.l_02, RDU.l_03, RDU.l_06, RDU.l_07 , L_10, RDU.Journalsource

  --SELECT * FROM #Audit_Source_CASHR
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
	   as 'Report_Period',
	   AccountingtreatmentId,
	   CASE WHEN AccountCode IN(10202,10206) THEN '10202' ELSE AccountCode END AS AccountCode , 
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
	into #Audit_Target_CASHR  
	from 
	(Select A.AccountingtreatmentId,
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
	  from dbo.SubLedger_AR_V6 a where period = @PERIOD3 
	  AND a.JournalSource in ('CASHR')
		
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
	    l03 , 
	    l06,
	    l07,
		l10
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_CASHR B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
 ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_Source_CASHR B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.l01 = b.l_01 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l02 = b.l_02 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l03 = b.l_03 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l06 = b.l_06 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l07 = b.l_07 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l10 = b.l10 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.enddate = '9999-12-31 00:00:00.000') 

	) 
	delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, LEFT(AccountCode,10) as AccountCode ,SourceSystem, LegalEntity, l_01, l_02, l_03, l_06, l_07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_CASHR 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_CASHR  B 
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
			Select 1 from #Audit_Target_CASHR  B 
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
	    from #Audit_Target_CASHR 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'CASHR' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DROP TABLE #Audit_Source_CASHR
DROP TABLE #Audit_Target_CASHR
DROP TABLE #DFT1Source1
DROP TABLE #DFT1Source2
DROP TABLE #DFT1Together

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

