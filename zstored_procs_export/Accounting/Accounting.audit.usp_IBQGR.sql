-- Database: Accounting
-- Schema: audit
-- Procedure: usp_IBQGR




CREATE  PROCEDURE [audit].[usp_IBQGR]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_IBQGR]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     05/12/2018    Sekhar Tekumudi     Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_IBQGR', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_IBQGR

IF OBJECT_ID(N'tempdb..#Audit_TRG_IBQGR', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_IBQGR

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
		CAST(Sum(RDU.GrossIBNRChange_Total) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(RDU.GrossIBNRChange_Total_OrigCur) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_IBQGR
   from (    --100037	DRAGON --900037	FIRSTGEN,WEBSURE,GENIUS
			select 
				ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
				,ISNULL( a.L01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
				,ISNULL( a.L02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
				,ISNULL( a.L03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
				,ISNULL( a.L06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
				,ISNULL( a.L07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
				,ISNULL( a.L10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 				
				,'IBQGR' as Journalsource
				,GrossIBNRChange_Total
				,GrossIBNRChange_Total_OrigCur

			from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging a	
		WHERE   PERIOD = @PERIOD3 and (GrossIBNRChange_Total != 0 OR GrossIBNRChange_Total_OrigCur != 0 )

UNION ALL
--100407	TIRS
		  select
				ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
				,ISNULL( a.L01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
				,ISNULL( a.L02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
				,ISNULL( a.L03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
				,ISNULL( a.L06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
				,ISNULL( a.L07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
				,ISNULL( a.L10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 				
		        ,'IBQGR' as Journalsource
		  	   ,CAST(SUM(ISNULL(GrossIBNRChange_Total,0)) AS DECIMAL(15,3)) AS GrossIBNRChange_Total,
				CAST(SUM(ISNULL(GrossIBNRChange_Total_orig,0)) AS DECIMAL(15,3)) AS GrossIBNRChange_Total_OrigCur
			from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI a
			WHERE PolicySource IN('TIRS') 
			  and PERIOD = @PERIOD3
			GROUP BY 
					ISNULL(a.GD1,'') 
					,a.MBU
					,a.L01 
					,a.L02
					,a.L03 
					,a.L06
					,a.L07
					,a.L10
			HAVING (CAST(SUM(ISNULL(GrossIBNRChange_Total,0)) AS DECIMAL(15,3)) <> 0 OR  
					CAST(SUM(ISNULL(GrossIBNRChange_Total_orig,0)) AS DECIMAL(15,3)) <> 0 )

----100341	OPENBOX
--UNION ALL
--select
--				ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
--				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
--				,ISNULL( a.L01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
--				,ISNULL( a.L02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
--				,ISNULL( a.L03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
--				,ISNULL( a.L06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
--				,ISNULL( a.L07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
--				,ISNULL( a.L10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 				
--		  ,'IBQGR' as Journalsource
--		   ,GrossIBNRChange_Total
--		  ,GrossIBNRChange_Total_OrigCur

--from   IBNR.dbo.IBNR_Quarterly_SunGL_Staging a  -- Fact table
----INNER JOIN DM_DataStandard.SunGL.LegalEntityMap legalmap
----	ON   legalmap.EdwLegalEntityCode = LegalEntity       
----	and legalmap.active = 1	
--WHERE PolicySource = 'OPENBOX' 	AND PERIOD = @PERIOD3 AND AssumedDirectFlag = 'D'	AND LloydsFlag = 1
--	AND (GrossIBNRChange_Total != 0 OR GrossIBNRChange_Total_OrigCur !=0)
	
	UNION ALL

--	--100343	OPENBOX
			select
				 ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
				,ISNULL( a.L01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
				,ISNULL( a.L02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
				,ISNULL( a.L03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
				,ISNULL( a.L06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
				,ISNULL( a.L07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
				,ISNULL( a.L10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 				
				,'IBQGR' as Journalsource
				,GrossIBNRChange_Total
				,GrossIBNRChange_Total_orig
			from   IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI a  -- Fact table
			WHERE PolicySource = 'OPENBOX' 	AND PERIOD = @PERIOD3 AND LloydsFlag = 1
				--AND AssumedDirectFlag = 'D'
			 AND (GrossIBNRChange_Total != 0 OR GrossIBNRChange_Total_orig !=0)
) RDU
inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
	and RDU.Journalsource = lk.journalsource
	and lk.journal_desc not like '%Quarterly Gross Direct - OB - IBNR%'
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
	into #Audit_TRG_IBQGR  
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
	   and a.JournalSource = 'IBQGR'  
	   and b.journal_desc not like '%Quarterly Gross Direct - OB - IBNR%'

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
	  and a.JournalSource = 'IBQGR' 
	  and b.journal_desc not like '%Quarterly Gross Direct - OB - IBNR%'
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
	   inner join  #Audit_SRC_IBQGR B 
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
			Select 1 from #Audit_SRC_IBQGR B 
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
	  from	#Audit_SRC_IBQGR  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_IBQGR  B 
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
			Select 1 from #Audit_TRG_IBQGR  B 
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
	    from #Audit_TRG_IBQGR  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'IBQGR' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_IBQGR
	DROP TABLE #Audit_TRG_IBQGR 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch



