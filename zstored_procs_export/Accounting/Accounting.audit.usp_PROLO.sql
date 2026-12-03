-- Database: Accounting
-- Schema: audit
-- Procedure: usp_PROLO


CREATE PROCEDURE [audit].[usp_PROLO]
@PERIOD1 datetime
AS
/******************************************************************************************************************************
	**     Name:   [audit].[usp_PROLO]
	**     Desc:    Inserts to the Audit Audit_Sourcetable and Audit_Targettable
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert EDW and Ledger Proceded Indemnity for all source systems  
	** This query gets the Aggregated data on Monthly basis from EDW and Sub Ledger to Audit tables
	** Execution through SSIS Package  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/21/2018    Sekhar Tekumudi     Initial Version
	**     12/20/2018    Rajesh K Ramasamy   V1.0  added to IVOS 
*****************************************************************************************************************************/

BEGIN TRY  
 Set NoCount ON
Declare @ErrorMessage	varchar(2000)
	   ,@ErrorSeverity  int 
		,@ErrorState	int
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	

IF OBJECT_ID(N'tempdb..#Audit_SRC_PROLO', N'U') IS NOT NULL   
DROP TABLE #Audit_SRC_PROLO

IF OBJECT_ID(N'tempdb..#Audit_TRG_PROLO', N'U') IS NOT NULL   
DROP TABLE #Audit_TRG_PROLO


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Declaration of Local Variables
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--declare @PERIOD1 datetime 
declare @PERIOD2 nvarchar(20)
declare @PERIOD3 nvarchar(20)
declare @Srcbatchid int;
declare @ReportPeriod nvarchar(30);
set @ReportPeriod =Substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2) + '-'+ substring(convert(nvarchar(20), @PERIOD1, 101),4,2) 
--set @PERIOD1 = '20181101' ; 
set @PERIOD2 = convert(nvarchar(20), @PERIOD1, 101)
set @PERIOD3 = substring(convert(nvarchar(20), @PERIOD1, 101),7,4) + '0'+ substring(convert(nvarchar(20), @PERIOD1, 101),1,2)
Select @Srcbatchid = ISNULL(max(batchid),1000) from [Audit].[Audit_Batchtable]  

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Source query:  To extract the RI Premium from the RDU table 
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
		isnull(RDU.l10,'null')  as l10, 
		RDU.Journalsource, 
		CAST(Sum(AMOUNT) AS decimal(20,2)) as AmtinUSD, 
		CAST(Sum(OTHERAMOUNT) AS decimal(20,2)) as Amt, 
		Getdate() as 'LoadDate',
		'9999-12-31 00:00:00.000' as 'EndDate' 
   into #Audit_SRC_PROLO
   from ( 
		  
		  select RDC.GD1,RDC.mbu, RDC.l01,  RDC.l02, RDC.l03, RDC.l06, RDC.l07 ,isnull(L10,'null') as L10, 'PROLO' as Journalsource
		  
		  --TRAN_AMT_USD,RDC.TRN_AMT 
		   ,((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRAN_AMT_USD * -1
                           ELSE RDC.TRAN_AMT_USD
                      END, 0) ) AS DECIMAL(15, 3))) * 1) AS AMOUNT
			,((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRN_AMT * -1
                           ELSE RDC.TRN_AMT
                      END, 0) ) AS DECIMAL(15, 3))) * 1) AS OTHERAMOUNT
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT   MPD
			left outer join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC ON RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW MCE ON RDC.CLM_SECT_OID = MCE.BE_ID
			INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT ON MT.BE_ID = RDC.POSTING_DAY__OID
			LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 ON ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AP ON MPD.PLCY_NBR = AP.PLCY_NBR
			LEFT OUTER JOIN DM_DataStandard.SunGL.BusinessTypeMap BTM ON BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE COLLATE Latin1_General_CI_AI		
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG ARF ON ARF.BE_ID = RDC.AMOUNT_RETAINED_FLAG_OID
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR = AP.PLCY_NBR COLLATE Latin1_General_CI_AI
			INNER JOIN [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map ON LE_Map.LegalEntityCode = RDC.TRANSACTION_INS_CD  COLLATE Latin1_General_CI_AI
				   AND LE_Map.BranchCode = CASE WHEN ISNULL(AP.AwwFlag, 'N') = 'Y' AND AP.MasterAffiliateFlag IN ('A', 'S' ) 
												THEN APAE.AFFILIATE_BRANCH_CD 
												ELSE MPD.BRANCH_CD END COLLATE Latin1_General_CI_AI
		  where RDC.CLM_TXN_HDR LIKE 'PROCEDE-RIP%' 
			AND MCE.CLM_MSTR_REF <> '-9999'
			AND MCE.CLM_SECT <> '$NOOID'
			and MCE.CLAIM_SOURCE <> 'iVOS'
			AND ACT2.END_DATE = '12/31/9999'
			AND ACT2.CLM_MVMT_TYP2_CD <> '-9999'
			AND ARF.BE_NAME = 'Not Retained'
			AND ARF.END_DATE = '12/31/9999'
			AND MT.MONTH_OF_YEAR_CODE = CAST(Month(@PERIOD1) AS VARCHAR(6))
			AND MT.YEAR__NAME = CAST(Year(@PERIOD1) AS VARCHAR(6))
		    and (RDC.TRAN_AMT_USD ! = 0 or RDC.TRN_AMT != 0)
			AND CASE WHEN ACT2.BE_NAME  in ('Legal Expenses','Defense Expenses','Litigation Expenses','Indemnity Expenses erode limit' )  THEN 'Allocated Loss Adj. Expenses'
					 WHEN ACT2.BE_NAME  in ('Subrogation','Salvage')  THEN 'Indemnity'
					 ELSE ACT2.BE_NAME
					 END = 'Indemnity'


		union all

		SELECT	 replace(isNULL(GD1,''),'DRAGON','IVOS') GD1
				,RDC.MBU 
				,isNULL(L01,'')	L01
				,isNULL(L02,'')	L02
				,isNULL(L03,'')	L03
				,isNULL(L06,'') L06
				,isNULL(L07,'')	L07
				,isNULL(L10,'')	L10
				,'PROLO' as Journalsource
				,CAST((ISNULL(CASE When ACT2.BE_NAME in ( 'Subrogation','Salvage') Then RDC.TRAN_AMT_USD * -1 Else RDC.TRAN_AMT_USD End,0)) AS DECIMAL(15,3))  AS AMOUNT, -- Use TRN_AMT Instead
				 CAST((ISNULL(CASE When ACT2.BE_NAME in ( 'Subrogation','Salvage') Then RDC.TRN_AMT * -1 Else RDC.TRN_AMT End,0)) AS DECIMAL(15,3))  AS OTHERAMOUNT -- Use TRN_AMT Instead			

		From	
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				
				Inner Join	EDW_PREPROD.dbo.MAP_CLM_EDW MCE
					on	MPD.BE_ID = MCE.MSTR_PLCY_PARENT
				Left Outer Join  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
					on	RDC.CLM_SECT_OID = MCE.BE_ID		
				Inner Join EDW_PREPROD.dbo.MAP_TIME MT		
					ON	MT.BE_ID = RDC.POSTING_DAY__OID
				Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
					on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
				Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
					on	ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
                Inner Join  DM_DataStandard.SunGL.LegalEntityMap LE_Map
					on LE_Map.EdwLegalEntityCode = RDC.TRANSACTION_INS_CD   Collate Latin1_General_CI_AI -- MPD.INSRD_CD
				LEFT OUTER  JOIN Accounting.dbo.MBU_LegalEntity_Map_V6 b
					on LE_Map.LegalEntityCode = b.V4_LEGAL_ENTITY
--AWW Logic Tables
				Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
					ON MPD.PLCY_NBR = AP.PLCY_NBR				
				Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
					on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
				Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
					on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
		WHERE 
				 MT.MONTH_OF_YEAR_CODE = CAST(Month(@PERIOD1) AS VARCHAR(6))
			AND MT.YEAR__NAME = CAST(Year(@PERIOD1) AS VARCHAR(6))
		--and RDC.CLM_TXN_HDR Like 'DCPRI%'
			and RDC.CLM_TXN_HDR Like 'PROCEDE-RIP%'
			and RDC.CLM_PD_RI_USD <> 0
			And MCE.CLAIM_SOURCE = 'iVOS'
		--and ACT2.BE_NAME in ('Subrogation','Salvage')
			And MCE.CLM_MSTR_REF <> '-9999'
			And MCE.CLM_SECT <> '$NOOID'
			And	ACT2.END_DATE = '12/31/9999' 
			And	ACT2.CLM_MVMT_TYP2_CD <> '-9999'
			AND LE_Map.LegalEntityCode IN ('DSI','DNA','AWU','NUI','AUR','ARM')
				AND CASE WHEN ACT2.BE_NAME  in ('Legal Expenses','Defense Expenses','Litigation Expenses','Indemnity Expenses erode limit' )  THEN 'Allocated Loss Adj. Expenses'
					 WHEN ACT2.BE_NAME  in ('Subrogation','Salvage')  THEN 'Indemnity'
					 ELSE ACT2.BE_NAME
					 END = 'Indemnity'
					 
	union all 

			SELECT	 replace(isNULL(GD1,''),'DRAGON','IVOS') GD1
				,RDC.MBU 
				,isNULL(L01,'')	L01
				,isNULL(L02,'')	L02
				,isNULL(L03,'')	L03
				,isNULL(L06,'') L06
				,isNULL(L07,'')	L07
				,isNULL(L10,'')	L10
				,'PROLO' as Journalsource
				,CAST((ISNULL(CASE When ACT2.BE_NAME in ( 'Subrogation','Salvage') Then RDC.TRAN_AMT_USD * -1 Else RDC.TRAN_AMT_USD End,0)) AS DECIMAL(15,3))  AS AMOUNT, -- Use TRN_AMT Instead
				 CAST((ISNULL(CASE When ACT2.BE_NAME in ( 'Subrogation','Salvage') Then RDC.TRN_AMT * -1 Else RDC.TRN_AMT End,0)) AS DECIMAL(15,3))  AS OTHERAMOUNT -- Use TRN_AMT Instead		

		From	
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				--Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
				--DM_DataStandard.SunGL.LegalEntityMap LE_Map
				--	on LE_Map.LegalEntityCode = MPD.INSRD_CD Collate Latin1_General_CI_AI
				--	And LE_Map.BranchCode = MPD.BRANCH_CD Collate Latin1_General_CI_AI	
				Inner Join	EDW_PREPROD.dbo.MAP_CLM_EDW MCE
					on	MPD.BE_ID = MCE.MSTR_PLCY_PARENT
				Left Outer Join  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
					on	RDC.CLM_SECT_OID = MCE.BE_ID		
				Inner Join EDW_PREPROD.dbo.MAP_TIME MT		
					ON	MT.BE_ID = RDC.POSTING_DAY__OID
				Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
					on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
				Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2
					on	ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
--AWW Logic Tables
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
		ON MPD.PLCY_NBR = AP.PLCY_NBR				
	Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	

					Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
					--DM_DataStandard.SunGL.LegalEntityMap LE_Map
						on LE_Map.LegalEntityCode = RDC.TRANSACTION_INS_CD  Collate Latin1_General_CI_AI -- MPD.INSRD_CD
						And LE_Map.BranchCode = Case
									When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD  
									Else MPD.BRANCH_CD 	
						END 			Collate Latin1_General_CI_AI					
			
	WHERE 
			
		 MT.MONTH_OF_YEAR_CODE = CAST(Month(@PERIOD1) AS VARCHAR(6))
		AND MT.YEAR__NAME = CAST(Year(@PERIOD1) AS VARCHAR(6))

		--and RDC.CLM_TXN_HDR Like 'DCPRI%'
		and RDC.CLM_TXN_HDR Like 'PROCEDE-RIP%'
--and ACT2.BE_NAME in ('Subrogation','Salvage')
		and RDC.CLM_PD_RI_USD <> 0
		And MCE.CLAIM_SOURCE = 'iVOS'
		And MCE.CLM_MSTR_REF <> '-9999'
		And MCE.CLM_SECT <> '$NOOID'
		And	ACT2.END_DATE = '12/31/9999' 
		And	ACT2.CLM_MVMT_TYP2_CD <> '-9999'
AND LE_Map.SunGLLegalEntityCode NOT IN ('DSI','DNA','AWU','NUI','AUR','ARM','DCS','DPR','DCI','DCT')
	AND CASE WHEN ACT2.BE_NAME  in ('Legal Expenses','Defense Expenses','Litigation Expenses','Indemnity Expenses erode limit' )  THEN 'Allocated Loss Adj. Expenses'
					 WHEN ACT2.BE_NAME  in ('Subrogation','Salvage')  THEN 'Indemnity'
					 ELSE ACT2.BE_NAME
					 END = 'Indemnity'

) RDU
	inner join Audit.Audit_lookup_table lk on 
		RDU.GD1 = lk.sourcesystem COLLATE Latin1_General_CI_AI 
	and RDU.Journalsource = lk.journalsource
  group by lk.AccountingtreatmentId, lk.AccountCode, RDU.GD1, RDU.mbu, RDU.l01,  RDU.l02, RDU.l03, RDU.l06, RDU.l07 , L10, RDU.Journalsource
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
	into #Audit_TRG_PROLO  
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
	 AND A.JournalSource = B.JournalSource
	 where period = @PERIOD3	
	   and a.JournalSource = 'PROLO'  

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
	  AND A.JournalSource = B.JournalSource
	 where period = @PERIOD3	 
	  and a.JournalSource = 'PROLO' 
		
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
	   inner join  #Audit_SRC_PROLO B 
			  on a.Report_period = b.Report_period
			 and a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS  
		where a.enddate = '9999-12-31 00:00:00.000' 
			
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----Delete the older data from [Audit].[Audit_Sourcetable]   
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		 ;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Sourcetable] A 
		where exists (
			Select 1 from #Audit_SRC_PROLO B 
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
----Insert the data from the latest execution to the table [Audit].[Audit_Sourcetable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	Insert	into [Audit].[Audit_Sourcetable]
	Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amt, AmtinUSD, 
			getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	  from	#Audit_SRC_PROLO  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Move the old data to the table [Audit].[Audit_Targettable_archive]  table for future reference
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	   Insert into [Audit].[Audit_Targettable_archive]
	 Select distinct a.Report_Period,	a.AccountingTreatmentId,	a.AccountCode,	a.SourceSystem,	a.Legalentity,	a.L01,	a.L02,	a.L03,	a.L06,	a.L07,	a.L10,	a.JournalSource, a.Amount,	
					 a.ReportingAmount_3,	a.otheramount, a.LoadDate,	getdate() as Enddate, a.batchid
	 	from [Audit].[Audit_Targettable] A 
	   inner join  #Audit_TRG_PROLO  B 
			  on a.AccountingTreatmentId = b.AccountingTreatmentId 
			 and a.Sourcesystem = b.Sourcesystem COLLATE SQL_Latin1_General_CP1_CI_AS 
			 And a.Journalsource = b.Journalsource COLLATE SQL_Latin1_General_CP1_CI_AS 
			 and a.Report_period = b.Report_period
			 and a.Accountcode = b.Accountcode COLLATE SQL_Latin1_General_CP1_CI_AS 
		where a.enddate = '9999-12-31 00:00:00.000'
	

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the old data from the current tables
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	;with ctetemp as 
	( 
	Select *  from [Audit].[Audit_Targettable] A 
		where exists (
			Select 1 from #Audit_TRG_PROLO  B 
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
--Insert the data from the latest execution to the table [Audit].[Audit_Targettable]   -- EDW data
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  Insert into [Audit].[Audit_Targettable]
	 Select	Report_Period, AccountingtreatmentId, AccountCode, SourceSystem, LegalEntity, l01, l02, l03, l06, l07, l10, Journalsource ,Amount, ReportingAmount_3, OtherAmount, 
	  getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate, (cast(@Srcbatchid as int) + 1) as BatchId 
	    from #Audit_TRG_PROLO  
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Insert the batchid details to the BATCH_Table
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	Insert into [Audit].[Audit_Batchtable]  
	Select	distinct (@Srcbatchid + 1) as BatchId, @ReportPeriod, 'PROLO' AS Journalsource  , getdate() as LoadStartDate, '9999-12-31 00:00:00.000' as Enddate 
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Delete the temp tables
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	DROP TABLE #Audit_SRC_PROLO
	DROP TABLE #Audit_TRG_PROLO 
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- End
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

END TRY
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch

