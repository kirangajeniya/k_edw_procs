-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC_Refactor

 
-- [sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC_Refactor] '2024006',0
 CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC
	**		Desc:	add description here
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/11/2013	Gray Eastaugh	Initial version
			08/01/2013	Gray Eastaugh	Addition of assured country and risk location country
			03/13/2014	Gray Eastaugh	Addition of OnShoreFlag and TEMP tables, added insert to History table
			09/22/2014	Gray Eastaugh	Change to use new combined history table
			11/19/2014	Gray Eastaugh	Addition of ALAE/LOSS and Adhoc
			12/15/2014	Gray Eastaugh	Bermuda re-org addition for usbusinesstype
			03/25/2014  Gray Eastaugh	Addition of new ENER lob codes for Dragon energy
			04/23/2015  Gray Eastaugh	Changes to use new Key history table 
			06/15/2015	Gray Eastaugh	Changes to use partition switching for speed gains
			10/20/2015	Gray Eastaugh	Update to include GL6 and original currency fields
			07/18/2016	Gray Eastaugh	Update for ALAE null percentages
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			11/08/2024	Infosys			Modified the SP to optimize the execution time and create permanent table
	******************************************************************************/

		
BEGIN

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

DECLARE @LastDayPeriod DATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) as DATETIME))-1


--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Aww INT'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN


TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_INT_AWW;


-- Create detailed allocation table - based on Policy Source and Allocation Type
INSERT INTO [work].[IBNR_Current_WorkTable_INT_AWW] WITH (TABLOCK)
SELECT
	@Period as SunPeriod,
	@Period_ITD as Period,	
	PolicySource,
	[Policy Number] as PolicyNumber,
	YEAR(EARN.[Inception Date]) as PolicyYear,
	DATEPART(q,EARN.[Inception Date]) as PolicyQuarter,
	MONTH(EARN.[Inception Date]) as PolicyMonth,
	Earn.ActuarialLOB collate database_default   as ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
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
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	DATEPART(q,Earn.[Accounting Period Date]) as AccidentQuarter,
	MONTH(Earn.[Accounting Period Date]) as AccidentMonth,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN NULL ELSE RiskLocationStateCode END as StateCode,
	ISNULL(Earn.FinProdGroup,'Uncoded') as FinProdGroup,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(CAST(TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END as TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE Earn.AssumedDirectFlag 
		END as AssumedDirectFlag,
	SUM([Earned Premium (USD)]) as EarnPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR ,
	[Participant Code] as ParticipantCode,
	solvency_II_regulatory_key as Sol2Key,
	ISNULL(Earn.AwwFlag,'N') as AwwFlag,
	isnull(Earn.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
	isnull([AFFILIATE_BRANCH_CD],'-9999')as [AFFILIATE_BRANCH_CD],
	isnull([AFFILIATE_DEPT_CD],'-9999') as [AFFILIATE_DEPT_CD],
	isnull([AFFILIATE_GL_T1CODE],'-9999') as [AFFILIATE_GL_T1CODE],
	ISNULL([Assured Country], 'Uncoded') as AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') as RiskLocationCountry	,
	LOB_CD as TransactionLob,
	ISNULL(SIF_OIF ,'Uncoded') as OnShoreFlag,
	CededPolicyNumber,
	CAST(null as DECIMAL(5,4)) as AlaePercentage,
	CAST(null as DECIMAL(5,4)) as LossPercentage,
	CAST(null as MONEY) as GrossLossIBNR,
	CAST(null as MONEY) as GrossAlaeIBNR,
	CAST(null as MONEY) as CededLossIBNR,
	CAST(null as MONEY) as CededAlaeIBNR,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default as PropCasFlag,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	YEAR(Earn.[Accounting Period Date]) AS L04,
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
	--Added by Robert Chamberlain
	,CAST(RPTCURR1_CD AS VARCHAR(5)) AS Rpt1CurCode
	,CAST(0 as FLOAT) as GrossIbnrRpt1Cur 
	,CAST(0 as FLOAT) as CededIbnrRpt1Cur 
-- Removed temp table and added permanent table (IBNR Refactor)
--INTO
--	#IBNR_Current_WorkTable_INT_AWW
FROM  
	EARNINGS.dbo.TBL_EP_GP Earn (NOLOCK)  LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL  (NOLOCK) ON Earn.[Policy Number]=ATT_POL.PLCY_NBR collate database_default
WHERE 
	AccountingPeriod <= @Period_ITD AND
	--ISNULL(Earn.AwwFlag,'N') ='Y' AND
	Earn.AwwFlag ='Y' AND
	BranchGroup<>'USA'
	AND TransactionREVCD='PRM'
GROUP BY
	PolicySource,
	[Policy Number],
	YEAR(EARN.[Inception Date]),
	DATEPART(q,EARN.[Inception Date]),
	MONTH(EARN.[Inception Date]),
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END,
	Earn.ActuarialLOB  COLLATE DATABASE_DEFAULT,
	TransactionInsurerCode,
	TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END ,
	YEAR(Earn.[Accounting Period Date]),
	DATEPART(q,Earn.[Accounting Period Date]),
	MONTH(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE Earn.AssumedDirectFlag END,
	CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN NULL ELSE RiskLocationStateCode END,
	ISNULL(Earn.FinProdGroup,'Uncoded') ,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(CAST(TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END,
	LEFT(EARN.transactionICPFlag,1) ,
	[Participant Code],
	solvency_II_regulatory_key,
	isnull(Earn.AwwFlag,'N'), 
	isnull(Earn.MasterAffiliateFlag,'-9999'),
	isnull([AFFILIATE_BRANCH_CD],'-9999'),
	isnull([AFFILIATE_DEPT_CD],'-9999'),
	isnull([AFFILIATE_GL_T1CODE],'-9999'),
	ISNULL([Assured Country], 'Uncoded'),
	ISNULL(RiskLocationCountry,'Uncoded'),
	LOB_CD ,
	ISNULL(SIF_OIF ,'Uncoded')	,
	CededPolicyNumber,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default, 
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
	GD1,
	RPTCURR1_CD
	
END


SELECT 
	ActuarialLob,
	AccidentYear,
	CAST(0 as FLOAT) as Adj_Qtr_Gross_IBNR,
	CAST(0 as FLOAT) as Adj_Qtr_Ceded_IBNR,
	SUM(EarnPremUSD) as GroupEarnedPremUSD, 
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_INT_AWW
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_AWW Earn  (NOLOCK)
GROUP BY
	ActuarialLob,
	AccidentYear

UPDATE 
	#IBNR_Current_WorkTable_GroupEarnings_INT_AWW
SET
	Adj_Qtr_Gross_IBNR=ADJ.Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR=ADJ.Adj_Qtr_Ceded_IBNR
FROM
	#IBNR_Current_WorkTable_GroupEarnings_INT_AWW T1 INNER JOIN
	IBNR.dbo.Adjustments_Qtr_AWW ADJ ON T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default
	AND ADJ.Adj_Qtr_Period=@Period_ITD
	AND ADJ.MasterRegion='INT'
	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
-- Removed where clause and added to join condition (IBNR Refactor)
--WHERE
--	ADJ.Adj_Qtr_Period=@Period_ITD
--	AND ADJ.MasterRegion='INT'
--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
	

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_AWW
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_GrossIBNR=Adj_Qtr_Gross_IBNR,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD,
	GroupTotal_CededIBNR=Adj_Qtr_Ceded_IBNR
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_AWW T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_INT_AWW  T2 
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_AWW
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM 
	IBNR.work.IBNR_Current_WorkTable_INT_AWW


--added by robert Chamberlain
 -- RPT Curr Calculation
 UPDATE Main
	 
SET 
	 GrossIbnrRpt1Cur = GrossIBNR / ExchangeRate
	,CededIbnrRpt1Cur = CededIBNR / ExchangeRate
	
FROM IBNR.work.IBNR_Current_WorkTable_INT_AWW Main
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FXRpt 
ON LEFT(@Period,4) + '/' + RIGHT(@Period,2)  = FXRpt.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS--may need to use exchangeratedate instead
AND Main.Rpt1CurCode=FXRpt.ISOCode COLLATE DATABASE_DEFAULT

-- OC Calculation
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_AWW 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,

	GrossIbnrOrigCur=CASE WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN GrossIbnrRpt1Cur
						  WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
						  ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN CededIbnrRpt1Cur
						  WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
						  ELSE 0 END


-- ALAE/LOSS UPDATE FOR US Stat Reporting Fields	
-- Loss Picks for Genius US
--Replacing @format_preiod variable to @Period_ITD (IBNR Refactor)  
--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

	SELECT 
		LossPickFinProdGroup AS FinProdGroup,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_Dragon 
	FROM 
		IBNR.dbo.LossPick (NOLOCK)
	WHERE 
		@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		--Replacing @format_preiod variable to @Period_ITD (IBNR Refactor)  
		--@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Dragon'

	SELECT 
		LossPickT1Code AS SunT1Code, 
		LossPickT2Code AS SunT2Code,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_GeniusUS 
	FROM 
		IBNR.dbo.LossPick (NOLOCK)
	WHERE 
		@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		--Replacing @format_preiod variable to @Period_ITD (IBNR Refactor)  
		--@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Genius US'

	-- Actuarial Lob, Policy and Override Based Loss Picks
	SELECT 
		LossPickSource,
		ActuarialLob,
		YearOfAccount,
		PolicyNumber,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_ActLob
	FROM 
		IBNR.dbo.LossPick (NOLOCK)
	WHERE 
		@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		--Replacing @format_preiod variable to @Period_ITD (IBNR Refactor)  
		--@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('AWW','CANADA','OVERRIDE','LLOYDS OVERRIDE','POLICY')



		-- Dragon/Finprod related Loss Picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_INT_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode INNER JOIN
			#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup
			AND PolicySource='DRAGON' 
			AND USA=1
		-- Removed where clause and added to join condition (IBNR Refactor)
		--WHERE
		--	PolicySource='DRAGON' 
		--	AND USA=1

		-- Genius US related Loss Picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_INT_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode 
			AND PolicySource='GENIUS' AND TransactionBranchCode NOT IN ('BDA','BERMUDA') -- Exclude the Bermuda branches as they still use INT loss picks
			AND USA=1 INNER JOIN
			#LossPick_GeniusUS LP ON Main.Sun_T1_Code=LP.SunT1Code AND Main.Sun_T2_Code=LP.SunT2Code
		-- Removed where clause and added to join condition (IBNR Refactor)
		--WHERE
		--	PolicySource='GENIUS' AND TransactionBranchCode NOT IN ('BDA','BERMUDA') -- Exclude the Bermuda branches as they still use INT loss picks
		--	AND USA=1

		-- Canada specific Loss Picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_INT_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode INNER JOIN
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND LP.LossPickSource IN ('CANADA')
				AND USA=1
		-- Removed where clause and added to join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='CANADA'
		--	AND USA=1

		-- Override actuarial lob loss picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_INT_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode INNER JOIN
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND LP.LossPickSource='OVERRIDE'
				AND USA=1
		-- Removed where clause and added to join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='OVERRIDE'
		--	AND USA=1

		-- Override policy loss picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_INT_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode INNER JOIN
			#LossPick_ActLob LP 
				ON Main.PolicyNumber=LP.PolicyNumber
				AND LP.LossPickSource='POLICY'
				AND USA=1
		-- Removed where clause and added to join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='POLICY'
		--	AND USA=1
		

/*
	UPDATE 
		#IBNR_Current_WorkTable_INT_AWW
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_INT_AWW T1 INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.Sun_T1_Code=T2.LossPickT1Code collate database_default AND
			T1.Sun_T2_code=T2.LossPickT2Code collate database_default
	WHERE
		T1.Policysource='GENIUS' AND
		LossPickSource='GENIUS US' 
		AND T2.LossPickEndPeriod='9999/12'

-- Loss Picks for Dragon  
	UPDATE 
		#IBNR_Current_WorkTable_INT_AWW
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_INT_AWW T1 INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.FinProdGroup=T2.LossPickFinProdGroup collate database_default
	WHERE
		T1.Policysource='DRAGON' and 
		LossPickSource='DRAGON'
		AND T2.LossPickEndPeriod='9999/12'

-- Canada specfic loss picks
UPDATE 
	#IBNR_Current_WorkTable_INT_AWW
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_INT_AWW T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
WHERE
	LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
	AND T2.LossPickEndPeriod='9999/12'

-- Override specfic loss picks 
UPDATE 
	#IBNR_Current_WorkTable_INT_AWW
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_INT_AWW T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
WHERE
	LossPickSource in ('OVERRIDE','AWW')
	AND T2.LossPickEndPeriod='9999/12'
*/

DECLARE @MasterRegionID TINYINT
SELECT @MasterRegionID=RegionID FROM IBNR.map.Region WHERE Region='INT'

--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Aww INT'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'AwwINT' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_AwwINT_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_AwwINT_IN
		DROP CONSTRAINT IBNR_History_Swap_AwwINT_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_AwwINT_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_AwwINT_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_AwwINT_OUT



PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_AwwINT_IN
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
		PropCasFlag	 ,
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
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		MasterRegionID ,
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
		CededIbnrOrigCur,
		Rpt1CurCode,
		GrossIbnrRpt1Cur, 
		CededIbnrRpt1Cur 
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
		AccidentQuarter, 
		AccidentMonth, 
		PolicyQuarter, 
		PolicyMonth, 
		Sol2Key, 
		'Y' AS AwwFlag, 
		AsrdCountry.CountryID AS AssuredCountryID, 
		RiskCountry.CountryID AS RiskLocationCountryID, 
		LOB.TransactionLobID, 
		MapPart.ParticipantID, 
		MapOnShore.OnShoreFlagID, 
		PropCasFlag,
		0 AS CatAllocation, 
		'' AS CatCode,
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
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		@MasterRegionID AS MasterRegion ,		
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
		CededIbnrOrigCur,
		Rpt1CurCode,
		GrossIbnrRpt1Cur, 
		CededIbnrRpt1Cur
	FROM
		IBNR.work.IBNR_Current_WorkTable_INT_AWW Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore ON Main.OnShoreFlag=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup
	WHERE
		GrossIBNR<>0 or CededIBNR<>0

--Update Last Build Date for workperiod reload check
UPDATE 
	IBNR.admin.LastBuild 
SET 
	LastBuildDate= GETDATE()
WHERE
	AllocationSourceID=@AllocationSourceID
	and AdhocAllocationFlag = @AdhocAllocationFlag

-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 


	INSERT INTO
		IBNR.work.IBNR_History_Swap_AwwINT_IN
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
			PropCasFlag,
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
			MasterAffiliateFlag ,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegionID ,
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
			CededIbnrOrigCur,
			Rpt1CurCode,
			GrossIbnrRpt1Cur, 
			CededIbnrRpt1Cur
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
			PropCasFlag,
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
			MasterAffiliateFlag ,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegionID ,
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
			CededIbnrOrigCur,
			Rpt1CurCode,
			GrossIbnrRpt1Cur, 
			CededIbnrRpt1Cur
		FROM
			work.IBNR_History_Swap_AwwINT_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	



	ALTER TABLE work.IBNR_History_Swap_AwwINT_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

	-- Empty the swap table to free up space
--	TRUNCATE TABLE work.IBNR_History_Swap_AwwINT_OUT






/*
DECLARE @AllocationSourceID TINYINT 
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Aww INT'

DECLARE @MasterRegionID TINYINT 
SELECT @MasterRegionID=RegionID FROM IBNR.map.Region WHERE Region='INT'

DELETE IBNR.dbo.IBNR_History_Direct_Detail_Key WHERE SunPeriod=@Period AND AllocationSourceID=@AllocationSourceID AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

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
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		MasterRegionID ,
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
		PropCasFlag
	)
	SELECT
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
		'Y' AS AwwFlag, 
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		@MasterRegionID ,
		AsrdCountry.CountryID AS AssuredCountryID, 
		RiskCountry.CountryID AS RiskLocationCountryID, 
		LOB.TransactionLobID, 
		MapPart.ParticipantID, 
		MapOnShore.OnShoreFlagID, 
		0 AS CatAllocation, 
		'' AS CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		@AdhocAllocationFlag,
		PropCasFlag
	FROM
		#IBNR_Current_WorkTable_INT_AWW Main LEFT OUTER JOIN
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
		IBNR.map.OnShoreFlag MapOnShore ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default   LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup
	WHERE
		GrossIBNR<>0 or CededIBNR<>0

PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
*/




END
