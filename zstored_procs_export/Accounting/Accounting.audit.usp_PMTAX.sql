-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PMTAX



CREATE PROCEDURE [audit].[usp_PMTAX]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PMTAX]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/31/2018    Sekhar Tekumudi     Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_Source_PMTAX', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_PMTAX

IF OBJECT_ID(N'tempdb..#Audit_Target_PMTAX', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_PMTAX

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

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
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
		CAST(Sum(RDU.Transaction_Amount__USD_) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(RDU.Transaction_Amount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_Source_PMTAX
   from ( 

   --100310	OPENBOX
 select a.GD1,a.mbu, a.l01,  a.l02, a.l03, a.l06, a.l07 ,isnull(L10,'null') as L10, 'PMTAX' as Journalsource,Transaction_Amount__USD_,Transaction_Amount
			from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING   a
			inner join EDW_PREPROD.dbo.att_rev_cd_EDW RC on RC.BE_ID = a.REV_CD_OID
			where RC.rev_cd_cd In ('LR1','LR11','LR35') and a.accounting_period_date =@PERIOD1 
			AND a.DIRECT_MSTR_PLCY_OID  LIKE 'L%' AND AcquisitionCost <> 0
		   and (a.Transaction_Amount__USD_ ! = 0 or a.Transaction_Amount != 0)
		   
		   UNION ALL

		   --100003	DRAGON

		  select TDS.GD1,TDS.mbu, TDS.l01,  TDS.l02, TDS.l03, TDS.l06, TDS.l07 ,isnull(TDS.L10,'null') as L10, 'PMTAX' as Journalsource,
		  cast(round(sum(TDS.PREMIUMUSD * sctr.TaxRate),2) as money) as Transaction_Amount__USD_
		  ,cast(round(sum(TDS.PREMIUM * sctr.TaxRate),2) as money) as Transaction_Amount 
		             
  from	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS  with (nolock)--CHECKd
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' 
		INNER JOIN EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' 
		INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' 
		INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE='12/31/9999' AND ATT_PLCY.POLICY_SOURCE='DRAGON'
		INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on ORGCUR.BE_ID = TDS.ORIG_ORIG_CURR_OID AND ORGCUR.END_DATE ='12/31/9999'
		INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MTA on MTA.BE_ID = TDS.TRANSACTION_ASLOB_OID AND MTA.END_DATE ='12/31/9999'
		INNER JOIN DM_DataStandard.SunGL.LegalEntityMap legal ON legal.EDWLegalEntityCode = TRX_INSURER.TRANSACTION_INSURER_CODE Collate Latin1_General_CI_AI
		INNER JOIN [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
								on STG_TRAN.DARWIN_TRX_ID = RTRIM(TDS.TRANS_REF2) Collate Latin1_General_CI_AI		
								AND Convert(Varchar(50),REPLACE(SubString(TDS.TRANSACTION_REFERENCE,1,Len(TDS.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(TDS.TRANS_REF2),'')) = REPLACE(STG_TRAN.COVERAGE,'&','') Collate Latin1_General_CI_AI
		LEFT OUTER JOIN Accounting.admin.StateCarrierTaxRate sctr on -- Get State Tax Rate
			   sctr.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
			   sctr.EDWLegalEntityCode = TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
			   sctr.EntryDate = (select max(z.EntryDate) from Accounting.admin.StateCarrierTaxRate z
								 where z.statecode = MAP_POLICY.RISK_LOC_ST_CD collate database_default and
									   z.EDWLegalEntityCode = TRX_INSURER.TRANSACTION_INSURER_CODE collate database_default and
									   convert(varchar(4),year(z.EntryDate)) + '/' + case when month(z.EntryDate) < 10 then '0' else '' end + convert(varchar(2),month(z.EntryDate)) <= replace(TIME_ACCOUNT_PERIOD.MONTH_CODE,'M','/'))

	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = ATT_PLCY.PLCY_NBR Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB LOB on LOB.BE_ID = TDS.TRANSACTION_LOB_OID	
 WHERE replace(TIME_ACCOUNT_PERIOD.MONTH_CODE,'M','0') =  @PERIOD3   
  And LegalEntityCode NOT IN ('DCS','DPR','DCI','DCT')
  and TDS.PREMIUMUSD <> 0
  And ATT_PLCY.POLICY_SOURCE ='DRAGON'
  and (TRX_INSURER.TRANSACTION_INSURER_CODE = 'GAIC' or (TRX_INSURER.TRANSACTION_INSURER_CODE <> 'GAIC' and MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'))
  GROUP BY
		TIME_ACCOUNT_PERIOD.MONTH_CODE
		,TDS.FINPRODGROUP
,CASE When MAP_POLICY.RISK_LOC_ST_CD = 'FL' Then MAP_POLICY.RISK_LOC_ST_CD
Else ''
END
        --,ATT_PLCY.US_BUSINESS_TYPE
        ,ORGCUR.ORIG_CURR_CD
        ,ATT_PLCY.POLICY_SOURCE
        ,TRX_INSURER.TRANSACTION_INSURER_CODE
        --,MAP_POLICY.PLCY_PROD_DEPT_CD
        ,TDS.TXN_PROD_DEPT_CD
        ,MAP_TRX_BRCH.TXN_BRCH_CD
        ,MAP_POLICY.ASSMD_DIRECT_NAME
        ,MTA.TRANSACTION_ASLOB_CODE
        ,TRX_INSURER.TRANSACTION_INSURER_CODE
        ,MBU
        ,STG_TRAN.POLICY_EFF_DATE
,STG_TRAN.BUSINESSTYPECODE
,isNULL(ATT_PLCY.AwwFlag,'N')
,ATT_PLCY.MasterAffiliateFlag
,APAE.AFFILIATE_GL_T1CODE
,APAE.AFFILIATE_BRANCH_CD
,Convert(Varchar(15),CASE When MAP_POLICY.RISK_LOC_ST_CD = 'FL' Then MAP_POLICY.RISK_LOC_ST_CD
	                          WHEN MAP_POLICY.RISK_LOC_CTRY_NAME = 'CANADA' THEN MAP_POLICY.RISK_LOC_ST_CD
							 Else ''
							END) ,
	             MAP_POLICY.RISK_LOC_CTRY_NAME ,TDS.TRANSACTIONICP,LOB.TRANSACTION_LINE_OF_BUSIN,
				 TDS.L01,
	             TDS.L02,
	             TDS.L03,
	             TDS.L04,
	             TDS.L05,
	             TDS.L06,
	             TDS.L07,
	             TDS.L08,
	             TDS.L09,
	             TDS.L10,
	             TDS.GD1
HAVING cast(round(sum(TDS.PREMIUMUSD * sctr.TaxRate),2) as money) <> 0
 

) RDU
inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	and lk.journal_desc not like '%RI -%'
  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
  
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
	into #Audit_Target_PMTAX  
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
	   --isnull(amount,0) as 'Amount'  , 
	   case when legalentity in ( 'AHC' , 'ASC', 'AUC', 'AOZ') then ReportingAmount_3 
					 else Amount end as 'Amount',
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	  from at.subledger_sign a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'PMTAX'  
	and B.journal_desc not like '%RI -%'

union all	 
	
	Select A.AccountingtreatmentId,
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
	   --isnull(amount,0) as 'Amount'  , 
	   case when legalentity in ( 'AHC' , 'ASC', 'AUC', 'AOZ') then ReportingAmount_3 
					 else Amount end as 'Amount',
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	   
	 from subledger_v6_sign   a
	INNER JOIN 	Audit.Audit_lookup_table B 
	   ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
	  AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	  AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	 
	  and a.JournalSource = 'PMTAX' 
	and B.journal_desc not like '%RI -%'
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
		--select * from #Audit_Target_PMTAX
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_PMTAX B 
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
			Select 1 from #Audit_Source_PMTAX B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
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
	  from	#Audit_Source_PMTAX  
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_PMTAX  B 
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
			Select 1 from #Audit_Target_PMTAX  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period				
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
		
	-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_Target_PMTAX  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PMTAX' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_PMTAX
	DROP TABLE #Audit_Target_PMTAX 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

