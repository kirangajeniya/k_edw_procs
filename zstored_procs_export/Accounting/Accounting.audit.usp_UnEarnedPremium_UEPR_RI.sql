-- Database: Accounting
-- Schema: audit
-- Procedure: usp_UnEarnedPremium_UEPR_RI


CREATE PROCEDURE [audit].[usp_UnEarnedPremium_UEPR_RI]
@PERIOD1 datetime
AS

/**************************************************************************************************************************************************************************************************************************
	**     Name:    [audit].[usp_UnEarnedPremium_UEPR_RI]
	**     Desc:    Inserts to the Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger UEPR RI amount for all source systems  
	** This query gets the Claim Reserve LAE from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/3/2018    Rajesh K Ramasamy     Initial Version
	**     04/05/2019   Sekhar Tekumudi       Made Code Changes not to qualify 900454 because it is already there in another SP
*************************************************************************************************************************************************************************************************************************/

BEGIN TRY
 Set NoCount ON

	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	
IF OBJECT_ID(N'tempdb..#Audit_SRC_UEPR_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_UEPR_RI
IF OBJECT_ID(N'tempdb..#Audit_TRG_UEPR_RI', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_UEPR_RI

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20);
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--Set @PERIOD1 = '20180901'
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
		case when RDU.Journalsource = 'UEPR' then 'UEPRRI' else RDU.Journalsource end as Journalsource,
		cast(Sum(AmtinUSD) as decimal(20,2)) as AmtinUSD , 
		cast(Sum(OtherAmount) as decimal(20,2)) as OtherAmount,
		cast(Sum(ReportingAmount_3) as decimal(20,2)) as ReportingAmount_3,
		cast(Sum(ReportingAmount_4) as decimal(20,2)) as ReportingAmount_4,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
			   
	  into #Audit_SRC_UEPR_RI
   from ( 
		
		SELECT MBU insurercode, 
		UEPR_OC as OtherAmount,      UEPR_USD as AmtinUSD,       
		Period,
		ISNULL(L01,'') as L01
		,ISNULL(L02,'') as L02
		,ISNULL(L03,'') as L03
		,ISNULL(L04,'') as L04
		,ISNULL(L05,'') as L05
		,ISNULL(L06,'') as L06
		,ISNULL(L07,'') as L07
		,ISNULL(L08,'') as L08
		,ISNULL(L09,'') as L09
		,ISNULL(L10,'') as L10
		,ISNULL(MBU,'') as MBU
		,ISNULL(GD1,'') as GD1
		,Gd8
		,UEPR_RPT_CURR1 as ReportingAmount_3
		,UEPR_RPT_CURR2 as ReportingAmount_4
		,'UEPR' as Journalsource
		FROM  [EDW_PREPROD].[dbo].[V_AT_TIRS_UEPR]
		WHERE GD1='OPENBOX'
		 and (UEPR_OC <> 0  or UEPR_USD <> 0 ) 
		 AND Period <=@period3

		union all

		SELECT 
		MBU insurercode, 
		UEPR_OC as OtherAmount,      UEPR_USD as AmtinUSD,       
		Period,
		ISNULL(L01,'') as L01
		,ISNULL(L02,'') as L02
		,ISNULL(L03,'') as L03
		,ISNULL(L04,'') as L04
		,ISNULL(L05,'') as L05
		,ISNULL(L06,'') as L06
		,ISNULL(L07,'') as L07
		,ISNULL(L08,'') as L08
		,ISNULL(L09,'') as L09
		,ISNULL(L10,'') as L10
		,ISNULL(MBU,'') as MBU
		,ISNULL(GD1,'') as GD1
		,Gd8
		,UEPR_RPT_CURR1 as ReportingAmount_3
		,UEPR_RPT_CURR2 as ReportingAmount_4
		,'UEPR' as Journalsource
		from EDW_PREPROD.dbo.V_AT_TIRS_UEPR a  
		where 
		   	Period = @period3
			and (UEPR_OC <> 0  or UEPR_USD <> 0 ) 
			and GD1='TIRS'
		) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	and lk.journal_desc like '%RI -%' AND lk.accountingtreatmentid<>900454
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
	   case when Journalsource = 'UEPR' then 'UEPRRI' else Journalsource end as Journalsource,
	   cast(sum(amount) as decimal(20,2))  as 'Amount',
	   cast(sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast(sum(Otheramount)as decimal(20,2)) as 'OtherAmount'
	into #Audit_TRG_UEPR_RI  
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
	   and b.Journal_desc like  '%RI -%'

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
	  and b.Journal_desc like  '%RI -%'

		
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
		
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the RDU Source data to the [AT].[Audit_Sourcetable] for future reference
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_UEPR_RI B 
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
			Select 1 from #Audit_SRC_UEPR_RI B 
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
	  from	#Audit_SRC_UEPR_RI  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [Audit].[Audit_Targettable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	   from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_UEPR_RI  B 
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
			Select 1 from #Audit_TRG_UEPR_RI B 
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
	   from #Audit_TRG_UEPR_RI  
	 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [Audit].[Audit_Targettable] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 
	Insert into [Audit].[Audit_Batchtable]  
		Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'UEPR' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Drop the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	DROP TABLE #Audit_SRC_UEPR_RI
	DROP TABLE #Audit_TRG_UEPR_RI

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--end
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

END TRY

Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch


