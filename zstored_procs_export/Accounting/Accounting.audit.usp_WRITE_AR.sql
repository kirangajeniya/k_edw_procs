-- Database: Accounting
-- Schema: audit
-- Procedure: usp_WRITE_AR



CREATE PROCEDURE [audit].[usp_WRITE_AR]-- '20180601'
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_WRITE_AR]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger IBNR Monthly Gross Premium for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     04/08/2019    Sekhar Tekumudi    Initial Version
*****************************************************************************************************************************/

BEGIN TRY  
	Set NoCount ON
Declare @ErrorMessage varchar(2000)
	   ,@ErrorSeverity int 
	   ,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_WRITE', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_WRITE

IF OBJECT_ID(N'tempdb..#Audit_TRG_WRITE', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_WRITE

IF OBJECT_ID(N'tempdb..#DFT1', N'U') IS NOT NULL   
DROP TABLE #DFT1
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

select 
admn.AccountingTreatmentID,
				Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	
				REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 
																					 as AccountingPeriod,

					admn.AccountCode											 As AccountCode,

				   Convert(int,(Convert(Varchar(08),ar.Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date

				   ar.Amount	* admn.multiplier							as Amount,

					case when ar.Amount  > 0 

						   then  admn.CreditDebit

						   else admn.ContraCreditDebit

					end															as CreditDebit,

				   'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded

				   1.00															as ConverationRate,		-- same as above,

				   ar.Amount	* admn.multiplier							as OtherAmount,			-- Same calc since there is no multi currency

				   admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table

				   admn.JournalSource									    as JournalSource,			-- From Darwin Gross Earnings Table 

				   'AR' as TransactionReference,

				   Description												as Description,    	--From Darwin based on SUBID

--				   LOBM.LineOfBusinessCode												as Description,    	--From Darwin based on SUBID

				   /*admn.LegalEntity*/	mbu.MBU_CODE										as LegalEntity,		--Derrived from Account Treatment table

				   mbu.[L01_ENTITY]																as [L01],   -- State from policy Darwin Derrived from SUBID

				   isnull(DL2M.L2,'ZZZ') [L02],
				   
				   ISNULL(DL3M.l3,'ZZZ')											as [L03],   -- Line of Business Darwin Derrived from Subid

--				   LOBM.LineOfBusinessCode											as [L03],   -- Line of Business Darwin Derrived from Subid

				   ' '																as [L04],   -- Stays blank

				   ' '																as [L05],   -- Stays blank

				   ISNULL(D6.l6,'ZZZ') 												as [L06],   -- Branch blank

--				   BM.BranchCode													as [L06],   -- Branch blank

					'' AS [l07],

					' '																as [L10], 

					'AR'															as [GeneralDesc],

				   null																as DueDate, -- We don't need to use this field

				  GETDATE() AS  [DateAdded]

				  ,Payment_Deposit_Date

				  ,Payment_Entered_Date

				  ,NULL AS Bank_Acct_Name

				  ,NULL as Company

				  ,QueryID

				  ,Payment_ID	

				  ,null AS Payment_Applied_Date

				  ,admn.SourceSystem

				  ,null AS Policy_Number
				  
				  INTO #DFT1

			  FROM Accounting.[dbo].[vw_AR_Cash_WriteOffs]   ar

			  JOIN (SELECT AT.AccountingTreatmentID, 

								cnt.AccountCode, 

								cnt.Multiplier, 

								cnt.CreditDebit, 

								cnt.ContraCreditDebit,

								'USD' AS CONVERSIONCODE, 

								1.00 AS CONVERSIONRATE, 

								cus.JournalType, 

								cus.JournalTypeYE, 

								cus.JournalSource, 

								cus.SourceSystem,

								cnt.SunGardAccountCode,

								cnt.Bank_Acct_Name,

								cnt.Company,

								cus.LegalEntity as legalEntity,

								cus.Description as Description

						FROM  admin.AccountingTreatmentCustomizations_V6 cus

						Inner Join  admin.AccountingTreatmentControl_V6 cnt -- Load our accounting treatment on Accounting Treatment ID and Legal Entity

									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID

									and    cnt.LegalEntity = cus.LegalEntity

						inner join  admin.AccountingTreatment_V6 at  -- Join to Accounting Treatment Table on Accounting Treatment ID

									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID

						where  at.SubjectArea     = 'AR'

						   AND at.Treatment = 'AR Write Off'

							AND cnt.Company is NOT null

						)  admn --  AccountingTreatmentid = 244 

						ON ar.Legalentity = admn.LegalEntity 

				JOIN	[dbo].[MBU_LegalEntity_Map_V6] mbu on 

					mbu.[V4_LEGAL_ENTITY] = admn.LegalEntity 

						

				Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM -- Join to Business Type Map to get the Business Tyupe

					on BTM.EDWBusinessTypeCode = ar.BusinessType

				Left Outer Join DM_DataStandard.SunGL.BranchMap BM -- Join to Branch Mapping Table

					on BM.EDWBusinessType = ar.BusinessType And BM.EDWBranchCode = ar.BranchCD	

				Left Outer Join DM_DataStandard.SunGL.LineOfBusinessMap LOBM -- Join to Line of Business Mapping Table

					on LOBM.EDWLineOfBusinessCode = ar.FinProdGrpCd

				--AWW Logic Tables

					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP

						ON ar.POLICY_NUMBER + '/' + ar.SUBID = AP.PLCY_NBR	Collate SQL_Latin1_General_CP1_CI_AS		

					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE

						on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	

				-- Added by Pavan fo L codes - Sun V6 

				LEFT JOIN(SELECT DISTINCT MP.MSTR_PLCY_CD,MP.BRCHGRP_CD,MP.ASSMD_DIRECT_CD,MP.BRANCH_CD,MP.PLCY_PROD_DEPT_CD,MP.LOB_CD   FROM     EDW_PREPROD..MAP_POLICY_DIRECT MP) MPD

					ON  AP.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD   AND AP.END_DATE='9999-12-31' 

--				LEFT JOIN DM_DataStandard.dbo.DirectL2Mapping DLM ON DLM.awwflag=  ap.AwwFlag               AND DLM.ASSMD_DIRECT_CD = MPD.ASSMD_DIRECT_CD

  

				LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping D6 ON mpd.BRANCH_CD= D6.branchcode Collate SQL_Latin1_General_CP1_CI_AS	

				OUTER APPLY (SELECT TOP 1 * FROM DM_DataStandard.dbo.DirectL2Mapping DL2M WHERE 1=1

				AND ISNULL(NULLIF(CAST(DL2M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,''))                 = ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,'')

				AND ISNULL(NULLIF(CAST(DL2M.awwflag       AS VARCHAR(100)),'%') ,ISNULL(AP.AwwFlag,''))                 = ISNULL(AP.AwwFlag,'') Collate SQL_Latin1_General_CP1_CI_AS	

				AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD  AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))                 = ISNULL(MPD.ASSMD_DIRECT_CD,'') Collate SQL_Latin1_General_CP1_CI_AS	

				  ORDER BY Priority_Key DESC  ) DL2M

				OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.DirectL3Mapping DL3M WHERE DL3M.prod_dept_cd= MPD.PLCY_PROD_DEPT_CD   Collate SQL_Latin1_General_CP1_CI_AS	 AND ISNULL(NULLIF(cast (DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(mpd.LOB_CD,''))= ISNULL(
MPD.LOB_CD,'')  Collate SQL_Latin1_General_CP1_CI_AS	 ORDER BY Priority_Key DESC  )  DL3M

			   Where   ar.Accounting_Period >= '2009-09-30' 

				   and ar.Amount <> 0    

				  And WriteOffType ='UnderPayment'

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Source query:  To extract the RI Premium from the RDU table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) as 'Report_Period',
		RDU.AccountingtreatmentId, 
		RDU.AccountCode, 
		RDU.GD1 as SourceSystem, 
		RDU.mbu as LegalEntity, 
		RDU.l01,  
		RDU.l02, 
		RDU.l03, 
		RDU.l06, 
		RDU.l07 , 
		isnull(RDU.l10,'null')  as l10, 
		RDU.Journalsource, 
		Sum(Amount) as AmtinUSD, 
		Sum(OtherAmount) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_WRITE
   from ( 
SELECT AccountingTreatmentID,AccountCode,GeneralDesc as GD1,LegalEntity as MBU,L01,L02,L03,L06,L07,L10,JournalSource,Amount,OtherAmount FROM #DFT1 where AccountingPeriod=@PERIOD3
   ) RDU
inner join Audit.Audit_lookup_table lk on 
RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
and RDU.Journalsource = lk.journalsource
where LK.SourceSystem='AR' AND LK.JournalSource='WRITE'
group by RDU.AccountingtreatmentId, RDU.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
  
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Target query : to extract the Premium from the Ledger  table 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
Select Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2)
	   as 'Report_Period',
	   AccountingtreatmentId,
	   AccountCode,
	   Sourcesystem,
	   Legalentity, 	
	   l01 as L01, 
	   l02 as L02, 
	   l03 as L03, 
	   l06 as L06,
	   l07 as L07, 	
	   isnull(l10,'null') as L10, 	
	   JournalSource,     
	   cast (sum(amount) as decimal(20,2))  as 'Amount',
	   cast (sum(reportingAmount_3) as decimal(20,2)) as 'ReportingAmount_3', 
	   cast (sum(Otheramount) as decimal(20,2)) as 'OtherAmount'
	into #Audit_TRG_WRITE  
	from 	
	( 
	Select A.AccountingtreatmentId,
	   A.accountcode,
	   A.sourcesystem,
	   A.legalentity, 	
	   l01, 
	   l02, 
	   l03, 
	   l06,
	   l07, 	    
	   isnull(l10,'null') as l10, 	    
	   A.JournalSource,
	   isnull(amount,0) as 'Amount'  , 
	   isnull(reportingAmount_3,0) as 'ReportingAmount_3', 
	   isnull(Otheramount,0) as 'OtherAmount'
	   from dbo.SubLedger_AR_V6 a
	 INNER JOIN Audit.Audit_lookup_table B 
	  ON A.AccountingTreatmentID  = B.AccountingTreatmentID 
	 AND A.SourceSystem = B.sourcesystem COLLATE Latin1_General_CI_AI  
	 AND A.AccountCode = B.AccountCode COLLATE Latin1_General_CI_AI 
	 where period = @PERIOD3	
	   and a.JournalSource = 'WRITE' and a.SourceSystem='AR' 		
) A
  group by AccountingtreatmentId,
		Sourcesystem,
		AccountCode,
		legalentity, 	
	    l01, 
	    l02, 
	    l03 , 
	    l06,
	    l07,
		l10, 
		JournalSource
order by AccountingtreatmentId,
		Sourcesystem,
		JournalSource,
		AccountCode,
		legalentity, 	
	    l01, 
	    l02, 
	    l03 , 
	    l06,
	    l07,
		l10
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the older data to the [Audit].[Audit_Sourcetable_Archive] for future reference
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 Insert into [Audit].[Audit_Sourcetable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.AmountInUSD,	a.LoadDate,	getdate() as Enddate ,a.batchid
	 	from [Audit].[Audit_Sourcetable] A 
	   inner join  #Audit_SRC_WRITE B 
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
			Select 1 from #Audit_SRC_WRITE B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 

	)  delete from ctetemp 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_WRITE  
	  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	  
	 Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_WRITE  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			 
		where a.enddate = '9999-12-31 00:00:00.000'
	
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the old data from the current tables
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_WRITE  B 
			  where a.AccountingTreatmentId = b.AccountingTreatmentId 
				and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
 				and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.legalentity = b.legalentity COLLATE SQL_Latin1_General_CP1_CI_AS 
				And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
				and a.Report_period = b.Report_period
				and a.enddate = '9999-12-31 00:00:00.000') 
	) 
	delete from ctetemp 
		
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	 Insert into [Audit].[Audit_Targettable]
	 Select	 Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
			 getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_TRG_WRITE  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Insert the batchid details to the BATCH_Table
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'WRITE' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_WRITE
	DROP TABLE #Audit_TRG_WRITE 

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
   	   
END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

