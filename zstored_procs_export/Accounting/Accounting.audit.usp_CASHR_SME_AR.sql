-- Database: Accounting
-- Schema: audit
-- Procedure: usp_CASHR_SME_AR

CREATE PROCEDURE [audit].[usp_CASHR_SME_AR]-- '20180501'
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_CASHR_SME_AR]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     05/03/2019    Sekhar Tekumudi     Initial Version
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

IF OBJECT_ID(N'tempdb..#DFT2Source1', N'U') IS NOT NULL   
DROP TABLE #DFT2Source1

IF OBJECT_ID(N'tempdb..#DFT2Source2', N'U') IS NOT NULL   
DROP TABLE #DFT2Source2


IF OBJECT_ID(N'tempdb..#DFT2Together', N'U') IS NOT NULL   
DROP TABLE #DFT2Together 

IF OBJECT_ID(N'tempdb..#TwoDFTTogether', N'U') IS NOT NULL   
DROP TABLE #TwoDFTTogether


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



select '11' as queryid ,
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
		,Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), 
		DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02))) as AccountingPeriod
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
		,Convert(Decimal(15,3),0) OtherAmount,case when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London GBP') THEN 'CITIBANK LONDON PREMIUM GBP (12917777)'
									when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London USD') THEN 'CITIBANK LONDON PREMIUM USD (12917793)'
									when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London EUR') THEN 'CITIBANK LONDON PREMIUM EUR (12917599)'
									else  Convert(Varchar(50),BankAc.BANK_ACCT_NAME) 
									END   BANK_ACCT_NAME,Convert(Varchar(50),BankAc.BANK_ACCT_NAME) BankNM, MBU_CODE,L01_ENTITY,
		 SUM(Cast(NET_DUE_AMT as Decimal(16,2))/fx1.ExChangeRate)     as Value3,
		 SUM(Cast(NET_DUE_AMT as Decimal(16,2))/fx2.ExChangeRate)     as Value4,
		 rptcurr.RPT_CURR_CODE_1,rptcurr.RPT_CURR_CODE_2,
         fx1.ExChangeRate ExRateValue3 , fx2.ExChangeRate ExRateValue4 
		 into #DFT1Source1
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
			on BankAc.BANK_ACCT_ID = bill_payment.BANK_ACCT_ID Join dbo.MBU_LegalEntity_Map_V6 b on b.V4_LEGAL_ENTITY = legal.SunGLLegalEntityCode
		LEFT OUTER JOIN (select distinct RPT1.MBU,RPT1.RPT_CURR_CODE_1,RPT2.RPT_CURR_CODE_2
			 from  DM_DataStandard.dbo.DirectL1Mapping  RPT1
			 Left  Join DM_DataStandard.dbo.DirectL1Mapping  RPT2 ON
			 RPT1.MBU =RPT2.MBU and 
			 RPT2.RPT_CURR_CODE_2 != ''
		where 	 RPT1.RPT_CURR_CODE_1 != '' ) rptcurr ON
		rptcurr.MBU Collate Latin1_General_CI_AI  = MBU_CODE

		LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx1 
		ON fx1.ISOCode   Collate Latin1_General_CI_AI = rptcurr.RPT_CURR_CODE_1 
			 and replace(fx1.JoinMonth, '/' ,'0')   Collate Latin1_General_CI_AI  =   Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  
			 + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) 
			 +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02)))

		LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx2 
		ON fx2.ISOCode   Collate Latin1_General_CI_AI = rptcurr.RPT_CURR_CODE_2 
			 and replace(fx2.JoinMonth, '/' ,'0')   Collate Latin1_General_CI_AI  =   Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  
			 + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) 
			 +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02)))

Where 
	bill_payment.payment_type between 1 and 4
	And legal.SUNGLLegalEntityCode ='AWL'

	Group BY 
			bill_payment.PAYMENT_ID,
			Customer_Bill_Item.DEPARTMENT_CODE,
			Customer_Bill_Item.BUSINESSUNITCODE,
			Customer_Bill_Item.BUSINESS_TYPE,
			legal.SUNGLLegalEntityCode,
			PAYMENT_DEPOSIT_DATE,
			WRITE_OFF,
			write_off_date
			,Payment_Applied.bill_item_id	
			,Payment_Type_Desc
			,bill_payment.CURRENCY_ISO_CODE
			,CURRENCY_ISO_CODE_SETTLEMENT
			,BankAc.BANK_ACCT_NAME
,Customer_Bill_Item.POLICY_NUMBER,MBU_CODE,L01_ENTITY,
rptcurr.RPT_CURR_CODE_1,rptcurr.RPT_CURR_CODE_2,fx1.ExChangeRate,fx2.ExChangeRate
Order by Convert(nvarchar(10),legal.SUNGLLegalEntityCode),Convert(nvarchar(50),BankAc.BANK_ACCT_NAME)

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
								cus.LegalEntity as legalEntity,
								cus.TransactionReference as TransactionReference,
                                                                                                                                cnt.AccountDescription,
                                                                                                                                cus.Description		
						INTO #DFT1Source2
						FROM  admin.AccountingTreatmentCustomizations_V6 cus
						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID					   
						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
						where  at.SubjectArea     = 'AR'
						   AND at.Treatment = 'SME AR'
							AND cnt.Company is null
And cnt.AccountDescription != 'FOREIGN EXCHANGE GAIN/LOSS - REALIZED'
And cnt.AccountDescription != '**WRITEOFF**'
Order by Convert(Nvarchar(10),cus.LegalEntity)

------------------
 SELECT AccountingTreatmentid,A.AccountingPeriod,B.AccountCode,'AR' as GD1,MBU_CODE As MBU,L01_ENTITY as L01,'' as L02,'' as L03,'' as L06,'' as L07,'' as L10,JournalSource,
 case when AccountDescription='BANK_ACCT_NAME' then [PAYMENT_AMT(USD)] * Multiplier else ([PAYMENT_AMT(USD)] + FX_AMOUNT) * Multiplier end as Amount,
 case when AccountDescription='BANK_ACCT_NAME' then PAYMENT_AMT_ORIGINAL * Multiplier else PAYMENT_AMT_ORIGINAL * Multiplier end as OtherAmount
 into #DFT1Together
FROM #DFT1Source1 A JOIN  #DFT1Source2 B ON A.LegalEntity=B.LegalEntity

-----------------Second DFT----------------------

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
	    ,Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02))) as AccountingPeriod
		,SUM(Cast(NET_DUE_AMOUNT_ORIGINAL as Decimal(16,4))) NET_DUE_AMOUNT_ORIGINAL
		,SUM(Cast(NET_DUE_AMT as Decimal(16,2))) [NET_DUE_AMT(USD)]
		,Convert(Varchar(3),bill_payment.CURRENCY_ISO_CODE) CURRENCY_ISO_CODE
--		,SUM(Cast(PAYMENT_AMT_ORIGINAL as Decimal(16,4))) PAYMENT_AMT_ORIGINAL
		,Convert(Varchar(3),isNull(CURRENCY_ISO_CODE_SETTLEMENT,bill_payment.CURRENCY_ISO_CODE)) CURRENCY_ISO_CODE_SETTLEMENT
		--,SUM(Cast(PAYMENT_AMT as Decimal(16,2))) [PAYMENT_AMT(USD)]
,SUM(Cast(Payment_Applied.PAYMENT_APPLIED_AMT as Decimal(16,2))) [PAYMENT_AMT(USD)]
		,SUM(Cast(Payment_Applied.PAYMENT_APPLIED_AMT_ORIGINAL as Decimal(16,4))) PAYMENT_AMT_ORIGINAL
		,SUM(Cast(Payment_Applied.FX_AMOUNT as Decimal(16,2))) FX_AMOUNT
		,SUM(Cast(bill_payment.TOTAL_FX_AMOUNT as Decimal(16,2))) TOTAL_FX_AMOUNT
		, ' '																as [ANAL_T0],   
		  ' '																as [ANAL_T1],   
		  ' '   															as [ANAL_T2],   
		  ' '																as [ANAL_T3],   
		  ' '																as [ANAL_T4],   
		  ' '																as [ANAL_T5],   
		  ' '																as [ANAL_T6],   
		  ' '			  													as [ANAL_T7],   
		  ' '																as [ANAL_T8],   
		  ' '																as [ANAL_T9]   
		,Convert(Decimal(15,3),0) OtherAmount,case when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London GBP') THEN 'CITIBANK LONDON PREMIUM GBP (12917777)'
									when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London USD') THEN 'CITIBANK LONDON PREMIUM USD (12917793)'
									when Convert(Varchar(50),BankAc.BANK_ACCT_NAME) in ('Citibank London EUR') THEN 'CITIBANK LONDON PREMIUM EUR (12917599)'
									else  Convert(Varchar(50),BankAc.BANK_ACCT_NAME) 
 
												 END   BANK_ACCT_NAME,Convert(Varchar(50),BankAc.BANK_ACCT_NAME) BankNM,MBU_CODE,L01_ENTITY ,rptcurr.RPT_CURR_CODE_1,rptcurr.RPT_CURR_CODE_2,
                                      fx1.ExChangeRate ExRateValue3 ,  fx2.ExChangeRate ExRateValue4 

into #DFT2Source1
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
                                Join dbo.MBU_LegalEntity_Map_V6 b on 
                                               b.V4_LEGAL_ENTITY = legal.SunGLLegalEntityCode
		LEFT OUTER JOIN (select distinct RPT1.MBU,RPT1.RPT_CURR_CODE_1,RPT2.RPT_CURR_CODE_2
			 from  DM_DataStandard.dbo.DirectL1Mapping  RPT1
			 Left  Join DM_DataStandard.dbo.DirectL1Mapping  RPT2 ON
			 RPT1.MBU =RPT2.MBU and 
			 RPT2.RPT_CURR_CODE_2 != ''
		where 	 RPT1.RPT_CURR_CODE_1 != '' ) rptcurr ON
		rptcurr.MBU Collate Latin1_General_CI_AI  = MBU_CODE

		LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx1 
		ON fx1.ISOCode   Collate Latin1_General_CI_AI = rptcurr.RPT_CURR_CODE_1 
			 and replace(fx1.JoinMonth, '/' ,'0')   Collate Latin1_General_CI_AI  =   Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  
			 + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) 
			 +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02)))

		LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx2 
		ON fx2.ISOCode   Collate Latin1_General_CI_AI = rptcurr.RPT_CURR_CODE_2 
			 and replace(fx2.JoinMonth, '/' ,'0')   Collate Latin1_General_CI_AI  =   Convert(Varchar(7),Cast(Datepart(year,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as Char(04))  
			 + '0' + REPLICATE('0',2 - LEN(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))))) 
			 +  Cast(Datepart(month,DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE))) as char(02)))

Where 
	bill_payment.payment_type between 1 and 4
--And Convert(Varchar(11),bill_payment.Payment_ID) = '235683'
And legal.SUNGLLegalEntityCode ='AWL'
	Group BY 
			bill_payment.PAYMENT_ID,
			Customer_Bill_Item.DEPARTMENT_CODE,
			Customer_Bill_Item.BUSINESSUNITCODE,
			Customer_Bill_Item.BUSINESS_TYPE,
			legal.SUNGLLegalEntityCode,
			PAYMENT_DEPOSIT_DATE,
			WRITE_OFF,
			write_off_date
			,Payment_Applied.bill_item_id	
			,Payment_Type_Desc
			,bill_payment.CURRENCY_ISO_CODE
			,CURRENCY_ISO_CODE_SETTLEMENT
			,BankAc.BANK_ACCT_NAME
,Customer_Bill_Item.POLICY_NUMBER,MBU_CODE,L01_ENTITY,
rptcurr.RPT_CURR_CODE_1,rptcurr.RPT_CURR_CODE_2,fx1.ExChangeRate,fx2.ExChangeRate
HAVING SUM(Cast(Payment_Applied.FX_AMOUNT as Decimal(16,2)))  <> 0
Order by Convert(nvarchar(10),legal.SUNGLLegalEntityCode),Convert(nvarchar(50),BankAc.BANK_ACCT_NAME)

----
SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								--'USD' AS CONVERSIONCODE, 
								--1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								'FOREX' JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cnt.Bank_Acct_Name,
								cnt.Company,
								cus.LegalEntity as legalEntity,
									cus.TransactionReference as TransactionReference,
                                                                                                                                cus.Description	
						into #DFT2Source2
						FROM  admin.AccountingTreatmentCustomizations_V6 cus
						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
						where  at.SubjectArea     = 'AR'
						   AND at.Treatment = 'SME AR'
							AND cnt.Company is null
And cnt.AccountDescription = 'FOREIGN EXCHANGE GAIN/LOSS - REALIZED'



 SELECT AccountingTreatmentid,A.AccountingPeriod,B.AccountCode,'AR' as GD1,MBU_CODE As MBU,L01_ENTITY as L01,'' as L02,'' as L03,'' as L06,'' as L07,'' as L10,JournalSource,
 FX_AMOUNT * Multiplier as Amount, OtherAmount into #DFT2Together
FROM #DFT2Source1 A JOIN  #DFT2Source2 B ON A.LegalEntity=B.LegalEntity

--SELECT TOP 10 * FROM #DFT1Source1
--SELECT TOP 10 * FROM #DFT1Source2

select AccountingTreatmentid,A.AccountingPeriod,AccountCode,'AR' as GD1,MBU As MBU,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount into 
#TwoDFTTogether from 
(
select AccountingTreatmentid,AccountingPeriod,AccountCode,'AR' as GD1, MBU,L01,'' as L02,'' as L03,'' as L06,'' as L07,'' as L10,JournalSource,Amount,OtherAmount from #DFT1Together 
union all 
select AccountingTreatmentid,AccountingPeriod,AccountCode,'AR' as GD1, MBU,L01,'' as L02,'' as L03,'' as L06,'' as L07,'' as L10,JournalSource,Amount,OtherAmount from #DFT2Together 
)
a


-- SELECT AccountingTreatmentid,A.AccountingPeriod,B.AccountCode,'AR' as GD1,MBU_CODE As MBU,L01_ENTITY as L01,'' as L02,'' as L03,'' as L06,'' as L07,'' as L10,JournalSource,
-- FX_AMOUNT * Multiplier as Amount, OtherAmount into #DFT2Together
--FROM #DFT2Source1 A JOIN  #DFT2Source2 B ON A.LegalEntity=B.LegalEntity




--select * from #TwoDFTTogether 

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		RDU.AccountingtreatmentId, 
		RDU.AccountCode, 
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'null')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(OtherAmount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_Source_CASHR
   from ( 
  	    
		select AccountingTreatmentid,AccountCode,GD1,MBU,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount FROM 	#TwoDFTTogether where AccountingPeriod=@PERIOD3 
) RDU

  group by RDU.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  

  --SELECT * FROM #Audit_Source_CASHR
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
	  and a.AccountingtreatmentId=100253 AND a.JournalSource in ('CASHR','FOREX')
		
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
DROP TABLE #DFT2Source1
DROP TABLE #DFT2Source2
DROP TABLE #DFT2Together 
DROP TABLE #TwoDFTTogether
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

