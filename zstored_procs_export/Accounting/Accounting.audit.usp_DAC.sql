-- Database: Accounting
-- Schema: audit
-- Procedure: usp_DAC


CREATE PROC [audit].[usp_DAC] 
@PERIOD1 datetime
AS

/**********************************************************************************
	**     Name:     [audit].[usp_DAC] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger aggregated DAC for all source systems  
	** This query gets the Aggregated DAC on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     10/31/2018    Rajesh K Ramasamy     Initial Version
	**     12/15/2018    Rajesh K Ramasamy     V1. Added Vault 
	**     04/09/2018    Sekhar Tekumudi       Made Changes and Spcefic For Non Ri Accounting Treatment IDs 
	**********************************************************************************/

Begin Try 
Set nocount on

Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity   int 
			  ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_sourcetable_DAC', N'U') IS NOT NULL   
DROP TABLE #Audit_sourcetable_DAC

IF OBJECT_ID(N'tempdb..#Audit_Targettab_DAC', N'U') IS NOT NULL   
DROP TABLE #Audit_Targettab_DAC

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20);
declare @Srcbatchid int;
Set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
Set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

 -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the DAC amount from the RDU table 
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
		isnull(RDU.l10,'') as l10,
		RDU.Journalsource,
		cast(Sum(AmtinUSD) as decimal(20,2)) as AmtinUSD , 
		cast(Sum(OtherAmount) as decimal(20,2)) as OtherAmount,
		cast(Sum(ReportingAmount_3) as decimal(20,2)) as ReportingAmount_3,
		cast(Sum(ReportingAmount_4) as decimal(20,2)) as ReportingAmount_4,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
			   
	  into #Audit_sourcetable_DAC
   from ( 
		  select Case when a.GD1 = 'ONESHIELD' then 'VAULT' else a.GD1 end as GD1, a.mbu, a.l_01 as L01,  a.l_02 as L02, a.l_03 as L03, a.l_06 as L06, a.l_07 as L07 ,isnull(a.l_10,'') as L10,
			(CONVERT(DECIMAL(15, 3),[Acquisition Cost (USD)] + [Earned Acquisition Cost (USD)]) )  AS AmtinUSD ,
			(CONVERT(DECIMAL(15, 3),[Acquisition Cost (Original)] + [Earned Acquisition Cost (Original)])  )  AS OtherAmount,
	   		 (CONVERT(decimal(15,3),([Acquisition Cost (Original)] * RPTCURR1) + EarnedAcquisitionCostRPTCURR1)  )   AS ReportingAmount_3,
			 (CONVERT(decimal(15,3),([Acquisition Cost (Original)] * RPTCURR2) + EarnedAcquisitionCostRPTCURR2) )  AS ReportingAmount_4
		  , 'DAC' as Journalsource
			from at.tbl_ep_gp  a  
		   where 
		   		 REPLACE(AdjAccountPeriod, '/', '0')  <= CAST(DATEPART(YEAR, @PERIOD1) AS VARCHAR(10)) + '0'+ CAST(SUBSTRING(CONVERT(NVARCHAR(6), @PERIOD1, 112), 5, 2) AS VARCHAR(10))
			 and USBusinessType   != 'UNCODED'
			 and AssumedDirectFlag is not null 
			 and (
					(([Acquisition Cost (USD)] + [Earned Acquisition Cost (USD)])                <> 0)
				OR  (([Acquisition Cost (Original)] + [Earned Acquisition Cost (Original)] )     <> 0)
				OR ((([Acquisition Cost (Original)] * RPTCURR1) + EarnedAcquisitionCostRPTCURR1) <> 0)
				OR ((([Acquisition Cost (Original)] * RPTCURR2) + EarnedAcquisitionCostRPTCURR2) <> 0) 
				)
		and a.GD1  not in ( 'DRAGON','OPENBOX','GENIUS')

		union all

		select a.GD1, a.mbu, a.l_01 as L01,  a.l_02 as L02, a.l_03 as L03, a.l_06 as L06, a.l_07 as L07 ,isnull(a.l_10,'') as L10,
			(CONVERT(DECIMAL(15, 3),[Acquisition Cost (USD)] + [Earned Acquisition Cost (USD)]) )  AS AmtinUSD ,
			(CONVERT(DECIMAL(15, 3),[Acquisition Cost (Original)] + [Earned Acquisition Cost (Original)]) )  AS OtherAmount,
	   		 (CONVERT(decimal(15,3),([Acquisition Cost (Original)] * RPTCURR1) + EarnedAcquisitionCostRPTCURR1 ) ) AS ReportingAmount_3,
			 (CONVERT(decimal(15,3),([Acquisition Cost (Original)] * RPTCURR2) + EarnedAcquisitionCostRPTCURR2 ) ) AS ReportingAmount_4
		  , 'DAC' as Journalsource
			from [dbo].[tbl_ep_gp_v6]   a  
		   where 
		   		 REPLACE(AdjAccountPeriod, '/', '0')  <= CAST(DATEPART(YEAR, @PERIOD1) AS VARCHAR(10)) + '0'+ CAST(SUBSTRING(CONVERT(NVARCHAR(6), @PERIOD1, 112), 5, 2) AS VARCHAR(10))
			 and USBusinessType   != 'UNCODED'
			 and AssumedDirectFlag is not null 
			 and (
					(([Acquisition Cost (USD)] + [Earned Acquisition Cost (USD)])                <> 0)
				OR  (([Acquisition Cost (Original)] + [Earned Acquisition Cost (Original)] )     <> 0)
				OR ((([Acquisition Cost (Original)] * RPTCURR1) + EarnedAcquisitionCostRPTCURR1) <> 0)
				OR ((([Acquisition Cost (Original)] * RPTCURR2) + EarnedAcquisitionCostRPTCURR2) <> 0)
				)
				and a.GD1  in ( 'DRAGON','OPENBOX','GENIUS')

				
		) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	where lk.Journal_desc not like '%RI -%' AND lk.AccountingtreatmentId<>100304
  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the DAC amount from the Ledger  table 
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
	   cast(sum(amount) as decimal(20,2))  as 'Amount',
	   cast(sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast(sum(Otheramount)as decimal(20,2)) as 'OtherAmount'
	into #Audit_Targettab_DAC  

	from 
	(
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
	   round(isnull(amount,0),2) as 'Amount'  , 
	   round(isnull(reportingAmount_3,0),2) as 'ReportingAmount_3', 
	   round(isnull(Otheramount,0),2) as 'OtherAmount'
	   
	  from at.subledger_sign a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'DAC' 
	   and b.Journal_desc not like '%RI -%' and b.AccountingtreatmentId<>100304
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
	   round(isnull(amount,0),2) as 'Amount'  , 
	   round(isnull(reportingAmount_3,0),2) as 'ReportingAmount_3', 
	   round(isnull(Otheramount,0),2) as 'OtherAmount'
	   
	 from subledger_v6_sign   a
	INNER JOIN 	Audit.Audit_lookup_table B 
	   ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
	  AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	  AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	where period = @PERIOD3	 
	  and a.JournalSource = 'DAC' 
	  and b.Journal_desc not like '%RI -%' and b.AccountingtreatmentId<>100304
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
	   inner join  #Audit_sourcetable_DAC B 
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
			Select 1 from #Audit_sourcetable_DAC B 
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
--Insert the data from the execution to the table [Audit].[Audit_Sourcetable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Otheramount, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_sourcetable_DAC  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Targettable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	   from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Targettab_DAC  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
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
			Select 1 from #Audit_Targettab_DAC B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	)  delete from ctetemp 
			
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert into [Audit].[Audit_Targettable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	 getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	   from #Audit_Targettab_DAC  
	 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Batch details to [Audit].[Audit_Batchtable]   
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct 
				(@Srcbatchid + 1) as BatchId, 
				Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as Report_Period, 
				'DAC' as Journalsource, 
				getdate() as LoadStartDate, 
				'9999-12-31 00:00:00.000' as Enddate 
	;
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Drop all the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		
	DROP TABLE #Audit_sourcetable_DAC
	DROP TABLE #Audit_Targettab_DAC
	

End Try
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch