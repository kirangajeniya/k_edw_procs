-- Database: Accounting
-- Schema: audit
-- Procedure: usp_Premium_RI


CREATE PROCEDURE [audit].[usp_Premium_RI]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:    [audit].[usp_Premium_RI] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger aggregated Premium RI for all source systems  
	** This query gets the Aggregated Premium Fees on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/09/2018    Rajesh K Ramasamy     Initial Version
	**     04/05/2019   Sekhar Tekumudi        Made Code Changes not to qualify 900451 because it is already there in another SP

*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON

	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

 
IF OBJECT_ID(N'tempdb..#Audit_SRC_PREM_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_PREM_RI

IF OBJECT_ID(N'tempdb..#Audit_TRG_PREM_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_PREM_RI

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int

--set @PERIOD1 = '20180801' ; 
Set @PERIOD2 = Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
Set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  To extract the RI Premium from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 
 Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
 		lk.AccountingtreatmentId, 
		lk.AccountCode, 
		a.GD1 as SourceSystem, 
		a.mbu as LegalEntity, 
		a.l01,  
		a.l02, 
		a.l03, 
		a.l06, 
		a.l07, 
		isnull(a.l10,'') as l10, 
		case when a.journalsource = 'PREM' then 'PREMRI' else a.journalsource end as Journalsource, 
		round(Sum(a.PREMIUM),2) as Amt , 
		round(Sum(a.PREMIUMUSD),2) as AmtinUSD,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 

   into #Audit_SRC_PREM_RI

   from ( 
   		  SELECT   [L01]
				  ,[L02]
				  ,[L03]
				  ,[L06]
				  ,[L07]
				  ,[L10]
				  ,[MBU]
				  ,[GD1]
				  ,[RPTCURR1_CD]
				  ,[RPTCURR2_CD]
				  ,[RPTCURR1]
				  ,[RPTCURR2]
				  ,[WP_OC] as 'PREMIUM'
				  ,[WP_USD]	as 'PREMIUMUSD'
				  ,[Period]
				  ,CAST(([WP_OC]*[RPTCURR1]) AS DECIMAL(15,3))AS RPT_3
				  ,CAST(([WP_OC]*[RPTCURR2]) AS DECIMAL(15,3))AS RPT_4
				  ,'PREM' as JournalSource 
			 FROM  [EDW_PREPROD].[dbo].[V_AT_TIRS_Written_Premium] WITH (NOLOCK)
			WHERE  [reg_date] =@PERIOD2
			  and  ([WP_OC] <> 0 or [WP_USD] <> 0 )
	      ) A 
	inner join Audit.Audit_lookup_table lk on 
		a.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and a.Journalsource = lk.journalsource
	where lk.Journal_desc like '% RI%' AND lk.AccountingtreatmentId<>900451
	group by lk.AccountingtreatmentId, lk.AccountCode, a.GD1, a.mbu, a.l01,  a.l02, a.l03, a.l06, a.l07 ,l10,  a.Journalsource

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the RI Premium from the Ledger  table 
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
	   isnull(l_10,'') as L10, 	
	   'PREMRI' as JournalSource,    
	   round(sum(amount),2)  as 'Amount',
	   round(sum(reportingAmount_3),2) as 'ReportingAmount_3', 
	   round(sum(Otheramount),2) as 'OtherAmount',
	   Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
into #Audit_TRG_PREM_RI  
	from 
	(Select  A.AccountingtreatmentId,
	   A.accountcode,
	   A.sourcesystem,
	   A.legalentity, 	
	   l_01, 
	   l_02, 
	   l_03, 
	   l_06,
	   l_07, 	    
	   isnull(l_10,'') as L_10, 	 	    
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
	      and a.JournalSource = 'PREM' 
		  and b.Journal_desc like '% RI%'

	union all	 
	
	Select  A.AccountingtreatmentId,
	   A.accountcode,
	   A.sourcesystem,
	   A.legalentity, 	
	   l_01, 
	   l_02, 
	   l_03, 
	   l_06,
	   l_07, 	    
	   isnull(l_10,'') as L_10, 	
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
	  and a.JournalSource = 'PREM' 
	  and b.Journal_desc like '% RI%'
	
	) A
group by AccountingtreatmentId,
		Sourcesystem,
		AccountCode,
		legalentity, 	
		l_01, 
		l_02, 
		l_03 , 
		l_06,
		l_07 ,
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
	   inner join  #Audit_SRC_PREM_RI B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
	   where a.enddate = '9999-12-31 00:00:00.000'

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_PREM_RI B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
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
	  from	#Audit_SRC_PREM_RI  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [AT].[Audit_Targettable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_PREM_RI  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
	   where a.enddate = '9999-12-31 00:00:00.000'
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Targettable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_PREM_RI B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
			
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   --Ledger Data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	    from #Audit_TRG_PREM_RI  
		
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, Report_Period, Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
	    from #Audit_TRG_PREM_RI  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Drop the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_PREM_RI
	DROP TABLE #Audit_TRG_PREM_RI

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch
