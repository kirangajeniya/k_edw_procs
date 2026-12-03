-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PROCD




CREATE PROCEDURE [audit].[usp_PROCD]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PROCD]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     01/09/2019    Sekhar Tekumudi     Initial Version
	**     03/20/2019    Sekhar Tekumudi     Added UDV in L_01 codes

*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_Source_PROCD', N'U') IS NOT NULL   
DROP TABLE #Audit_Source_PROCD

IF OBJECT_ID(N'tempdb..#Audit_Target_PROCD', N'U') IS NOT NULL   
DROP TABLE #Audit_Target_PROCD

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
			   
	  into #Audit_Source_PROCD
   from ( 
			--100043
			select ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
				,ISNULL( a.L_01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
				,ISNULL( a.L_02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
				,ISNULL( a.L_03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
				,ISNULL( a.L_06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
				,ISNULL( a.L_07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
				,ISNULL( a.L_10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 
			,'PROCD' as Journalsource 
		,CONVERT(decimal(15,3),SUM(a.[Ceded Acquisition Cost (USD)] - a.[Earned Ceded Acquisition Cost (USD)])) AS AmtinUSD
		,CONVERT(decimal(15,3),SUM(a.[Ceded Acquisition Cost (Original)] - a.[Earned Ceded Acquisition Cost (Original)])) AS OtherAmount

			from [dbo].[tbl_ep_gp_v6]  a  
		    where
		    --a.PolicySource ='DRAGON' AND
--			 L_01 IN ('USL','USP','DNC','UAW','UAN','UAI','URM')
			 L_01 IN ('USL','USP','DNC','UAW','UAN','UAI','URM','UDV')		 --Added UDV in L_01 codes AS it is missed in the source but it was not used in Pacakage Query
		and REPLACE(AdjAccountPeriod, '/', '0')  <= @PERIOD3 
		   group by 
		   CASE WHEN L_01 = 'USL' and a.[inception date] < '1/1/2010' THEN 1 
	         ELSE 0 END,
	    CASE WHEN L_01 = 'USL'  and a.[inception date] >= '1/1/2010' THEN 1
		     WHEN L_01 = 'USP' and a.[inception date] >= '10/20/2008' THEN 1
             WHEN L_01  IN ('UAW','BDA','UAN')  and a.[inception date] >= '1/1/2009' THEN 1
		     ELSE 0 END,
	    CASE WHEN L_01 = 'USL' and a.[inception date] between '10/20/2008' AND '12/31/2009' THEN 1 
		    ELSE 0  END
		   ,a.GD1, a.mbu, a.l_01,a.l_02,a.l_03, a.l_06, a.l_07,a.l_10
HAVING SUM(a.[Ceded Acquisition Cost (USD)] - a.[Earned Ceded Acquisition Cost (USD)]) <> 0 or SUM(a.[Ceded Acquisition Cost (Original)] - a.[Earned Ceded Acquisition Cost (Original)]) <> 0
		   
			  
--			 	union  
				--900043
--select ISNULL(a.GD1,'') collate SQL_Latin1_General_CP1_CI_AS as GD1
--				,ISNULL( a.MBU,'') collate SQL_Latin1_General_CP1_CI_AS as MBU
--				,ISNULL( a.L_01,'') collate SQL_Latin1_General_CP1_CI_AS as L01
--				,ISNULL( a.L_02,'') collate SQL_Latin1_General_CP1_CI_AS as L02
--				,ISNULL( a.L_03,'') collate SQL_Latin1_General_CP1_CI_AS as L03 
--				,ISNULL( a.L_06,'') collate SQL_Latin1_General_CP1_CI_AS as L06 
--				,ISNULL( a.L_07,'') collate SQL_Latin1_General_CP1_CI_AS as L07
--				,ISNULL( a.L_10,'null') collate SQL_Latin1_General_CP1_CI_AS as L10 
--			,'PROCD' as Journalsource 
--		,(([Ceded Acquisition Cost (USD)] - [Earned Ceded Acquisition Cost (USD)])  * .1* -1) AS AmtinUSD
--		,(([Ceded Acquisition Cost (Original)] - [Earned Ceded Acquisition Cost (Original)])  * 1 * -1) AS OtherAmount
		
--		--,(([Ceded Acquisition Cost (USD)] - [Earned Ceded Acquisition Cost (USD)])) AS AmtinUSD
--		--,(([Ceded Acquisition Cost (Original)] - [Earned Ceded Acquisition Cost (Original)])) AS OtherAmount
--from accounting.at.TBL_EP_GP a
----INNER JOIN at.UTF_Get_AT_Meta(900043, lk.sourcesystem) AM
----	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = a.MBU	 where earn.PolicySource = lk.sourcesystem and
--	 where  REPLACE(a.AdjAccountPeriod, '/', '0') <=@PERIOD3
--AND a.USBusinessType is NOT NULL AND USBusinessType !='UNCODED' And (a.AssumedDirectFlag) is NOT NULL
--AND (
--([Ceded Acquisition Cost (USD)] - [Earned Ceded Acquisition Cost (USD)]) <>0 OR
--([Ceded Acquisition Cost (Original)] - [Earned Ceded Acquisition Cost (Original)]) <>0 OR 
--(([Ceded Acquisition Cost (Original)] * RPTCURR1) - [EarnedCededAcquisitionCostRPTCURR1])<>0 OR
--(([Ceded Acquisition Cost (Original)] * RPTCURR2) - [EarnedCededAcquisitionCostRPTCURR2]) <>0

--)
				) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
	and RDU.Journalsource = lk.journalsource
	WHERE Sourcesystem NOT LIKE '%OPENBOX%'
	  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource
  

  --select * from #Audit_Source_PROCD where Sourcesystem='WEBSURE'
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
	into #Audit_Target_PROCD  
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
	   and a.JournalSource = 'PROCD'  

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
	  and a.JournalSource = 'PROCD' 
		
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
		--select * from #Audit_Target_PROCD
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_Source_PROCD B 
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
			Select 1 from #Audit_Source_PROCD B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.l01 = b.l01 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l02 = b.l02 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l03 = b.l03 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l06 = b.l06 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l07 = b.l07 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l10 = b.l10 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.enddate = '9999-12-31 00:00:00.000') 

	) 
	delete from ctetemp 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,OtherAmount, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_Source_PROCD   
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	     Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_Target_PROCD  B 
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
			Select 1 from #Audit_Target_PROCD  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.l01 = b.l01 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l02 = b.l02 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l03 = b.l03 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l06 = b.l06 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l07 = b.l07 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.l10 = b.l10 COLLATE SQL_Latin1_General_CP1_CI_AS  
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
		
	-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_Target_PROCD 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PROCD' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_Source_PROCD
	DROP TABLE #Audit_Target_PROCD 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

