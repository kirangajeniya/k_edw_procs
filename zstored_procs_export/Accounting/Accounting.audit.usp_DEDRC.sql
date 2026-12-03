-- Database: Accounting
-- Schema: audit
-- Procedure: usp_DEDRC


CREATE PROCEDURE [audit].[usp_DEDRC]
@PERIOD1 datetime
AS

/******************************************************************************************************************************
	**     Name:   [audit].[usp_DEDRC]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Claim Deductables for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/06/2018    Rajesh K Ramasamy    Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
	Set NoCount ON
Declare @ErrorMessage varchar(2000)
	   ,@ErrorSeverity int 
	   ,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_DEDRC', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_DEDRC

IF OBJECT_ID(N'tempdb..#Audit_TRG_DEDRC', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_DEDRC

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20);
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--Set @PERIOD1 = '20180701'; 
Set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
Set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

 -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  to extract the amount from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 
 Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		lk.AccountingtreatmentId, 
		lk.AccountCode, 
		RDU.GD1 as SourceSystem, 
		RDU.MBU as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'') as l10,
		RDU.Journalsource,
		cast(Sum(AMOUNT) as decimal(20,2)) as AmtinUSD , 
		cast(Sum(OtherAmount) as decimal(20,2)) as OtherAmount,
		cast(Sum(REPCURR1) as decimal(20,2)) as ReportingAmount_3,
		cast(Sum(RPTCURR2) as decimal(20,2)) as ReportingAmount_4,
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_DEDRC
   from ( 
		   SELECT 
				 RDC.MBU as  MBU,
				 CAST(ISNULL(RDC.IND_DED_RECOVERED ,0) AS DECIMAL(15,3))  AS AMOUNT,
				 CAST(ISNULL(RDC.IND_DED_RECOVERED_ORIG ,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
				 ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,       
                 CONVERT(varchar(4),MT.YEAR__NAME)
					+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
					+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate ,
			     isNULL(RDC.L01,'') L01,
	             isNULL(RDC.L02,'') L02,
	             isNULL(RDC.L03,'') L03,
	             isNULL(RDC.L04,'') L04,
	             isNULL(RDC.L05,'') L05,
	             isNULL(RDC.L06,'') L06,
	             isNULL(RDC.L07,'') L07,
	             isNULL(RDC.L08,'') L08,
	             isNULL(RDC.L09,'') L09,
	             isNULL(RDC.L10,'') L10,
 	             isNULL(RDC.GD1,'') GD1,
                 CAST(ISNULL(RDC.IND_DED_RECOVERED_ORIG ,0) AS DECIMAL(15,3)) * RDC.RPTCURR1     as REPCURR1,
                 CAST(ISNULL(RDC.IND_DED_RECOVERED_ORIG ,0) AS DECIMAL(15,3)) * RDC.RPTCURR2     as RPTCURR2,
				 'DEDRC' as Journalsource
				 ,'IND' as losstype
		From			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
		Inner Join		EDW_PREPROD.dbo.MAP_CLM_EDW MCE ON	MPD.BE_ID = MCE.MSTR_PLCY_PARENT
		Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC on RDC.CLM_SECT_OID = MCE.BE_ID		
		Inner Join		EDW_PREPROD.dbo.MAP_TIME MT	ON	MT.BE_ID = RDC.POSTING_DAY__OID
		WHERE
			 accounting_period_date =  @PERIOD1
		 AND (RDC.IND_DED_RECOVERED <> 0 or RDC.IND_DED_RECOVERED_ORIG <> 0 ) 
		 And PAYMENTMETHOD Not In ( 'DED_RET_WO','DED_Ret_Track')

		 union all 
		 
		 SELECT 
				 RDC.MBU as  MBU,
				 CAST(ISNULL(RDC.DEF_DED_RECOVERED ,0) AS DECIMAL(15,3))  AS AMOUNT,
				 CAST(ISNULL(RDC.DEF_DED_RECOVERED_ORIG ,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
				 ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,       
                 CONVERT(varchar(4),MT.YEAR__NAME)
					+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
					+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate ,
			     isNULL(RDC.L01,'') L01,
	             isNULL(RDC.L02,'') L02,
	             isNULL(RDC.L03,'') L03,
	             isNULL(RDC.L04,'') L04,
	             isNULL(RDC.L05,'') L05,
	             isNULL(RDC.L06,'') L06,
	             isNULL(RDC.L07,'') L07,
	             isNULL(RDC.L08,'') L08,
	             isNULL(RDC.L09,'') L09,
	             isNULL(RDC.L10,'') L10,
 	             isNULL(RDC.GD1,'') GD1,
                 CAST(ISNULL(RDC.DEF_DED_RECOVERED_ORIG ,0) AS DECIMAL(15,3)) * RDC.RPTCURR1     as REPCURR1,
                 CAST(ISNULL(RDC.DEF_DED_RECOVERED ,0) AS DECIMAL(15,3)) * RDC.RPTCURR2     as RPTCURR2,
				 'DEDRC' as Journalsource
				 ,'LAE' as losstype
		From			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
		Inner Join		EDW_PREPROD.dbo.MAP_CLM_EDW MCE ON	MPD.BE_ID = MCE.MSTR_PLCY_PARENT
		Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC on RDC.CLM_SECT_OID = MCE.BE_ID		
		Inner Join		EDW_PREPROD.dbo.MAP_TIME MT	ON	MT.BE_ID = RDC.POSTING_DAY__OID
		WHERE
			accounting_period_date =  @PERIOD1
	    and (RDC.DEF_DED_RECOVERED <> 0 or RDC.DEF_DED_RECOVERED_ORIG <> 0 ) 
		And PAYMENTMETHOD Not In ( 'DED_RET_WO','DED_Ret_Track')

		) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
	and lk.journal_desc not like '%RI -%'
	where losstype = case when lk.AccountingtreatmentId = '100044' and accountcode = '14004' then  'IND' 
					      when lk.AccountingtreatmentId = '100044' and accountcode = '14005' then  'LAE'  end
					
  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the money from the Ledger  table 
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
	into #Audit_TRG_DEDRC  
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
	 where period =  @period3	 
	   and a.JournalSource = 'DEDRC' 
	   and b.Journal_desc not like  '%RI -%'
	   
	union all	 
	
	Select   A.AccountingtreatmentId,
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
	where period = @period3	 
	   and a.JournalSource = 'DEDRC' 
	  and b.Journal_desc not like  '%RI -%'

		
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
	   inner join  #Audit_SRC_DEDRC B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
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
			Select 1 from #Audit_SRC_DEDRC B 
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
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,OtherAmount, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_DEDRC  
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_DEDRC  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000'
	
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the old data from the current tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_DEDRC  B 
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
	    from #Audit_TRG_DEDRC  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'IPTAX' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_DEDRC
	DROP TABLE #Audit_TRG_DEDRC 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
   	   
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

