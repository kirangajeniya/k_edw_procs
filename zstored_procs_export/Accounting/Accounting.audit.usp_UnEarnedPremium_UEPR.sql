-- Database: Accounting
-- Schema: audit
-- Procedure: usp_UnEarnedPremium_UEPR


CREATE PROCEDURE [audit].[usp_UnEarnedPremium_UEPR] 
@PERIOD1 datetime
AS

/**************************************************************************************************************************************************************************************************************************
	**     Name:    [audit].[usp_UnEarnedPremium_UEPR]
	**     Desc:    Inserts to the Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger UEPR amount for all source systems  
	** This query gets the Claim Reserve LAE from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/20/2018    Rajesh K Ramasamy     Initial Version
	**     02/18/2019    Sekhar Tekumudi       1.0 Version -- Changed Source Query 
*************************************************************************************************************************************************************************************************************************/
BEGIN TRY
 Set NoCount ON
	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	
IF OBJECT_ID(N'tempdb..#Audit_SRC_UEPR', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_UEPR
IF OBJECT_ID(N'tempdb..#Audit_TRG_UEPR', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_UEPR

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20);
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--Set @PERIOD1 = '20180901'; 
Set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
Set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  
 -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the Premium from the RDU table 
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
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 			   
	  into #Audit_SRC_UEPR
   from ( 
		  select a.GD1, a.mbu, a.L01 as L01,  a.L02 as L02, a.L03 as L03, a.L06 as L06, a.L07 as L07 ,isnull(a.l10,'') as L10,'UEPR' as Journalsource,
		SUM([Premium (USD)] - [Earned Premium (USD)]) AS AmtinUSD,
		SUM([Premium (Original)] - [Earned Premium (Original)]) AS OtherAmount		
		FROM Earnings.dbo.TBL_EP_GP a WITH (NOLOCK)
  	   WHERE REPLACE(a.AdjAccountPeriod, '/', '0') <= @period3
		And PolicySource = 'OPENBOX'
 GROUP BY 
		L01,L02,L03,L06,L07,L10,MBU,GD1	
		) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	where lk.AccountingtreatmentId=100301
	group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource
  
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
	   cast(sum(amount) as decimal(20,2))  as 'Amount',
	   cast(sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast(sum(Otheramount)as decimal(20,2)) as 'OtherAmount'
	into #Audit_TRG_UEPR  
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
	   and a.JournalSource = 'UEPR' 
	and b.AccountingtreatmentId=100301

	Union all	 
	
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
	  and a.JournalSource = 'UEPR' 
	and b.AccountingtreatmentId=100301		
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
--Insert the RDU Source data to the [AT].[Audit_Sourcetable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_UEPR B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000' 

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the older execution data from the current table 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_UEPR B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the latest executed data to [Audit].[Audit_Sourcetable]
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Otheramount, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_UEPR  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [Audit].[Audit_Targettable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	   from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_UEPR  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
	    where a.enddate = '9999-12-31 00:00:00.000'

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the older execution data from the current table 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_UEPR B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	)  delete from ctetemp 

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the latest executed data to [Audit].[Audit_Sourcetable]
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			
	Insert into [Audit].[Audit_Targettable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	 getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	   from #Audit_TRG_UEPR  
	 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [Audit].[Audit_Targettable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 
	Insert into [Audit].[Audit_Batchtable]  
		Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'UEPR' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Drop the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

DROP TABLE #Audit_SRC_UEPR
DROP TABLE #Audit_TRG_UEPR

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--end
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY

Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch


