-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PROIQ


CREATE PROCEDURE [audit].[usp_PROIQ] 
@period1 datetime
as
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PROIQ]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger IBNR Quarterly Ceded for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/10/2018    Rajesh K Ramasamy    Initial Version
	**     04/12/2018    Sekhar Tekumudi      Changed PolicySource as GD1

*****************************************************************************************************************************/

BEGIN TRY  
	Set NoCount ON
Declare @ErrorMessage varchar(2000)
	   ,@ErrorSeverity int 
	   ,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_PROIQ', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_PROIQ

IF OBJECT_ID(N'tempdb..#Audit_TRG_PROIQ', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_PROIQ


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--set @PERIOD1 = '20180901' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  To extract the RI Premium from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select  Substring(convert(varchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),4,2) as  'Report_Period',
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
		CAST(Sum(RDU.Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(RDU.OrigAmount) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_PROIQ
   from ( 
		 SELECT Period, 
					PolicySource as GD1, 					
					--GD1,  /*Made Changes Here*/ 
					MBU, 
					AssumedDirectFlag, 
					ISNULL(L01,'') L01,
					ISNULL(L02,'') L02,
					ISNULL(L03,'') L03,
					ISNULL(L04,'') L04,
					ISNULL(L05,'') L05,
					ISNULL(L06,'') L06,
					ISNULL(L07,'') L07,
					ISNULL(L08,'') L08,
					ISNULL(L09,'') L09,
					ISNULL(L10,'') L10,
					CEDEDIBNRCHANGE_TOTAL as Amount,
					CEDEDIBNRCHANGE_TOTAL_ORIGCUR as OrigAmount, 
					'PROIQ' as JournalSource,
					'D' as stype			
			from   IBNR.dbo.IBNR_Quarterly_SunGL_Staging
			WHERE  PERIOD = @period3 
			 AND (CededIBNRChange_Total <> 0 OR CededIBNRChange_Total_ORIGCUR <> 0)

			 union all 
			SELECT  Period 
					,isnull(GD1,'') GD1 
					,MBU
					,AssumedDirectFlag
					,isnull(L01,'') L01
					,isnull(L02,'') L02,
					isnull(L03,'') L03,
					isnull(L04,'') L04,
					isnull(L05,'') L05,
					isnull(L06,'') L06,
					isnull(L07,'') L07,
					isnull(L08,'') L08,
					isnull(L09,'') L09,
					isnull(L10,'') L10,
					CededIBNRChange_Total AS Amount,
					CededIBNRChange_Total_OrigCur as OtherAmount,
					'PROIQ' as JournalSource,
					'O' as stype
			FROM IBNR.dbo.IBNR_Quarterly_SunGL_Staging	 nolock -- Fact table
			INNER JOIN DM_DataStandard.SunGL.LegalEntityMap legalmap
				ON   legalmap.EdwLegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
				and legalmap.active = 1	
			WHERE PolicySource = 'OPENBOX' 
				AND PERIOD =@period3 --'2018009'
				AND AssumedDirectFlag = 'D'
				AND LloydsFlag = 1
				AND (CededIBNRChange_Total <> 0 OR CededIBNRChange_Total_OrigCur <>0)
				
			 ) RDU
		inner join Audit.Audit_lookup_table lk on 
				rdu.GD1 COLLATE SQL_Latin1_General_CP1_CI_AS  = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS  
			and rdu.Journalsource COLLATE Latin1_General_CI_AI  = lk.journalsource COLLATE Latin1_General_CI_AI 			
			and journal_desc like case when stype = 'D' then '%Quarterly Ceded - IBNR%'
									when stype = 'O' then '%Quarterly Ceded Direct - OB - IBNR%' end 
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
	into #Audit_TRG_PROIQ  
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
	   and a.JournalSource = 'PROIQ'  
	     and b.journal_desc like case when A.AccountingTreatmentID  = '100342' then  '%Quarterly Ceded Direct - OB - IBNR%'
									else '%Quarterly Ceded - IBNR%' end 
	   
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
	 where period =  @PERIOD3	 
	  and a.JournalSource = 'PROIQ' 
	   and b.journal_desc like case when A.AccountingTreatmentID  = '100342' then  '%Quarterly Ceded Direct - OB - IBNR%'
									else '%Quarterly Ceded - IBNR%' end 
	    		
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
	   inner join  #Audit_SRC_PROIQ B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 
						
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the older data from [Audit].[Audit_Sourcetable]   
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
					
 ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_PROIQ B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) delete from ctetemp 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_PROIQ  
	  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_PROIQ  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
		where a.enddate = '9999-12-31 00:00:00.000'
	
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the old data from the current tables
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select * from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_PROIQ  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) delete from ctetemp 
		
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_TRG_PROIQ  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the batchid details to the BATCH_Table
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PROIQ' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_PROIQ
	DROP TABLE #Audit_TRG_PROIQ 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	   	   
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

