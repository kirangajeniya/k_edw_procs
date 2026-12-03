-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_US_CAT_Key_OC



-- sp_IBNR_QuarterlyAllocation_US_CAT_Key_OC 'DRAGON','2018003',0  -- 1730
CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyAllocation_US_CAT_Key_OC]
	@PolicySource VARCHAR(50),
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_US_CAT_Key
	**		Desc:	Allocation process for US CAT 
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2011	Gray Eastaugh	Initial verstion
	**		01/13/2013	Gray Eastaugh	Addition of Participant code	
	**		03/12/2013	Gray Eastaugh	Addition of solvency 2 code
	**		03/26/2013  Gray Eastaugh	Removal of proc template to prevent locking on ETL
	**		06/25/2013  Max Gluzman		Updated for AWW
			09/19/2013	Gray Eastaugh	Additions for Assured and Risk Location Country
			03/18/2014	Gray Eastaugh	Additions participant name and TransactionLob, insert to history table
			07/18/2014	Gray Eastaugh	Change to use new combined history direct table
			10/31/2014	Gray Eastaugh	Change to include Loss/ALAE fields for report writer needs
			11/14/2014  Gray Eastaugh	AdhocAllocation addition / rewrite of messy sub-selects that were killing the speed
			12/15/2014	Gray Eastaugh	Bermuda re-org addition for USBusinessType
			03/24/2015	Gray Eastaugh	Addition of new Energy lob codes for Dragon Canada Energy
			04/23/2015	Gray Eastaugh   Change to Key version table
			05/22/2015  Gray Eastaugh	Update for Bermuda US CAT to be run in US CAT proc
			06/15/2015	Gray Eastaugh	Update to use partition switching
			10/15/2015	Gray Eastaugh	Update to include GL6 fields and original currency
			10/26/2015	Gray Eastaugh	Update to fix L04 for Cats
			03/17/2016	Gray Eastaugh	Update to exclude Ceded Policy/Participants from Ceded IBNR allocation (As per Allan)
			09/21/2016	Gray Eastaugh	Update to exclude XOL treaty from ceded IBNR allocation (Per Jim P)
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			2017-12-15	Gray Eastaugh	Update to add LLYBDA to the US Cat stream
			2018-02-12	Gray Eastaugh	Update to include ceded policy number as an optional component of the allocation for 'special' targeted treaty allocations
	******************************************************************************/

BEGIN

-- US CAT IBNR PROCESS

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Create temp list of ADJ table
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJ
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP     
	WHERE      
		T5.PolicySource=@PolicySource 
		AND T5.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')
		AND ISNULL(T5.CededPolicyNumber,'Uncoded')='Uncoded'

-- Target allocation to specific ceded policy numbers
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		T5.CededPolicyNumber,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO	-- select * from
		#tmpADJCededPolicy
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP     
	WHERE      
		T5.PolicySource=@PolicySource 
		AND T5.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')
		AND ISNULL(T5.CededPolicyNumber,'Uncoded')<>'Uncoded'



PRINT 'Start EP:' +  CAST(GETDATE() as VARCHAR(100)) 

SELECT
	@Period as SunPeriod,
	PolicySource,
	[Policy Number] as PolicyNumber,
	YEAR([Inception Date]) as PolicyYear,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE Earn.ActuarialLOB 
	END COLLATE database_default as ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END  as Sun_T1_Code,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR([Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END as StateCode,
	FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY)  ELSE CAST(0 as MONEY) END TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE 
		WHEN AssumedDirectFlag='Assumed' THEN 'A'
		WHEN AssumedDirectFlag='Direct' THEN 'D'
		ELSE AssumedDirectFlag 
	END as AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
	[Participant Code] as ParticipantCode,
	CededPolicyNumber,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
 	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '') as AssuredCountry,
	ISNULL(RiskLocationCountry,'') as RiskLocationCountry,
	LOB_CD as TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
INTO
	#IBNR_Current_WorkTable_US_CAT
FROM
	EARNINGS.dbo.TBL_EP_GP Earn INNER JOIN
	#tmpADJ ADJ 
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		YEAR(Earn.[Accounting Period Date])=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.RiskLocationStateCode  COLLATE DATABASE_DEFAULT
		LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ResMap ON Earn.FinProdGroup=ResMap.FINANCIAL_PRODUCT_GRP	 COLLATE DATABASE_DEFAULT
WHERE 
	PolicySource=@PolicySource
	AND AccountingPeriod <= @Period_ITD
	AND earn.TransactionREVCD='PRM'
GROUP BY
	PolicySource,
	[Policy Number],
	YEAR([Inception Date]),
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE Earn.ActuarialLOB 
	END COLLATE database_default,
	Earn.TransactionInsurerCode,
	TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END,
	YEAR([Accounting Period Date]),
	TransactionASLOB,
	CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN AssumedDirectFlag='Direct' THEN 'D' 
		ELSE AssumedDirectFlag END,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END,
	Earn.FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1),
	CatCode,
	[Participant Code],
	CededPolicyNumber,
	solvency_II_regulatory_key,
	ISNULL([Assured Country], ''),
	ISNULL(RiskLocationCountry,'')	,
	LOB_CD,
	Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR,
	OriginalCurrencyCode,
	MBU,
	L01, 
	L02,
	L03,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1


	DELETE #IBNR_Current_WorkTable_US_CAT WHERE EarnPremUSD=0 AND EarnCededPremUSD=0


-- Targetted Ceded Policy 

SELECT
	@Period as SunPeriod,
	PolicySource,
	[Policy Number] as PolicyNumber,
	YEAR([Inception Date]) as PolicyYear,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE Earn.ActuarialLOB 
	END COLLATE database_default as ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END  as Sun_T1_Code,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR([Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END as StateCode,
	FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY)  ELSE CAST(0 as MONEY) END TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE 
		WHEN AssumedDirectFlag='Assumed' THEN 'A'
		WHEN AssumedDirectFlag='Direct' THEN 'D'
		ELSE AssumedDirectFlag 
	END as AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
	[Participant Code] as ParticipantCode,
	Earn.CededPolicyNumber,
 	0 as EarnPremUSD,
 	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '') as AssuredCountry,
	ISNULL(RiskLocationCountry,'') as RiskLocationCountry,
	LOB_CD as TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OriginalCurrencyCode AS OrigCurCode,
	0 AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
INTO
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
FROM
	EARNINGS.dbo.TBL_EP_GP Earn INNER JOIN
	#tmpADJCededPolicy ADJ 
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		YEAR(Earn.[Accounting Period Date])=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.RiskLocationStateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = Earn.CededPolicyNumber
		LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ResMap ON Earn.FinProdGroup=ResMap.FINANCIAL_PRODUCT_GRP	 COLLATE DATABASE_DEFAULT
WHERE 
	PolicySource=@PolicySource
	AND AccountingPeriod <= @Period_ITD
	AND earn.TransactionREVCD='PRM'
GROUP BY
	PolicySource,
	[Policy Number],
	YEAR([Inception Date]),
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE Earn.ActuarialLOB 
	END COLLATE database_default,
	Earn.TransactionInsurerCode,
	TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END,
	YEAR([Accounting Period Date]),
	TransactionASLOB,
	CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN AssumedDirectFlag='Direct' THEN 'D' 
		ELSE AssumedDirectFlag END,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END,
	Earn.FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1),
	CatCode,
	[Participant Code],
	Earn.CededPolicyNumber,
	solvency_II_regulatory_key,
	ISNULL([Assured Country], ''),
	ISNULL(RiskLocationCountry,'')	,
	LOB_CD,
	Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR,
	OriginalCurrencyCode,
	MBU,
	L01, 
	L02,
	L03,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1

	DELETE #IBNR_Current_WorkTable_US_CAT_CededPolicyNumber WHERE EarnCededPremUSD=0



PRINT 'End EP:' +  CAST(GETDATE() as VARCHAR(100)) 


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
	DELETE #IBNR_Current_WorkTable_US_CAT FROM
		#IBNR_Current_WorkTable_US_CAT T1 LEFT OUTER JOIN
		#tmpADJ ADJ ON 
			T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
			T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
			T1.CatCode=ADJ.CatCode collate database_default AND
			T1.StateCode=ADJ.StateCode collate database_default AND
			T1.TransactionASLOB=ADJ.ASLOB collate database_default
	WHERE
		ADJ.Adj_Qtr_Accident_Year is null


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------


UPDATE 
	#IBNR_Current_WorkTable_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode 
WHERE
	CedEx.AllocationSource LIKE '%US CAT%'			

-- Specific ceded policy  

UPDATE 
	#IBNR_Current_WorkTable_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
WHERE
	CedEx.AllocationSource LIKE '%US CAT%'			
	AND CedEx.TransactionInsurerCode='All'
	AND CedEx.ParticipantCode = 'All'

---- End ceded allocation exclusions
		
-- Regular Allocation excluding the special targetted ceded policies	
	SELECT 
		PolicySource,
		ActuarialLob,
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		SUM(EarnPremUSD) as GroupEarnedPremUSD,
		SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
	INTO
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT
	FROM
		#IBNR_Current_WorkTable_US_CAT
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode

	UPDATE 
		#IBNR_Current_WorkTable_US_CAT
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB


-- Target allocation specific to the ceded policies we want


	SELECT 
		PolicySource,
		ActuarialLob,
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber,
		0 as GroupEarnedPremUSD,
		SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
	INTO  -- select * from #IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber order by 1,2,3,4,5,6 
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber
	FROM
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber

	UPDATE 
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB AND
			ISNULL(T1.CededPolicyNumber,'Uncoded')=T2.CededPolicyNumber


-- Remove any records from the table that are not part of the CAT allocation
DELETE #IBNR_Current_WorkTable_US_CAT WHERE CatCode IS NULL


---------------------------------------------------------
-- Bermuda specific
---------------------------------------------------------
	SELECT DISTINCT 
		PolicySource,
		Adj_Qtr_Accident_Year,
		Insurer AS InsurerCode, 
		Adj_Qtr_Branch AS BranchCode, 
		Adj_Qtr_Reserve_Group,
		CatCode,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJBDA
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP     
	WHERE      
		T5.PolicySource=@PolicySource 
		AND T5.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')

	SELECT DISTINCT
		CatCode
	INTO 
		#CatBDA
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT 
	WHERE
		PolicySource=@PolicySource
		AND adj_qtr_Period=@Period_ITD
		AND ISNULL(Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
		AND ISNULL(Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')


PRINT 'Start BDA EP:' +  CAST(GETDATE() as VARCHAR(100)) 

SELECT
	@Period as SunPeriod,
	ADJ.PolicySource,
	[Policy Number] as PolicyNumber,
	YEAR([Inception Date]) as PolicyYear,
	Earn.ActuarialLOB COLLATE database_default AS ActuarialLob,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END  as Sun_T1_Code,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR([Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END as StateCode,
	FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY)  ELSE CAST(0 as MONEY) END TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE 
		WHEN AssumedDirectFlag='Assumed' THEN 'A'
		WHEN AssumedDirectFlag='Direct' THEN 'D'
		ELSE AssumedDirectFlag 
	END as AssumedDirectFlag,
	CAST(ADJ.CatCode as VARCHAR(20)) as CatCode,
	[Participant Code] as ParticipantCode,
	CededPolicyNumber,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
 	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '') as AssuredCountry,
	ISNULL(RiskLocationCountry,'') as RiskLocationCountry,
	LOB_CD as TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
INTO
	#IBNR_Current_WorkTable_US_CAT_BDA
FROM
	#tmpADJBDA ADJ INNER JOIN
	EARNINGS.dbo.TBL_EP_GP Earn
		ON 
		ADJ.Adj_Qtr_Reserve_Group=Earn.ActuarialLob COLLATE database_default
		AND ADJ.Adj_Qtr_Accident_Year=YEAR(Earn.[Accounting Period Date])
		AND ADJ.InsurerCode=Earn.TransactionInsurerCode COLLATE database_default
		AND ADJ.BranchCode=Earn.TransactionBranchCode COLLATE database_default
		AND ADJ.PolicySource=Earn.PolicySource  COLLATE database_default
WHERE 
	AccountingPeriod <= @Period_ITD
	and ISNULL(AwwFlag,'N')='N'
	AND Earn.TransactionREVCD='PRM'
GROUP BY
	ADJ.PolicySource,
	[Policy Number],
	YEAR([Inception Date]),
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default,
	Earn.ActuarialLOB COLLATE database_default ,
	Earn.TransactionInsurerCode,
	TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END,
	YEAR([Accounting Period Date]),
	TransactionASLOB,
	CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN AssumedDirectFlag='Direct' THEN 'D' 
		ELSE AssumedDirectFlag END,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END,
	Earn.FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1),
	ADJ.CatCode,
	[Participant Code],
	CededPolicyNumber,
	solvency_II_regulatory_key,
	ISNULL([Assured Country], ''),
	ISNULL(RiskLocationCountry,'')	,
	LOB_CD,
	Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR,
	OriginalCurrencyCode,
	MBU,
	L01, 
	L02,
	L03,
	L05,
	L06, 
	L07,
	L08,
	L09,
	L10,
	GD1

PRINT 'End BDA EP:' +  CAST(GETDATE() as VARCHAR(100)) 

DELETE #IBNR_Current_WorkTable_US_CAT_BDA WHERE EarnPremUSD=0 AND EarnCededPremUSD=0


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
DELETE #IBNR_Current_WorkTable_US_CAT_BDA FROM
	#IBNR_Current_WorkTable_US_CAT_BDA T1 LEFT OUTER JOIN
	(SELECT * FROM IBNR.dbo.Adjustments_Qtr_US_CAT ADJ 
		WHERE 
			Adj_Qtr_Period=@Period_ITD 
			AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
			AND ISNULL(Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
			AND ISNULL(Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')
	) ADJ ON 
		T1.PolicySource=ADJ.PolicySource collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate database_default
WHERE
	ADJ.Adj_Qtr_Accident_Year is null
		



-- Added at 2015/06 allocation due to weird codings of these policies between earnings and policy table - excluding until they can be sorted out in EDW
DELETE #IBNR_Current_WorkTable_US_CAT_BDA WHERE PolicyNumber IN ('P001016','P001207','P000277','P001094','P000332','P001154','P000445','P001233','P001270','P001083','P000409',
'P000289','P001011','P001254','P000398','P000075','P000268','P001009','P001687/001','P001686/001','P001819/001','P000190','P000157','P000162','P000184','P000143','P000567','P000151',
'P000732','P000161','P000122','P000217','P000621/002','P005086/002','P007382/001','P000681/008')
-------------------------------------------------------------
--- END Addition for Bermuda to remove problem policies
-------------------------------------------------------------


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------
UPDATE 
	#IBNR_Current_WorkTable_US_CAT_BDA 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_US_CAT_BDA Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode 
WHERE
	CedEx.AllocationSource LIKE '%US CAT%'			

-- END Ceded allocation Exclusions


	
SELECT 
	PolicySource,
	ActuarialLob,
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA
FROM
	#IBNR_Current_WorkTable_US_CAT_BDA
GROUP BY
	PolicySource,
	ActuarialLOB,	
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode

UPDATE 
	#IBNR_Current_WorkTable_US_CAT_BDA
SET
	GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
FROM
	#IBNR_Current_WorkTable_US_CAT_BDA T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA T2 ON
		T1.PolicySource=T2.PolicySource AND
		T1.ActuarialLOB=T2.ActuarialLOB AND
		T1.AccidentYear=T2.AccidentYear AND
		T1.CatCode=T2.CatCode AND
		T1.TransactionInsurerCode=t2.TransactionInsurerCode AND
		T1.TransactionBranchCode=t2.TransactionBranchCode 


-- Remove any records from the table that are not part of the CAT allocation
DELETE #IBNR_Current_WorkTable_US_CAT_BDA WHERE CatCode IS NULL

-- Update the L04 to match the Cat Code
UPDATE 
	#IBNR_Current_WorkTable_US_CAT_BDA
SET 
	L04=L4
FROM
	#IBNR_Current_WorkTable_US_CAT_BDA MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default


UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET 
	L04=L4
FROM
	#IBNR_Current_WorkTable_US_CAT MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default

UPDATE 
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET 
	L04=L4
FROM
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default



UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


UPDATE 
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 



UPDATE 
	#IBNR_Current_WorkTable_US_CAT_BDA
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


-- OC Calculation
UPDATE 
	#IBNR_Current_WorkTable_US_CAT 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	#IBNR_Current_WorkTable_US_CAT_BDA 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END


--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	#IBNR_Current_WorkTable_US_CAT_BDA
SET	
	L03=L3_Lookup.L3
FROM #IBNR_Current_WorkTable_US_CAT_BDA Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


UPDATE
	#IBNR_Current_WorkTable_US_CAT
SET	
	L03=L3_Lookup.L3
FROM #IBNR_Current_WorkTable_US_CAT Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


-- ALAE/LOSS UPDATE FOR US Stat Reporting Fields	
-- Loss Picks for Genius US
IF @PolicySource='GENIUS' 
BEGIN
	UPDATE 
		#IBNR_Current_WorkTable_US_CAT
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.Sun_T1_Code=T2.LossPickT1Code collate database_default AND
			T1.Sun_T2_code=T2.LossPickT2Code collate database_default
	WHERE
		LossPickSource='GENIUS US' 
		AND T2.LossPickEndPeriod='9999/12'
END

-- Loss Picks for Dragon  

IF @PolicySource='DRAGON'
BEGIN
	UPDATE 
		#IBNR_Current_WorkTable_US_CAT
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.FinProdGroup=T2.LossPickFinProdGroup collate database_default
	WHERE
		LossPickSource='DRAGON'
		AND T2.LossPickEndPeriod='9999/12'
END

-- Canada specfic loss picks
UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
WHERE
	LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
	AND T2.LossPickEndPeriod='9999/12'

-- Override specfic loss picks 
UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
WHERE
	LossPickSource='OVERRIDE' 
	AND T2.LossPickEndPeriod='9999/12'



SELECT * INTO #IBNR_Current_WorkTable_US_CAT_Combined FROM 
#IBNR_Current_WorkTable_US_CAT  UNION ALL 
SELECT * FROM #IBNR_Current_WorkTable_US_CAT_BDA
UNION ALL 
SELECT * FROM #IBNR_Current_WorkTable_US_CAT_CededPolicyNumber


DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='US Cat'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'USCAT' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_USCAT_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_USCAT_IN
		DROP CONSTRAINT IBNR_History_Swap_USCAT_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_USCAT_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_USCAT_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_USCAT_OUT



PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_USCAT_IN
	(
		PartitionKey,
		SunPeriod, 
		AllocationSourceID, 
		PolicySourceID, 
		PolicyNumber, 
		CededPolicyNumberID, 
		ActuarialLOBID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID, 
		SunT2CodeID, 
		FinProdGroupID,
		AssumedDirectFlag, 
		PolicyYear, 
		TransactionASLOBID, 
		StateCodeID, 
		TransactionICP, 
		TransactionICPFlag, 
		AccidentYear, 
		Sol2Key, 
		AwwFlag, 
		AssuredCountryID, 
		RiskLocationCountryID, 
		TransactionLobID, 
		ParticipantID, 
		OnShoreFlagID, 
		CatAllocation, 
		CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		AdhocAllocationFlag,
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GrossIbnrOrigCur,
		CededIbnrOrigCur
	)
	SELECT
		@PartitionKey,
		@Period AS SunPeriod, 
		@AllocationSourceID, 
		PolicySourceID, 
		PolicyNumber, 
		MapCedPol.CededPolicyID, 
		ActLob.ActuarialLOBID, 
		Insurer.TransactionInsurerID, 
		Branch.TransactionBranchID, 
		SunT1.SunT1CodeID, 
		SunT2.SunT2CodeID, 
		MapFinProd.FinProdGroupID,
		AssumedDirectFlag, 
		PolicyYear, 
		ASLOB.TransactionASLOBID, 
		MapState.StateCodeID, 
		TransactionICP, 
		TransactionICPFlag, 
		AccidentYear, 
		Sol2Key, 
		'N' AS AwwFlag, 
		AsrdCountry.CountryID AS AssuredCountryID, 
		RiskCountry.CountryID AS RiskLocationCountryID, 
		LOB.TransactionLobID, 
		MapPart.ParticipantID, 
		MapOnShore.OnShoreFlagID, 
		1 AS CatAllocation, 
		CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		@AdhocAllocationFlag,
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GrossIbnrOrigCur,
		CededIbnrOrigCur
	FROM
		#IBNR_Current_WorkTable_US_CAT_Combined Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup  COLLATE database_default  
	WHERE
		GrossIBNR<>0 or CededIBNR<>0



-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
 	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 

-- The partition for US cat isn't specfic to a policy source so both Dragon and Genius exist on the same partition
-- we need to ensure any existing US CAT allocations on the OUT partition as included in the swap IN table as well	
	DECLARE @PolicySource_Inclusion TINYINT
	IF @PolicySource='GENIUS'
		BEGIN
			SELECT @PolicySource_Inclusion=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource='DRAGON'
		END
	IF @PolicySource='DRAGON'
		BEGIN
			SELECT @PolicySource_Inclusion=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource='GENIUS'
		END		

	INSERT INTO
		IBNR.work.IBNR_History_Swap_USCAT_IN
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			CededPolicyNumberID, 
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			FinProdGroupID,
			AssumedDirectFlag, 
			PolicyYear, 
			TransactionASLOBID, 
			StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			AccidentQuarter, 
			AccidentMonth, 
			PolicyQuarter, 
			PolicyMonth, 
			Sol2Key, 
			AwwFlag, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			TransactionLobID, 
			ParticipantID, 
			OnShoreFlagID, 
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
			LossPercentage,
			AlaePercentage,
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededLOSSIBNR,
			CededALAEIBNR,
			MBU,
			L01, 
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			OrigCurCode,
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		)
		SELECT
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			CededPolicyNumberID, 
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			FinProdGroupID,
			AssumedDirectFlag, 
			PolicyYear, 
			TransactionASLOBID, 
			StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			AccidentQuarter, 
			AccidentMonth, 
			PolicyQuarter, 
			PolicyMonth, 
			Sol2Key, 
			AwwFlag, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			TransactionLobID, 
			ParticipantID, 
			OnShoreFlagID, 
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
			LossPercentage,
			AlaePercentage,
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededLOSSIBNR,
			CededALAEIBNR,
			MBU,
			L01, 
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			OrigCurCode,
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		FROM
			work.IBNR_History_Swap_USCAT_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion
			OR 
			PolicySourceID=@PolicySource_Inclusion
	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	



	ALTER TABLE work.IBNR_History_Swap_USCAT_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 
	PRINT 'END US CAT Partition Switch:' +  CAST(GETDATE() as VARCHAR(100)) 

	-- Empty the swap table to free up space
--	TRUNCATE TABLE work.IBNR_History_Swap_GeniusUS_OUT

/*



DECLARE @AllocationSourceID TINYINT
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='US CAT'

DECLARE @PolicySourceID TINYINT
SELECT @PolicySourceID=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource=@PolicySource

PRINT 'Start Delete:' +  CAST(GETDATE() as VARCHAR(100)) 
DELETE IBNR.dbo.IBNR_History_Direct_Detail_Key WHERE SunPeriod=@Period AND AllocationSourceID=@AllocationSourceID AND PolicySourceID=@PolicySourceID AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
PRINT 'END Delete:' +  CAST(GETDATE() as VARCHAR(100)) 


PRINT 'Start Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.dbo.IBNR_History_Direct_Detail_Key
	(
		SunPeriod, 
		AllocationSourceID, 
		PolicySourceID, 
		PolicyNumber, 
		CededPolicyNumberID, 
		ActuarialLOBID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID, 
		SunT2CodeID, 
		AssumedDirectFlag, 
		PolicyYear, 
		TransactionASLOBID, 
		StateCodeID, 
		TransactionICP, 
		TransactionICPFlag, 
		AccidentYear, 
		Sol2Key, 
		AwwFlag, 
		AssuredCountryID, 
		RiskLocationCountryID, 
		FinProdGroupID,
		TransactionLobID, 
		ParticipantID, 
		CatAllocation, 
		CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		AdhocAllocationFlag,
		AlaePercentage,
		LossPercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededLossIBNR
	)
	SELECT
		@Period AS SunPeriod, 
		@AllocationSourceID, 
		@PolicySourceID, 
		PolicyNumber, 
		MapCedPol.CededPolicyID, 
		ActLob.ActuarialLOBID, 
		Insurer.TransactionInsurerID, 
		Branch.TransactionBranchID, 
		SunT1.SunT1CodeID, 
		SunT2.SunT2CodeID, 
		AssumedDirectFlag, 
		PolicyYear, 
		ASLOB.TransactionASLOBID, 
		MapState.StateCodeID, 
		TransactionICP, 
		TransactionICPFlag, 
		AccidentYear, 
		Sol2Key, 
		'N' AS AwwFlag, 
		AsrdCountry.CountryID AS AssuredCountryID, 
		RiskCountry.CountryID AS RiskLocationCountryID, 
		MapFinProd.FinProdGroupID,
		LOB.TransactionLobID, 
		MapPart.ParticipantID, 
		1 AS CatAllocation, 
		CatCode AS CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		@AdhocAllocationFlag,
		AlaePercentage,
		LossPercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededLossIBNR
	FROM
		#IBNR_Current_WorkTable_US_CAT_Combined Main LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup  COLLATE database_default 
	WHERE
		GrossIBNR<>0 or CededIBNR<>0
*/

PRINT 'End Insert:' +  CAST(GETDATE() as VARCHAR(100)) 


END	
						


