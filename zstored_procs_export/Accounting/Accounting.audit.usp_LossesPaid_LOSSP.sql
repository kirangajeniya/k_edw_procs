-- Database: Accounting
-- Schema: audit
-- Procedure: usp_LossesPaid_LOSSP


CREATE PROCEDURE [audit].[usp_LossesPaid_LOSSP]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:    [audit].[usp_LossesPaid_LOSSP] 
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Losses Paid for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/23/2018    Rajesh K Ramasamy     Initial Version
	**     12/13/2018    Rajesh K Ramasamy     V1. Included OB separately
*****************************************************************************************************************************/
BEGIN TRY  
 Set NoCount ON

	Declare @ErrorMessage	varchar(2000)
		   ,@ErrorSeverity  int 
		   ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

 
IF OBJECT_ID(N'tempdb..#Audit_SRC_Loss_LOSSP', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_Loss_LOSSP

IF OBJECT_ID(N'tempdb..#Audit_TRG_Loss_LOSSP', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_Loss_LOSSP

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int
--set @PERIOD1 = '20180801' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the Claim reserves from the RDU table 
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
			   
	  into #Audit_SRC_Loss_LOSSP
   from ( 
		   Select a.GD1, a.mbu, a.L01 as L01,  a.L02 as L02, a.L03 as L03, a.L06 as L06, a.L07 as L07 ,isnull(a.L10,'') as L10,
			(CONVERT(DECIMAL(15, 3) , AUTH_CLM_PD_USD  * -1)) AS AmtinUSD ,
			(CONVERT(DECIMAL(15, 3) , AUTH_CLM_PD * -1)) AS OtherAmount ,
			(CONVERT(DECIMAL(15, 3) ,(AUTH_CLM_PD * -1) * RPTCURR1)) AS ReportingAmount_3 ,
			(CONVERT(DECIMAL(15, 3) ,(AUTH_CLM_PD * -1) * RPTCURR2)) AS ReportingAmount_4 ,			 
		   'LOSSP' as Journalsource
		  from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  a  
		 where (AUTH_CLM_PD_USD <> 0 or AUTH_CLM_PD <> 0 ) 
		   and a.accounting_period_date = @PERIOD1 
		   and GD1 <> 'OPENBOX'
	
	  UNION ALL

	  SELECT  
		 UPPER(GD1)GD1
		,UPPER(RDC.MBU)MBU
		,ISNULL(L01, '') L01
		,ISNULL(L02, '') L02
		,ISNULL(L03, '') L03
		,ISNULL(L06, '') L06
		,ISNULL(L07, '') L07
		,ISNULL(L10, '') L10
		,RDC.CLM_PD_USD  Amount_USD 
		,RDC.CLM_PD_SETT Amount_Orig
    	,CONVERT(DECIMAL(15,3),RDC.CLM_PD_SETT*[SETTL_RPTCURR1]) ReportingAmount_3
		,CONVERT(DECIMAL(15,3),RDC.CLM_PD_SETT*[SETTL_RPTCURR2])ReportingAmount_4
		,'LOSSP' as Journalsource
FROM   EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
INNER  JOIN   EDW_PREPROD.dbo.MAP_CLM_EDW MCE
        ON  MPD.BE_ID = MCE.MSTR_PLCY_PARENT
LEFT JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
        ON  RDC.CLM_SECT_OID = MCE.BE_ID
LEFT JOIN   EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
        ON  ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID

WHERE [accounting_period_date]=@PERIOD1
   	AND isNull(RDC.CLM_PD_ORIG,0) <> 0
	AND DIRECT_MSTR_PLCY_OID LIKE 'L%'
	and GD1= 'OPENBOX'

	   )
	 RDU
	inner join audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	and lk.journal_desc not like '%RI -%'
	and lk.journal_desc like '%loss%'

 group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Claims Reserves from the Ledger table 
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
	   JournalSource,    
	   round(sum(amount),2)  as 'Amount',
	   round(sum(reportingAmount_3),2) as 'ReportingAmount_3', 
	   round(sum(Otheramount),2) as 'OtherAmount',
	   Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
	into #Audit_TRG_Loss_LOSSP  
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
		 and a.JournalSource = b.JournalSource
	where period = @PERIOD3	
	   and a.JournalSource = 'LOSSP'
	   and b.journal_desc  not like '%RI -%'
	   and b.journal_desc  like '%loss%'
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
	  and a.JournalSource = b.JournalSource
	where period = @PERIOD3	 
	   and a.JournalSource = 'LOSSP'
	   and b.journal_desc  not like '%RI -%'
	   and b.journal_desc  like '%loss%'
	  	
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
--Insert the old RDU Source data to the [AT].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_Loss_LOSSP B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
  
		where a.enddate = '9999-12-31 00:00:00.000'
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Sourcetable]   
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_Loss_LOSSP B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp
	 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,OtherAmount, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_Loss_LOSSP  
	
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the Ledger data to the [AT].[Audit_Targettable] for future reference
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_Loss_LOSSP  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			   
		where a.enddate = '9999-12-31 00:00:00.000'

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the older data from [Audit].[Audit_Targettable]   
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_Loss_LOSSP B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	 Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (@Srcbatchid + 1) as BatchId 
	    from #Audit_TRG_Loss_LOSSP  
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Update or Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, Report_Period, Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
	    from #Audit_TRG_Loss_LOSSP  

	 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Drop the temp tables: 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DROP TABLE #Audit_SRC_Loss_LOSSP
DROP TABLE #Audit_TRG_Loss_LOSSP

END TRY

Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch


