-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PMTAX_FetTax


CREATE PROCEDURE [audit].[usp_PMTAX_FetTax]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PMTAX_FetTax]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     01/02/2019    Sekhar Tekumudi     Initial Version
	**     03/20/2019    Sekhar Tekumudi     Make this AT Indivdiual

*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_Source_PMTAX_NONRI', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_PMTAX_RI

IF OBJECT_ID(N'tempdb..#Audit_Target_PMTAX_NONRI', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_PMTAX_RI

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
   into #Audit_Source_PMTAX_NONRI
   from ( 
   --900520	FIRSTGEN--GENIUS--STEADFAST
 select RDU.GD1,RDU.mbu, RDU.l01,RDU.l02, RDU.l03, RDU.l06, RDU.l07 ,isnull(L10,'null') as L10, 'PMTAX' as Journalsource,Transaction_Amount__USD_,TRANSACTION_AMOUNT
 from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDU
							Inner Join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
								on MPD.BE_ID = RDU.DIRECT_MSTR_PLCY_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TRX_BRCH AB
								on	AB.BE_ID = RDU.TXN_BRCH_OID
							Left outer join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
									on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
									on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MTA
								on MTA.BE_ID = RDU.TRANSACTION_ASLOB_OID

							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
								ON	MPD.PLCY_NBR = AP.PLCY_NBR
			
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_ADJ_ACC
									on MT_ADJ_ACC.BE_ID = RDU.ACCOUNTING_PERIOD_MONTH__
Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB
								on LOB.BE_ID = RDU.TRANSACTION_LOB_OID
			
	Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		on BTM.BusinessTypeCode = RDU.BUSINESSTYPECODE Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
									Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
								on LE_Map.LegalEntityCode = ATI.TRANSACTION_INSURER_CODE Collate Latin1_General_CI_AI
								And LE_Map.BranchCode = Case
							When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag IN ('A','S') Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
							Else AB.TXN_BRCH_CD
						End
						Collate Latin1_General_CI_AI
	Left outer join EDW_PREPROD.dbo.LOOKUP_COMMISSION_ICP icp
	on icp.insurercode =  ATI.TRANSACTION_INSURER_CODE  Collate Latin1_General_CI_AI
	and UPPER(icp.BusinessType) = UPPER(MPD.ASSMD_DIRECT_NAME) Collate Latin1_General_CI_AI
	and MPD.INCEPT__1 between icp.startdate and icp.enddate	
  inner join EDW_PREPROD.dbo.MAP_REVENUE_CODE RC
  on RC.BE_ID = RDU.REV_CD_OID
 --INNER JOIN at.UTF_Get_AT_Meta(900520, @SrcSystem) AM
   -- ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU	Where rdu.TRANSACTION_AMOUNT <> 0
  --AND mpd.policy_source = @SrcSystem
    where AB.END_DATE='12/31/9999'
          and ATI.END_DATE='12/31/9999'
          And LOB.END_DATE = '9999-12-31'
		 AND rdu.TRANSACTION_AMOUNT <> 0
and (RC.REV_CD_GROUPING_CD =1 or RC.rev_cd_cd ='TAX')
and RC.rev_cd_cd not  in ('FET', 'GBD', 'GCM', 'GSD', 'PRG','LIO', 'MGT','MDD', 'MDN','Not classified at this level')  
and RC.End_Date ='9999-12-31 00:00:00.000'
AND rdu.ACCOUNTING_PERIOD_DATE = @Period1
) RDU
inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	--and lk.journal_desc not like '%RI -%'
	 AND lk.AccountingtreatmentId=900520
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
	into #Audit_Target_PMTAX_NONRI  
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
	and b.AccountingtreatmentId=900520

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
	and b.AccountingtreatmentId=900520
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
	   inner join  #Audit_Source_PMTAX_NONRI B 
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
			Select 1 from #Audit_Source_PMTAX_NONRI B 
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
	  from	#Audit_Source_PMTAX_NONRI  
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_PMTAX_NONRI  B 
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
			Select 1 from #Audit_Target_PMTAX_NONRI  B 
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
	    from #Audit_Target_PMTAX_NONRI  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PMTAX_FetTax' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_PMTAX_NONRI
	DROP TABLE #Audit_Target_PMTAX_NONRI 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

