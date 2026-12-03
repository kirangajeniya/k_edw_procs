-- Database: Accounting
-- Schema: audit
-- Procedure: usp_MSCWO_RI


CREATE PROCEDURE [audit].[usp_MSCWO_RI]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_MSCWO_RI]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Miscellaneous Write off RI Amount for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/29/2018    Sekhar Tekumudi      Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_MSCWO_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_MSCWO_RI

IF OBJECT_ID(N'tempdb..#Audit_TRG_MSCWO_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_MSCWO_RI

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
		Case when RDU.Journalsource = 'MSCWO' then 'MSCWORI' else RDU.Journalsource end as Journalsource, 
		CAST(Sum(writeoff_amt_USD) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(writeoff_amt) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_MSCWO_RI
   from ( 
   --100432
		  select	A.GD1,A.mbu, A.l01,  A.l02, A.l03, A.l06, A.l07 ,isnull(L10,'null') as L10, 'MSCWO' as Journalsource, writeoff_amt_USD,writeoff_amt 
			from	EDW_PREPROD.dbo.V_AT_TIRS_Write_Off A 
			WHERE	Period=@PERIOD3 AND gd1 like 'TIRS%'

UNION ALL

	--100318
	select	RDU.GD1,RDU.mbu, RDU.L01,  RDU.L02, RDU.L03, RDU.L06, RDU.L07 ,isnull(L10,'null') as L10, 'MSCWO' as Journalsource,
					(RS.OTHR_EXPNS_USD * -1) as  writeoff_amt_USD,(RS.OTHR_EXPNS * -1)   AS writeoff_amt 
	from	EDW_PREPROD.dbo.MAP_CONTRACT MC
			Left Outer Join EDW_PREPROD.dbo.ATT_CNTRCT_SEC SEC
				On SEC.BE_ID = MC.CNTRCT_SEC
			Inner Join EDW_PREPROD.WHSUSR.RS_RI_Acct RS
				On rs.CONTRACT_OID = mc.BE_ID  
			Left Outer Join EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR ORIGCUR 
				On ORIGCUR.BE_ID = RS.TIRS_ORIG_TIRS_ORIG_CURR_
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
				on MT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
			Left Outer Join  SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS
				ON MC.DIV_NAME collate SQL_Latin1_General_CP1_CI_AS=CLASS.ProductGroupName
				AND MC.DEPT_NAME collate SQL_Latin1_General_CP1_CI_AS = CLASS.ProductDepartmentName
				AND MC.SUB_DEPT_NAME collate SQL_Latin1_General_CP1_CI_AS = CLASS.SectionName
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU on MT.BE_ID = RDU.ACCOUNTING_DAY__OID

	Where 
			MC.PLCY_SRC='OPENBOX' And 
			MC.END_DATE='12/31/9999' And
			SEC.END_DATE ='12/31/9999' 
			And MT.K2PERIOD_OF_TIME >= @PERIOD1  And MT.K2PERIOD_OF_TIME < dateadd(M,1,@PERIOD1)
			And Convert(DateTime,MC.INCEPT_DT) < dateadd(M,1,@PERIOD1)
		--And Convert(DateTime,MC.INCEPT_DT) < @PERIOD1
			And RS.REV_CD In  ('LR31','LR41','LR25','LR39','LR27','LR20','LR18','LR2','LR24','LR29','LR3','LR30','LR40','LR32','LR33','LR34','LR38','LR4','LR5','LR6','LR9')	
			And RS.OTHR_EXPNS <> 0

union all 
--100319
	select RDU.GD1,RDU.mbu, RDU.L01,  RDU.L02, RDU.L03, RDU.L06, RDU.L07 ,isnull(L10,'null') as L10, 'MSCWO' as Journalsource,
		  (RS.OTHR_EXPNS_USD * -1) as  writeoff_amt_USD,(RS.OTHR_EXPNS * -1)   AS writeoff_amt from 
		 EDW_PREPROD.dbo.MAP_CONTRACT MC
			Left Outer Join EDW_PREPROD.dbo.ATT_CNTRCT_SEC SEC
				On  SEC.BE_ID = MC.CNTRCT_SEC
			Inner Join EDW_PREPROD.WHSUSR.RS_RI_Acct RS
				On rs.CONTRACT_OID = mc.BE_ID  
			Left Outer Join EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR ORIGCUR 
				On ORIGCUR.BE_ID = RS.TIRS_ORIG_TIRS_ORIG_CURR_
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT
				on MT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
			Left Outer Join  SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS
				 ON  MC.DIV_NAME collate SQL_Latin1_General_CP1_CI_AS=CLASS.ProductGroupName
				AND MC.DEPT_NAME collate SQL_Latin1_General_CP1_CI_AS = CLASS.ProductDepartmentName
				AND MC.SUB_DEPT_NAME collate SQL_Latin1_General_CP1_CI_AS = CLASS.SectionName
	Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU on MT.BE_ID = RDU.ACCOUNTING_DAY__OID

	Where 
	MC.PLCY_SRC='OPENBOX' And 
	MC.END_DATE='12/31/9999' And
	SEC.END_DATE ='12/31/9999' 
	And MT.K2PERIOD_OF_TIME >= @PERIOD1  And MT.K2PERIOD_OF_TIME < dateadd(M,1,@PERIOD1)
	And Convert(DateTime,MC.INCEPT_DT) < dateadd(M,1,@PERIOD1)
	And Convert(DateTime,MC.INCEPT_DT) < @PERIOD1
	And RS.REV_CD In  ('LR13')
	And RS.OTHR_EXPNS <> 0
		   	    
) RDU
inner join Audit.Audit_lookup_table lk on 
RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
and RDU.Journalsource = lk.journalsource
	and lk.journal_desc like '%RI -%'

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
	   Case when Journalsource = 'MSCWO' then 'MSCWORI' else Journalsource end as Journalsource,     
	   cast (sum(amount) as decimal(20,2))  as 'Amount',
	   cast (sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast (sum(Otheramount) as decimal(20,2)) as 'OtherAmount'
	into #Audit_TRG_MSCWO_RI  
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
	   
	from at.subledger_sign a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'MSCWO' 
	and b.journal_desc like '%RI -%'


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
	   isnull(amount,0) as 'Amount'  , 
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	   
	 from subledger_v6_sign   a
	INNER JOIN 	Audit.Audit_lookup_table B 
	   ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
	  AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	  AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	 
	  and a.JournalSource = 'MSCWO' 
	and b.journal_desc like '%RI -%'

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
	   inner join  #Audit_SRC_MSCWO_RI B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 
						
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		
  ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_MSCWO_RI B 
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
	  from	#Audit_SRC_MSCWO_RI  
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	   Insert into [Audit].[Audit_Targettable_archive]
		Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_MSCWO_RI  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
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
			Select 1 from #Audit_TRG_MSCWO_RI  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
		
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_TRG_MSCWO_RI  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'MSCWO' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_MSCWO_RI
	DROP TABLE #Audit_TRG_MSCWO_RI 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

