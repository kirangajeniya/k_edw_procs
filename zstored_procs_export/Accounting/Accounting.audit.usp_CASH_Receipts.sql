-- Database: Accounting
-- Schema: audit
-- Procedure: usp_CASH_Receipts

CREATE PROCEDURE [audit].[usp_CASH_Receipts]-- '20180501'
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_CASH_Receipts]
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
IF OBJECT_ID(N'tempdb..#Audit_Source_CASH_Receipts', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_CASH_Receipts

IF OBJECT_ID(N'tempdb..#Audit_Target_CASH_Receipts', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_CASH_Receipts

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


					admn.AccountingTreatmentID as AccountingTreatmentID,--cs.V4_LegalEntity,

				Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	

				REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 

																					 as AccountingPeriod,

					V6_AccountCode  										 As AccountCode,

				   Convert(int,(Convert(Varchar(08),ar.Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date

				   ar.Amount	* admn.multiplier							as Amount,

					case when ar.Amount  > 0 

						   then  admn.CreditDebit

						   else admn.ContraCreditDebit

					end															as CreditDebit,

				   'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded

				   1.00															as ConverationRate,		-- same as above,

				   ar.Amount	* admn.multiplier							as OtherAmount,			-- Same calc since there is no multi currency

				   admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table

				   admn.JournalSource									    as JournalSource,			-- From Darwin Gross Earnings Table 

				   TransactionReference		as TransactionReference,		

				   admn.Description												as Description,    	--From Darwin based on SUBID

				   mbu.MBU_CODE /*admn.LegalEntity */												as LegalEntity,		--Derrived from Account Treatment table

				   mbu.L01_ENTITY																as L01,   -- State from policy Darwin Derrived from SUBID

				   ' '																as L02,   -- US Business Type Darwin Derrived from SubID

				   ' '   															as L03,   -- Line of Business Darwin Derrived from Subid

				   ' '																as L04,   -- Stays blank

				   ' '																as L05,   -- Stays blank

				   ' '																as L06,   -- Stays blank

				   ' '																as L07,   -- Stays blank

				   ' '			  													as L08,   -- Branch/office

					' '																as L09,   -- Assumed/Direct

					' '																as L10,   -- ASLOB Code

					'AR'															as GeneralDesc,

				   null																as DueDate, -- We don't need to use this field

				  GETDATE() as getdatee

				  ,Payment_Deposit_Date as Payment_Deposit_Date

				  ,Payment_Entered_Date as Payment_Entered_Date

				  ,ar.Bank_Acct_Name as Bank_Acct_Name

				  --,ar.Bank_Acct_Name as Company

				  ,ar.BankAccountCarrier as Company

				  ,QueryID as QueryID

				  ,Payment_ID	as Payment_ID

				  ,null as column1

				  ,admn.SourceSystem as SourceSystem

				  ,null as column2

				  into #SourceTemp
			  FROM Accounting.dbo.vw_AR_Cash_Receipts_Bank_Acct_Name  ar

			  JOIN (SELECT distinct AT.AccountingTreatmentID, 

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

								cnt.Bank_Acct_Name,

								cnt.Company,

								cus.LegalEntity as legalEntity,

								legal.LegalEntityCode	as SourceLegalEntity,		

								cus.TransactionReference ,

								cus.Description		

						FROM  admin.AccountingTreatmentCustomizations_V6 cus

						inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL

									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  						

						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment

									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID

									and    cnt.LegalEntity = legal.SunGLLegalEntityCode   					   

						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment

									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID

						where  at.SubjectArea     = 'AR'

						   AND at.Treatment = 'AR Receipts'

							AND cnt.Company is null )  admn --  AccountingTreatmentid = 73 

					ON ar.Legalentity = admn.LegalEntity

			  --and ar.LegalEntity = admn.SourceLegalEntity  

				and ar.BankAccountCarrier = admn.SourceLegalEntity             

				and admn.AccountCode = '101XX - 11XXX'

				INNER JOIN [dbo].[CASH_Accounts_Map_V6] cs ON

--				 ar.Bank_Acct_GL_Number = V4_AccountCode   --admn.AccountCode -- Create Cash Account Transactions

				  cs.V4_AccountCode COLLATE DATABASE_DEFAULT=  ar.Bank_Acct_GL_Number   COLLATE DATABASE_DEFAULT

--						AND ISNULL(cs.V4_LegalEntity,'') COLLATE DATABASE_DEFAULT= IIF(cs.V4_LegalEntity IS NOT NULL, ar.Legalentity,'') COLLATE DATABASE_DEFAULT

				JOIN	[dbo].[MBU_LegalEntity_Map_V6] mbu on 

					mbu.[V4_LEGAL_ENTITY] = admn.LegalEntity 


			   Where   ar.Accounting_Period >= '2009-09-30' 

				   and ar.Amount <> 0 

				   and ar.BANK_ACCT_GL_NUMBER not in ('10357', '10363')             

				--and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  

				--		Cast(Datepart(month,ar.Accounting_Period) as char(02))  =   Substring(@Period,6,2)--  Substring(@Period,6,2)

				-- and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) -- Substring(@Period,1,4) 	   --  The Accounting Period being loaded



		UNION ALL

		select 

					admn.AccountingTreatmentID,  

				Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	

				REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 

																					 as AccountingPeriod,

					admn.AccountCode											 As AccountCode,

				   Convert(int,(Convert(Varchar(08),ar.Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date

				   ar.Amount	* admn.multiplier							as Amount,

					case when ar.Amount  > 0 

						   then  admn.CreditDebit

						   else admn.ContraCreditDebit

					end															as CreditDebit,

				   'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded

				   1.00															as ConverationRate,		-- same as above,

				   ar.Amount	* admn.multiplier							as OtherAmount,			-- Same calc since there is no multi currency

				   admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table

				   admn.JournalSource									    as JournalSource,			-- From Darwin Gross Earnings Table 

				   admn.TransactionReference		as TransactionReference,		

				   admn.Description												as Description,    	--From Darwin based on SUBID

				   mbu.MBU_CODE /*admn.LegalEntity */												as LegalEntity,		--Derrived from Account Treatment table

				   mbu.L01_ENTITY																as [L01],   -- State from policy Darwin Derrived from SUBID

				   ' '																as [L02],   -- US Business Type Darwin Derrived from SubID

				   ' '   															as [L03],   -- Line of Business Darwin Derrived from Subid

				   ' '																as [L04],   -- Stays blank

				   ' '																as [L05],   -- Stays blank

				   ' '																as [L06],   -- Stays blank

				   ' '																as [L07],   -- Stays blank

				   ' '			  													as [L08],   -- Branch/office

					' '																as [L09],   -- Assumed/Direct

					' '																as [L10],   -- ASLOB Code

					'AR'															as [GeneralDesc],

				   null																as DueDate, -- We don't need to use this field

				  GETDATE()

				  ,Payment_Deposit_Date

				  ,Payment_Entered_Date

				  ,ar.Bank_Acct_Name

				  --,ar.Bank_Acct_Name as Company

				  ,ar.BankAccountCarrier as Company

				  ,QueryID

				  ,Payment_ID	

				  ,null

				  ,admn.SourceSystem

				  ,null

			  FROM Accounting.dbo.vw_AR_Cash_Receipts_Bank_Acct_Name  ar

			  JOIN (SELECT 
			  --ar.Accounting_Period,
			  
			  AT.AccountingTreatmentID, 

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

								cnt.Bank_Acct_Name,

								cnt.Company,

								cus.LegalEntity as legalEntity,

								legal.LegalEntityCode	as SourceLegalEntity,		

								cus.TransactionReference,

								cus.Description

						FROM  admin.AccountingTreatmentCustomizations_V6 cus

						inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL

									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  						

						Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment

									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID

									and    cnt.LegalEntity = legal.SunGLLegalEntityCode   					   

						inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment

									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID

						where  at.SubjectArea     = 'AR'

						   AND at.Treatment = 'AR Receipts'

						   And cnt.AccountCode = '14001' -- ONLY Create Unapplied Cash Transactions

							AND cnt.Company is null )  admn --  AccountingTreatmentid = 73 

			 ON ar.Legalentity = admn.LegalEntity 

				--and ar.LegalEntity = admn.SourceLegalEntity  

				and ar.BankAccountCarrier = admn.SourceLegalEntity

			JOIN	[dbo].[MBU_LegalEntity_Map_V6] mbu on 

					mbu.[V4_LEGAL_ENTITY] = admn.LegalEntity 



			   Where   ar.Accounting_Period >= '2009-09-30' 

				   and ar.Amount <> 0     

				    and ar.BANK_ACCT_GL_NUMBER not in ('10357', '10363')            

				--and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  

				--		Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2) --  Substring(@Period,6,2)

				-- and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) -- Substring(@Period,1,4) 	   --  The Accounting Period being loaded	


			-- select GeneralDesc,LegalEntity as MBU,L01,L02,	L03,L06,	L07,	L10,JournalSource,Amount,OtherAmount from #SourceTemp where AccountingPeriod=2017001 order by amount desc

			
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
   into #Audit_Source_CASH_Receipts
   from ( 
			 select AccountingtreatmentId,AccountCode,GeneralDesc AS GD1,LegalEntity as MBU,L01,L02,	L03,L06,	L07,	L10,JournalSource,Amount,OtherAmount from #SourceTemp where AccountingPeriod=@PERIOD3 	

		 ) RDU
--inner join Audit.Audit_lookup_table lk on 
--		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
--	and RDU.Journalsource = lk.journalsource
--	WHERE lk.AccountingtreatmentId=100073
  group by  RDU.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
	   as 'Report_Period',
	   AccountingTreatmentId,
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
	into #Audit_Target_CASH_Receipts  
	from 
	(Select A.AccountingTreatmentId,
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
	   and a.AccountingtreatmentId=100073
		
) A
   group by 
   AccountingTreatmentId,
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

		--select * from #Audit_Target_CASHR_Receipts
		--SELECT * FROM #Audit_Target_CASH_PROCC

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_CASH_Receipts B 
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
			Select 1 from #Audit_Source_CASH_Receipts B 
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
	Select	Report_Period, AccountingtreatmentId, LEFT(AccountCode,10), SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource,Amt,AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_CASH_Receipts
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_CASH_Receipts  B 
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
			Select 1 from #Audit_Target_CASH_Receipts  B 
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
	    from #Audit_Target_CASH_Receipts  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'CASH_Receipts' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_CASH_Receipts
	DROP TABLE #Audit_Target_CASH_Receipts

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

