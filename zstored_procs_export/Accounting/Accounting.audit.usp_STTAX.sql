-- Database: Accounting
-- Schema: audit
-- Procedure: usp_STTAX

CREATE PROCEDURE [audit].[usp_STTAX] 
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_STTAX]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/15/2019    Sekhar Tekumudi     Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_Source_STTAX', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_STTAX

IF OBJECT_ID(N'tempdb..#Audit_Target_STTAX', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_STTAX

IF OBJECT_ID(N'tempdb..#temp1', N'U') IS NOT NULL   
DROP TABLE #temp1

IF OBJECT_ID(N'tempdb..#temp2', N'U') IS NOT NULL   
DROP TABLE #temp2


IF OBJECT_ID(N'tempdb..#DFT1', N'U') IS NOT NULL   
DROP TABLE #DFT1

IF OBJECT_ID(N'tempdb..#DFT2', N'U') IS NOT NULL   
DROP TABLE #DFT2


IF OBJECT_ID(N'tempdb..#DFTogether', N'U') IS NOT NULL   
DROP TABLE #DFTogether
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

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Source query:  To extract the RI Premium from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select 
 
Convert(VARCHAR(4),Year(accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(accounting_period_date)),2)  AS Accounting_Period,
	SUM(earn.TRANSACTION_AMOUNT__USD_) as Amount, 
	SUM(earn.TRANSACTION_AMOUNT) OtherAmount, 
	MBU
	 
	,             isNULL(earn.L01,'') L01,
	             isNULL(earn.L02,'') L02,
	             isNULL(earn.L03,'') L03,
	             isNULL(earn.L04,'') L04,
	             isNULL(earn.L05,'') L05,
	             isNULL(earn.L06,'') L06,
	             isNULL(earn.L07,'') L07,
	             isNULL(earn.L08,'') L08,
	             isNULL(earn.L09,'') L09,
	             isNULL(earn.L10,'') L10,
 	             isNULL(earn.GD1,'') GD1,
				 MBU as Company,
                                cast(round(sum(earn.TRANSACTION_AMOUNT * earn.RPTCURR1),2 ) as money)   as REPCURR1,
                                cast(round(sum(earn.TRANSACTION_AMOUNT * earn.RPTCURR2),2 ) as money)   as RPTCURR2,
	POLICY_ACCOUNT_STATE	as PolicyState

								INTO #DFT1
from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  earn with(nolock)
inner join [EDW_PREPROD].[dbo].[ATT_REV_CD] rev on earn.REV_CD_OID = rev.be_id
	INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON 
			earn.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID
	INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON 
			MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE='12/31/9999' AND ATT_PLCY.POLICY_SOURCE='DRAGON'
	INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON 
			earn.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' 
	INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI ON
		earn.TRANSACTION_INSURER_OID =ATI.BE_ID AND ATI.END_DATE = '12/31/9999' 
	INNER JOIN	DM_DataStandard.SunGL.LegalEntityMap legal	 				-- Map Legal Entity Codes between EDW & SunGL
		ON  legal.EDWLegalEntityCode = ATI.TRANSACTION_INSURER_CODE collate database_default --TransactionInsurerCode 
--			AND LegalEntityCode IN ('DCS','DPR','DCI','DCT') 
	INNER JOIN [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
		on STG_TRAN.DARWIN_TRX_ID = RTRIM(earn.TRANS_REF2) Collate Latin1_General_CI_AI		
		AND Convert(Varchar(50),REPLACE(SubString(earn.TRANSACTION_REFERENCE,1,Len(earn.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(earn.TRANS_REF2),'')) = REPLACE(STG_TRAN.COVERAGE,'&','') Collate Latin1_General_CI_AI
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on 
				ORGCUR.BE_ID = earn.ORIG_ORIG_CURR_OID AND ORGCUR.END_DATE ='12/31/9999'
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MTA on 
				MTA.BE_ID = earn.TRANSACTION_ASLOB_OID AND MTA.END_DATE ='12/31/9999'
	LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP COM 
		on UPPER(legal.EDWLegalEntityCode) = COM.InsurerCode collate database_default
					   and Convert(Varchar(20),MAP_POLICY.ASSMD_DIRECT_NAME) = COM.businesstype collate database_default
		and STG_TRAN.POLICY_EFF_DATE  BETWEEN COM.StartDate AND COM.EndDate 
	LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP fet 
		on UPPER(legal.EDWLegalEntityCode) = fet.InsurerCode collate database_default
					and Convert(Varchar(20),MAP_POLICY.ASSMD_DIRECT_NAME) = fet.businesstype collate database_default
					and STG_TRAN.POLICY_EFF_DATE  BETWEEN fet.StartDate AND fet.EndDate  
	LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
			on APAE.PLCY_NBR = ATT_PLCY.PLCY_NBR Collate Latin1_General_CI_AI
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB LOB 
		on LOB.BE_ID = earn.TRANSACTION_LOB_OID
	LEFT JOIN DM_DataStandard.AR.LegalEntityMapSunGL legal1
	on STG_TRAN.CARRIER_ABBREV = legal1.LegalEntityCode

where Convert(VARCHAR(4),Year(accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(accounting_period_date)),2) =  @PERIOD3
	AND rev.REV_CD_CD = 'TAX'
  and DIRECT_MSTR_PLCY_OID like 'D%'
AND earn.GD1 = 'DRAGON'
AND  legal1.LegalEntityCode !='AWL'  
GROUP BY Convert(VARCHAR(4),Year(accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(accounting_period_date)),2)  ,
	earn.FinProdGroup ,
	Convert(Varchar(10),Case
	When isNULL(ATT_PLCY.AwwFlag,'N') = 'Y' And ATT_PLCY.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
	ELSE Convert(Varchar(10),MAP_TRX_BRCH.TXN_BRCH_CD) 
	END)  , 
	Convert(Varchar(10),rtrim(ltrim(UPPER(MTA.TRANSACTION_ASLOB_CODE))))   , 
	POLICY_ACCOUNT_STATE, 
	Case 
				when STG_TRAN.BUSINESSTYPECODE = 'B' then 'Brokerage'
				when STG_TRAN.BUSINESSTYPECODE = 'S' then 'Specialty'
			    else null 
		End  ,
CASE STG_TRAN.AssumedBusiness WHEN 'Y' THEN 'A' ELSE 'D' END  , 
	CASE WHEN AWLOBCODE = 'P1' THEN EDWLOBCODE
     ELSE AWLOBCODE
	 END ,
	STG_TRAN.ORIGINAL_CURRENCY_CODE ,		 
	isNULL(ATT_PLCY.AwwFlag,'N') 	
	 --CAST (earn.ActuarialLOB AS VARCHAR(25)) ActuarialLOB , 
   ,MAP_POLICY.RISK_LOC_CTRY_NAME   
 
	,MBU,
	             isNULL(earn.L01,'') ,
	             isNULL(earn.L02,'') ,
	             isNULL(earn.L03,'') ,
	             isNULL(earn.L04,'') ,
	             isNULL(earn.L05,'') ,
	             isNULL(earn.L06,'') ,
	             isNULL(earn.L07,'') ,
	             isNULL(earn.L08,'') ,
	             isNULL(earn.L09,'') ,
	             isNULL(earn.L10,'') ,
 	             isNULL(earn.GD1,'')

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
	cus.LegalEntity	,
	cus.TransactionReference,
	cus.Description
	into #DFT2
from  admin.AccountingTreatment_V6 at 
INNER JOIN  admin.AccountingTreatmentControl_V6 cnt						  
on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
INNER JOIN admin.AccountingTreatmentCustomizations_V6 cus				
on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID		
where  at.SubjectArea     = 'Premium'
AND cus.SourceSystem = 'DRAGON'		
AND at.Treatment = 'State Tax' 
ORDER BY LegalEntity

SELECT Accounting_Period ,AccountingTreatmentID,AccountCode,GD1,MBU,L01,L02,L03,L06,L07,L10,JournalSource,CASE WHEN PolicyState='KY' THEN Amount * Multiplier * -1 ELSE  Amount * Multiplier * 1 END AS Amount,
CASE WHEN PolicyState='KY' THEN OtherAmount * Multiplier * -1 ELSE  OtherAmount * Multiplier * 1 END AS OtherAmount,
CASE WHEN PolicyState='KY' THEN REPCURR1 * Multiplier * -1 ELSE  REPCURR1 * Multiplier * 1 END AS ReportingAmount3
INTO #DFTOGETHER FROM #DFT1 A JOIN #DFT2 B ON A.Company Collate Latin1_General_CI_AI =B.LegalEntity Collate Latin1_General_CI_AI

--select * from #DFTOGETHER where Accounting_Period=@PERIOD3

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		RDU.AccountingTreatmentID, 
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
		Sum(Amount) as AmtinUSD, 
		Sum(OtherAmount) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_Source_STTAX
   from ( 
		 SELECT  AccountingTreatmentID,AccountCode,GD1,MBU,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount from #DFTOGETHER where Accounting_Period=@PERIOD3
) RDU
  group by RDU.AccountingTreatmentID, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource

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
	into #Audit_Target_STTAX  
	from 
	(Select A.AccountingtreatmentId,
	   A.accountcode,
	   A.sourcesystem,
	   A.legalentity, 	
	   l_01, 
	   l_02, 
	   l_03, 
	   l_06,
	   l_07, 	    
	   isnull(l_10,'null') as l_10, 	    
	   A.JournalSource,
	   isnull(amount,0) as 'Amount'  , 
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	   
	from dbo.Subledger_v6 a
	 --INNER JOIN Audit.Audit_lookup_table B 
	 -- ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 --AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 --AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'STTAX' AND A.AccountingtreatmentId=100027
	
) A
   group by AccountingtreatmentId,
		Sourcesystem,
		AccountCode,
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
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_STTAX B 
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
			Select 1 from #Audit_Source_STTAX B 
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
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_STTAX  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_STTAX  B 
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
			Select 1 from #Audit_Target_STTAX  B 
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
	    from #Audit_Target_STTAX  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'STTAX' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_STTAX
	DROP TABLE #Audit_Target_STTAX 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

