-- Database: Accounting
-- Schema: audit
-- Procedure: usp_IBMGR


CREATE PROCEDURE [audit].[usp_IBMGR] 
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_IBMGR]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger IBMR Monthly Gross Premium for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/04/2018    Rajesh K Ramasamy    Initial Version
	**     02/15/2019    Sekhar Tekumudi	  1.0 Version Changed Complete Source Query which is taken from Audit SP

*****************************************************************************************************************************/

BEGIN TRY  
	Set NoCount ON
Declare @ErrorMessage varchar(2000)
	   ,@ErrorSeverity int 
	   ,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_IBMGR', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_IBMGR

IF OBJECT_ID(N'tempdb..#Audit_TRG_IBMGR', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_IBMGR

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--set @PERIOD1 = '20180701' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Source query:  To extract the IBNR Monthly Premium from the EDW table 
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

Select  Substring(convert(varchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(varchar(20), @PERIOD1, 101),4,2) as  'Report_Period',
		Lk.AccountingtreatmentId, 
		Lk.AccountCode, 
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
   into #Audit_SRC_IBMGR
   from ( 
		    
SELECT 
    ibnr.GrossIBNRChange_Total as Amount
,       ibnr.GrossIBNRChange_Total_OrigCur  as OrigAmount
,       ibnr.LegalEntity AS MBU
,       ISNULL(L01, '') AS L01
,       ISNULL(L02, '') AS L02
,       ISNULL(L03, '') AS L03
,       ISNULL(L04, '') AS L04
,       ISNULL(L06, '') AS L06
,       ISNULL(L07, '') AS L07
,       ISNULL(L10, '') AS L10
,'IBMGR' as Journalsource	
,GD1

	FROM  (
SELECT  
                ibnr.MBU AS LegalEntity
          ,       GrossIBNRChange_Total
          ,       GrossIBNRChange_Total_OrigCur
          ,       CededIBNRChange_Total
          ,       PolicyYear
          ,       ISNULL(L01, '') L01
          ,       ISNULL(L02, '') L02
          ,       ISNULL(L03, '') L03
          ,       ISNULL(L04, '') L04
          ,       ISNULL(L05, '') L05
          ,       ISNULL(L06, '') L06
          ,       ISNULL(L07, '') L07
          ,       ISNULL(L08, '') L08
          ,       ISNULL(L09, '') L09
          ,       ISNULL(L10, '') L10
          ,       ISNULL(GD1, '') GD1    
          FROM    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
          WHERE   Period = @PERIOD3
                  AND ( GrossIBNRChange_Total <> 0
                        OR GrossIBNRChange_Total_OrigCur <> 0
                      )
                  AND LloydsFlag = 0
                  AND L01 NOT IN ( 'LSS', 'LSL' )
          UNION all 
          SELECT  
                 ibnr.MBU AS LegalEntity
          ,       GrossIBNRChange_Total
          ,       GrossIBNRChange_Total_OrigCur
          ,       CededIBNRChange_Total
          ,       PolicyYear
          ,       ISNULL(L01, '') L01
          ,       ISNULL(L02, '') L02
          ,       ISNULL(L03, '') L03
          ,       ISNULL(L04, '') L04
          ,       ISNULL(L05, '') L05
          ,       ISNULL(L06, '') L06
          ,       ISNULL(L07, '') L07
          ,       ISNULL(L08, '') L08
          ,       ISNULL(L09, '') L09
          ,       ISNULL(L10, '') L10
          ,       ISNULL(GD1, '') GD1 
          FROM    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
         WHERE   Period = @PERIOD3
                  AND ( GrossIBNRChange_Total <> 0
                        OR GrossIBNRChange_Total_OrigCur <> 0
                      )
                  AND USACompany <> 1
                  AND LloydsFlag = 1
                  AND L01 IN ( 'LSS', 'LSL' )
)  ibnr	
	) RDU
	inner join Audit.Audit_lookup_table lk 
			  on GD1 COLLATE SQL_Latin1_General_CP1_CI_AS  = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS  
			and RDU.Journalsource COLLATE Latin1_General_CI_AI  = lk.journalsource COLLATE Latin1_General_CI_AI 
			and lk.Sourcesystem<>'OPENBOX'
	    group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the IBNR Monthly Premium from the Ledger  table 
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
	into #Audit_TRG_IBMGR  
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
	   and a.JournalSource = 'IBMGR'  
	   and a.Sourcesystem<>'OPENBOX'
	    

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
	from subledger_v6_sign  a
	INNER JOIN 	Audit.Audit_lookup_table B 
	   ON A.AccountingTreatmentID  = B.AccountingTreatmentID  
	  AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	  AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	 
	  and a.JournalSource = 'IBMGR' 
	   and a.Sourcesystem<>'OPENBOX'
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
	   inner join  #Audit_SRC_IBMGR B 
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
			Select 1 from #Audit_SRC_IBMGR B 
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
	  from	#Audit_SRC_IBMGR  
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_IBMGR  B 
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
			Select 1 from #Audit_TRG_IBMGR  B 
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
	    from #Audit_TRG_IBMGR  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'IBMGR' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_IBMGR
	DROP TABLE #Audit_TRG_IBMGR 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
   	   
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

