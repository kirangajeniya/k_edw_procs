-- Database: Accounting
-- Schema: audit
-- Procedure: usp_IBQSH


CREATE PROCEDURE [audit].[usp_IBQSH] 
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_IBQSH]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger GST Tax Additions for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     12/17/2018    Sekhar Tekumudi     Initial Version
	**     04/05/2019    Sekhar Tekumudi     Changes made in the Query for Specific Account Code=52003 other wise getting doubled.In future If necessary add account code if its included

*****************************************************************************************************************************/

BEGIN TRY  
Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_IBQSH', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_IBQSH

IF OBJECT_ID(N'tempdb..#Audit_TRG_IBQSH', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_IBQSH

IF OBJECT_ID(N'tempdb..#TEMPTEST1', N'U') IS NOT NULL   
DROP TABLE #TEMPTEST1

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

SELECT  admn.AccountingTreatmentID  
                      , CAST(DATEPART(year , ibnr.Period) AS CHAR(04)) + '0'   + REPLICATE('0' ,      2 - LEN(DATEPART(month , ibnr.Period)))               + CAST(DATEPART(month , ibnr.Period) AS CHAR(02)) AS AccountingPeriod  
                      , admn.AccountCode AS AccountCode  
                      , CONVERT(VARCHAR(10) , GETDATE() , 112) AS TransactionDate  
                     -- , ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )    * admn.Multiplier , 2) AS Amount
                      --, ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )  * admn.Multiplier , 2) AS OtherAmount -- Same as above, no need to calculate currency exchange 

					  ,ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )* 1 , 2) AS Amount
					,ROUND(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )* 1 , 2) AS OtherAmount

                     -- , (ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )  AS Amount 					    
                      , CASE WHEN ROUND(( ibnr.PROFITSHARINGAMT      - ibnr.PSAMTLASTQUARTER ) , 2) > 0  
                             THEN CreditDebit  
                             ELSE ContraCreditDebit  
                        END AS CreditDebit  
                      , 'USD' AS CurrencyCode -- This will always be USD for IBNR  
                      , CONVERT(DECIMAL(10 , 8) , 1.00) AS ConverstionRate -- This will always be 1 for IBNR  
                      , admn.JournalType  
                      , admn.JournalSource  
                      , 'IBNR' AS TransactionReference  
                      , 'Profit Sharing - Dragon' AS Description  
                      , ibnr.LegalEntity AS LegalEntity       
       , 'USP' AS L01  
       ,  'NAD' AS L02  
       , 'CCS0301' AS L03  
       ,'' AS L04  
       ,'' AS L05        
       ,'UNYC' AS L06  
        , case when FINANCIAL_PRODUCT_GRP ='PSYCH'  
       then '208ZZZ' when  FINANCIAL_PRODUCT_GRP ='PSYCHOLMM' then '211ZZZ'  
       else  '999ZZZ' end  as L07  
       ,ASLOB AS L10  
                      , NULL AS DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims  
                      , GETDATE() AS DateAdded  
                      , 'C5' AS CATA_LOB  
                      , admn.SourceSystem AS SourceSystem  
       , admn.SourceSystem AS GeneralDesc  
                      , NULL AS Policy_Number  

					  INTO #TEMPTEST1
                FROM    ( SELECT   CONVERT(VARCHAR(10) , Accounting_Period , 112) Period  
                                  , Accounting_Period  
                                  , 'USC' AS LegalEntity  
                                  --, 'DNA' AS SourceLegalEntity  
                                  , a.FINANCIAL_PRODUCT_GRP  
                                  , CASE WHEN a.FINANCIAL_PRODUCT_GRP IS NULL  
                                         THEN '  '  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'MEDPL' , 'PSYCH' , 'LIFESCI' ,  
                                              'MMLTC' ) THEN 110  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'MEDIAOCC' , 'PGUOCC' ,  
                                              'ALLIEDAPA' , 'GLHARTANC' ,  
                                              'CASGLOCCS' , 'CASGLOCCB' ,  
                                              'CASPROCCS' , 'CASPROCCB' ,  
                                              'CASGLOCCSP' , 'CASGLOCCBP' ,  
                                              'CASPROCCSP' , 'CASPROCCBP' )  
                                         THEN 171  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'CASDBAB' , 'CASFVWCB' ,  
                                              'CASDBAS' , 'CASFVWCS' )  
                                         THEN 340  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'FIRES' , 'FIREB' ) THEN 10  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'ALLIEDS' , 'ALLIEDB' ) THEN 20  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'EARTHQS' , 'EARTHQB' ) THEN 120  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'MACHINES' , 'MACHINEB' )  
                                         THEN 270  
                                         WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'INLANDS' , 'INLANDB' ) THEN 90  
                             WHEN a.FINANCIAL_PRODUCT_GRP IN (  
                                              'APDS' , 'APDB' ) THEN 212  
                                         ELSE 172  
                                    END AS ASLOB  
                                  , CAST(PROFIT_SHARING_Amount AS DECIMAL(19 ,  
                                                              2)) AS PROFITSHARINGAMT  
                                  , CAST(PROFIT_SHARING_AMT_LAST_QTR AS DECIMAL(19 ,  
                                                              2)) AS PSAMTLASTQUARTER  
                          FROM      [IBNR].[dbo].[DW_PROFIT_SHARING_CALCS] a  
                        -- WHERE     Accounting_Period    = @Period1 -- Fact table   
                            
                        ) ibnr  
                        JOIN ( SELECT   AT.AccountingTreatmentID  
                                      , cnt.AccountCode  
                                      , cnt.Multiplier  
                                      , cnt.CreditDebit  
                                      , cnt.ContraCreditDebit  
                                      , 'USD' AS CONVERSIONCODE  
                                      , 1.00 AS CONVERSIONRATE  
                                      , cus.JournalType  
                                      , cus.JournalTypeYE  
                                      , cus.JournalSource  
                                      , cus.SourceSystem  
                                      , cnt.SunGardAccountCode  
                                      , cus.TransactionReference  
                                      , cus.LegalEntity AS LegalEntity  
                               FROM     admin.AccountingTreatmentCustomizations_v6 cus 
                                       INNER JOIN admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment  
                                        ON cus.AccountingTreatmentID = cnt.AccountingTreatmentID  
                                        INNER JOIN admin.AccountingTreatment_v6 at -- Accounting Treatment  
                                        ON cnt.AccountingTreatmentID = at.AccountingTreatmentID  
                               WHERE    at.SubjectArea = 'IBNR'  
                                        AND cus.SourceSystem = 'DRAGON'  
                                        AND at.Treatment = 'Profit Sharing' 
										--AND cnt.AccountCode='52003'                                                                 
                             ) admn --  AccountingTreatmentid = 76  
                        ON ibnr.Legalentity = admn.LegalEntity  


						--SELECT * FROM #TEMPTEST1 WHERE AccountingPeriod=2018006

Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		lk.AccountingtreatmentId, 
		RDU.AccountCode, 
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(Amount) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(OtherAmount) AS decimal(20,2)) as OtherAmount, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_IBQSH
   from (   	    
		 --100076-- Dragon
		SELECT    AccountCode,GeneralDesc AS GD1,LegalEntity AS MBU,L01,L02,L03,L06,L07,L10,'IBQSH' AS Journalsource,Amount ,OtherAmount FROM #TEMPTEST1 WHERE AccountingPeriod=@PERIOD3
		                                                    
   	) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
	and RDU.Journalsource = lk.journalsource
	AND RDU.AccountCode=LK.AccountCode
	  group by lk.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , RDU.L10, RDU.Journalsource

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
	into #Audit_TRG_IBQSH  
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
	   
	  --from [dbo].[SubLedger_v6] a
	 from subledger_v6_sign a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'IBQSH'  	
	   UNION ALL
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
	   
	 -- from [dbo].[SubLedger_v6] a
	  from at.subledger_sign a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'IBQSH'  
		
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
	   inner join  #Audit_SRC_IBQSH B 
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
			Select 1 from #Audit_SRC_IBQSH B 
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
	  from	#Audit_SRC_IBQSH   
	  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
     Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_IBQSH  B 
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
			Select 1 from #Audit_TRG_IBQSH  B 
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
	    from #Audit_TRG_IBQSH 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'IBQSH' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_IBQSH
	DROP TABLE #Audit_TRG_IBQSH 
	DROP TABLE #TEMPTEST1
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

