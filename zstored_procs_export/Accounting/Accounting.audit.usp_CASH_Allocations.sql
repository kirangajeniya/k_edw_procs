-- Database: Accounting
-- Schema: audit
-- Procedure: usp_CASH_Allocations

CREATE PROCEDURE [audit].[usp_CASH_Allocations] --'20170701'
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_CASH_Allocations]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     04/03/2019    Sekhar Tekumudi     Initial Version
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

IF OBJECT_ID(N'tempdb..#Audit_Source_CASHA', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_CASHA

IF OBJECT_ID(N'tempdb..#Audit_Target_CASHA', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_CASHA

IF OBJECT_ID(N'tempdb..#tsending1', N'U') IS NOT NULL   
DROP TABLE #tsending1

IF OBJECT_ID(N'tempdb..#tsending2', N'U') IS NOT NULL  
DROP TABLE #tsending2


IF OBJECT_ID(N'tempdb..#SourceSending', N'U') IS NOT NULL   
DROP TABLE #SourceSending

IF OBJECT_ID(N'tempdb..#trecieving1', N'U') IS NOT NULL   
DROP TABLE #trecieving1

IF OBJECT_ID(N'tempdb..#trecieving2', N'U') IS NOT NULL   
DROP TABLE #trecieving2


IF OBJECT_ID(N'tempdb..#SourceReceiving', N'U') IS NOT NULL   
DROP TABLE #SourceReceiving

IF OBJECT_ID(N'tempdb..#SourceTemp', N'U') IS NOT NULL   
DROP TABLE #SourceTemp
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
Convert(Varchar(7),Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' + REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)))  as AccountingPeriod,
Convert(int,(Convert(Varchar(08),Payment_Applied_Date,112))	)		as TransactionDate,  --convert today to an int date
ar.Amount as Amount,
'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
				1.00															as ConverationRate,		-- same as above,
				ar.Amount as OtherAmount,
				Convert(Varchar(08),ar.Payment_Deposit_Date,112)							as TransactionReference,		
				FinProdGrpCd												as Description,    	--From Darwin based on SUBID
				   null																as DueDate, -- We don't need to use this field
				  GETDATE() as DateAdded
				  ,Convert(DateTime,Payment_Deposit_Date) Payment_Deposit_Date
				  ,Convert(DateTime,Payment_Entered_Date) Payment_Entered_Date
				  ,QueryID
				  ,Payment_ID	
				  ,Convert(DateTime,Payment_Applied_Date) Payment_Applied_Date
				  ,ar.BankAccountCarrier
				  ,ar.Company 
				  ,null as Policy_Number,SourceLegalEntity,Bank_Acct_Name,LegalEntity,MBU_CODE,L01_ENTITY
				  into  #tsending1
			  FROM Accounting.dbo.vw_AR_Allocation_Bank_Acct_Name ar
                inner join dbo.MBU_LegalEntity_Map_V6 b on 
			     b.V4_LEGAL_ENTITY = AR.LegalEntity
				 Where   ar.Accounting_Period >= '2009-09-30' 
			   and ar.BankAccountCarrier <> ar.Company
			   and ar.Amount <> 0

SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cnt.LegalEntity as legalEntity,
								cnt.Bank_Acct_Name as Bank_Acct_Name,
								cnt.Company as Company,
								legal.LegalEntityCode	as SourceLegalEntity
,cus.Description  Des		
,cus.TransactionReference TransRef	
into #tsending2	
						FROM  admin.AccountingTreatmentCustomizations_V6 cus
						inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.SUNGLLegalEntityCode      		   
						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
						where  at.SubjectArea     = 'AR'
						   AND at.Treatment = 'AR Allocations'
						  and cnt.Company is not null

						 -- select * from #tsending1
						  --select * from #tsending2
						  

select a.AccountingPeriod, b.AccountingtreatmentId,b.AccountCode,'AR' as GD1, a.MBU_CODE as LegalEntity,a.L01_ENTITY AS L01,''as l02,'' as l03,'' as l06,'' as l07,'' as l10,b.JournalSource,SourceSystem,Amount*Multiplier as Amount,OtherAmount*Multiplier as OtherAmount
into #SourceSending
from #tsending1 a join #tsending2 b on a.LegalEntity=b.legalEntity and a.Bank_Acct_Name=b.Bank_Acct_Name and a.Company=b.Company and a.SourceLegalEntity=b.SourceLegalEntity



select 
Convert(Varchar(7),Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	
REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)))  as AccountingPeriod,
Convert(int,(Convert(Varchar(08),Payment_Applied_Date,112))	)		as TransactionDate,  --convert today to an int date
ar.Amount 							as Amount,
					'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
				   1.00															as ConverationRate,		-- same as above,
				   ar.Amount as OtherAmount,			-- Same calc since there is no multi currency
				   Convert(Varchar(08),ar.Payment_Deposit_Date,112)							as TransactionReference,		
				   FinProdGrpCd												as Description,    	--From Darwin based on SUBID
				   null																as DueDate, -- We don't need to use this field
				  GETDATE() as dateadded
				  ,Convert(DateTime,Payment_Deposit_Date) as Payment_Deposit_Date
				  ,Convert(DateTime,Payment_Entered_Date) as Payment_Entered_Date
				  ,QueryID
				  ,Payment_ID	
				  ,Convert(Datetime,Payment_Applied_Date) Payment_Applied_Date
				  ,ar.BankAccountCarrier
				  ,ar.Company 
				  ,null as Policy_Number,SourceLegalEntity,Bank_Acct_Name,LegalEntity,MBU_CODE,L01_ENTITY
into #trecieving1
			  FROM Accounting.dbo.vw_AR_Allocation_Carrier ar
                                                    inner join dbo.MBU_LegalEntity_Map_V6 b on 
			     b.V4_LEGAL_ENTITY = AR.LegalEntity
			 Where   ar.Accounting_Period >= '2009-09-30'  
			   and ar.BankAccountCarrier <> ar.Company
			   and ar.Amount <> 0          

SELECT AT.AccountingTreatmentID, 
										cnt.AccountCode, 
										cnt.Multiplier, 
										cnt.CreditDebit, 
										cnt.ContraCreditDebit,
										'USD' AS CONVERSIONCODE, 
										1.00 AS CONVERSIONRATE, 
										cus.JournalType, 
										cus.JournalTypeYE, 
										cus.JournalSource, 
										cus.SourceSystem,
										cnt.SunGardAccountCode,
										cnt.LegalEntity as legalEntity,
										cnt.Bank_Acct_name   as Bank_Acct_Name,
										cnt.Company               as Company,
										legal.LegalEntityCode	as SourceLegalEntity,
                                        cus.Description as Des  
                                        ,cus.TransactionReference TransRef																															   
										into #trecieving2		
								FROM  admin.AccountingTreatmentCustomizations_V6 cus
								inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
											ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
								Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
											on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
											and    cnt.LegalEntity = legal.SUNGLLegalEntityCode   
								inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
											on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'AR'
								   AND at.Treatment = 'AR Allocations'
								   and cnt.Company is not null

								   

select a.AccountingPeriod, b.AccountingtreatmentId,b.AccountCode,'AR' as GD1, a.MBU_CODE as LegalEntity,a.L01_ENTITY AS L01,''as l02,'' as l03,'' as l06,'' as l07,'' as l10,b.JournalSource,SourceSystem,Amount*Multiplier as Amount,OtherAmount*Multiplier as OtherAmount
into #SourceReceiving
from #trecieving1 a join #trecieving2 b on a.LegalEntity=b.legalEntity and a.Bank_Acct_Name=b.Bank_Acct_Name and a.Company=b.Company and a.SourceLegalEntity=b.SourceLegalEntity


select 
AccountingPeriod,AccountingtreatmentId,AccountCode,GD1,LegalEntity,L01,l02,l03,l06,l07,l10,JournalSource,SourceSystem,Amount,OtherAmount
into  #SourceTemp from 
(
select AccountingPeriod,AccountingtreatmentId,AccountCode,GD1,LegalEntity,L01,l02,l03,l06,l07,l10,JournalSource,SourceSystem,Amount,OtherAmount from #SourceSending

union all 

select AccountingPeriod,AccountingtreatmentId,AccountCode,GD1,LegalEntity,L01,l02,l03,l06,l07,l10,JournalSource,SourceSystem,Amount,OtherAmount from #SourceReceiving

) a 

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
   into #Audit_Source_CASHA
   from ( 
			 select AccountingtreatmentId,AccountCode,GD1 AS GD1,LegalEntity as MBU,L01,L02,	L03,L06,	L07,L10,JournalSource,Amount,OtherAmount from #SourceTemp where AccountingPeriod=@PERIOD3 
			) RDU
group by  RDU.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
--SELECT * FROM #Audit_Source_CASHA 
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
	into #Audit_Target_CASHA  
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
	  from dbo.SubLedger_AR_V6 a	
	 where period = @PERIOD3	
	   and a.AccountingtreatmentId=100074		
) A
   group by 
   AccountingtreatmentId,
   accountcode,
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
order by 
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
	   inner join  #Audit_Source_CASHA B 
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
			Select 1 from #Audit_Source_CASHA B 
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
	  Insert into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode ,SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_CASHA  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	    Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_CASHA  B 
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
			Select 1 from #Audit_Target_CASHA  B 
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
	    from #Audit_Target_CASHA  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'CASHA' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_CASHA
	DROP TABLE #Audit_Target_CASHA
	DROP TABLE #tsending1
	DROP TABLE #tsending2
	DROP TABLE #SourceSending
	DROP TABLE #trecieving1
	DROP TABLE #trecieving2
	DROP TABLE #SourceReceiving
	DROP TABLE #SourceTemp
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

