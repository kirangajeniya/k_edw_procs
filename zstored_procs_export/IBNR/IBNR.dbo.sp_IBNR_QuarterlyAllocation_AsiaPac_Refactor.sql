-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_AsiaPac_Refactor


-- sp_IBNR_QuarterlyAllocation_AsiaPac_Refactor '2022006',0

CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_AsiaPac_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_AsiaPac_Refactor
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2019-10-16	Gray Eastaugh	Initial version
			2020-05-25	Gray Eastaugh	Update to include Genius Labuan in AsiaPac stream
			2021-04-26	Gray Eastaugh	Update to include Rpt Currency Allocations and 
										create USD allocated amounts based on reporting currency allocations
										and current month FX rate
			2021-10-13	Gray Eastaugh	Remove reference to USD as finance and actuarial have determined only reporting and 
										original currency to be used for AHK, ASC, AOZ (ALB will remain USD)
			-- SD-182200_grayeastaugh_Replace_IBNR_Balance_AsiaPac_Part2
			2022-06-27	Gray Eastaugh	Fix Labuan USD ceded allocation
			2023-05-05  Rochamberlain   SD-211740 implement new OC & USD methodology. Selecting into temp tables instead of updating to improve performance
			2024-11-05  Infosys         Modified SP as part of optimization and Created Permanent table 
	******************************************************************************/
BEGIN

-- GROSS IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Determine the Act Lobs that are relevant for this allocation
SELECT 
	Adj_Qtr_Reserve_Group AS ActuarialLob,
	Adj_Qtr_Accident_Year AS AccidentYear,
	Rpt1CurCode AS Rpt1CurCode,
	Adj_Qtr_Gross_IBNR AS GroupTotal_GrossIBNR_RPT,
	Adj_Qtr_Ceded_IBNR AS GroupTotal_CededIBNR_RPT
	/*	CASE WHEN SRC.Rpt1CurCode='USD' THEN Adj_Qtr_Gross_IBNR ELSE   Adj_Qtr_Gross_IBNR * fx.ExchangeRate END  as GroupTotal_GrossIBNR_USD,
	CASE WHEN  SRC.Rpt1CurCode='USD' THEN Adj_Qtr_Ceded_IBNR ELSE  Adj_Qtr_Ceded_IBNR * fx.ExchangeRate END AS GroupTotal_CededIBNR_USD
	*/	
INTO -- select * from 
	 #ActuarialIBNR
FROM
	IBNR.dbo.Adjustments_Qtr  SRC 	(NOLOCK)
	/*LEFT JOIN
	EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX 
		ON SRC.Adj_Qtr_Period=FX.JoinMonth
		AND SRC.Rpt1CurCode=FX.ISOCode COLLATE DATABASE_DEFAULT
*/
WHERE
	Region='AsiaPac'
	AND Adj_Qtr_Period=@Period_ITD 
	AND (Adj_Qtr_Gross_IBNR<>0 OR Adj_Qtr_Ceded_IBNR<>0)
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag


CREATE NONCLUSTERED COLUMNSTORE INDEX idxTempPolBranch ON #ActuarialIBNR (ActuarialLob,AccidentYear,Rpt1CurCode)

PRINT 'Start Main Earn:' +  CAST(GETDATE() AS VARCHAR(100)) 
-- Create detailed allocation table - based on Policy Source and Allocation Type drop table #IBNR_Current_WorkTable_Asia

--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='AsiaPac'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN
		--Added logic to check whether the Index exist priviously and drop Index to create newly in further steps in SP(IBNR Refactor)
IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_ActLob_AsiaPac')
		DROP INDEX IDX_ActLob_AsiaPac ON [work].[IBNR_Current_WorkTable_AsiaPac];

	TRUNCATE TABLE [IBNR].[work].[IBNR_Current_WorkTable_AsiaPac];

	INSERT INTO [IBNR].[work].[IBNR_Current_WorkTable_AsiaPac] WITH (TABLOCK)
	SELECT
	@Period  AS [SunPeriod],
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber,
	Earn.PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Earn.Sun_T1_Code,
	Earn.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag ,
	SUM(Earn.EarnPremUSD) AS EarnPremUSD,
	SUM(Earn.EarnPremRpt1) AS EarnPremRpt1,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedPremRpt1Cur,
	CAST(ActIBNR.GroupTotal_GrossIBNR_RPT AS FLOAT) AS GroupTotal_GrossIBNR_RPT,
	--CAST(ActIBNR.GroupTotal_GrossIBNR_USD as FLOAT) as GroupTotal_GrossIBNR_USD,
	CAST(0 AS FLOAT) AS GrossRatio,
	CAST(0 AS FLOAT) AS GrossIBNR ,
	SUM(Earn.EarnCededPremUSD) AS EarnCededPremUSD,
	SUM(Earn.EarnCededPremRpt1) AS EarnCededPremRpt1,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedCededPremRrpt1Cur,
	CAST(ActIBNR.GroupTotal_CededIBNR_RPT AS FLOAT) AS GroupTotal_CededIBNR_RPT,	
	--CAST(ActIBNR.GroupTotal_CededIBNR_USD as FLOAT) as GroupTotal_CededIBNR_USD,	
	CAST(0 AS FLOAT) AS CededRatio,
	CAST(0 AS FLOAT) AS CededIBNR,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,	
	Earn.OrigCurCode,
	SUM(Earn.EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(Earn.EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	Earn.MBU,
	Earn.L01, 
	Earn.L02, 
	Earn.L03,
	Earn.AccidentYear AS L04,
	Earn.L05,
	Earn.L06, 
	Earn.L07,
	Earn.L08,
	Earn.L09,
	Earn.L10,
	Earn.GD1,
	Earn.GD8,
	Earn.Rpt1CurCode,
	CAST(0 AS FLOAT) AS GrossIbnrOrigCur ,
	CAST(0 AS FLOAT) AS CededIbnrOrigCur,
	CAST(0 AS FLOAT) AS GrossIbnrRpt1Cur,
	CAST(0 AS FLOAT) AS CededIbnrRpt1Cur
	--Created a Permanent table in place of temporary table (IBNR Refactor)
--INTO	-- select * from  drop table #IBNR_Current_WorkTable_Asia
--	#IBNR_Current_WorkTable_Asia
FROM  
	IBNR.work.EarnedPremiumSummary Earn 
	INNER JOIN #ActuarialIBNR ActIBNR
		ON Earn.TransactionInsurerCode IN ('AWLB','AWOZ','AWAS','AWSP') 
		AND Earn.AwwFlag <>'Y' 
		and Earn.ActuarialLOB=ActIBNR.ActuarialLob COLLATE DATABASE_DEFAULT
		AND Earn.AccidentYear=ActIBNR.AccidentYear 
		AND Earn.Rpt1CurCode=ActIBNR.Rpt1CurCode

	--Replaced Where clause in Join condition (IBNR Refactor)
--WHERE 
--	Earn.TransactionInsurerCode IN ('AWLB','AWOZ','AWAS','AWSP') AND Earn.AwwFlag <>'Y'
GROUP BY
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber,
	Earn.PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Earn.Sun_T1_Code,
	Earn.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag ,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,	
	Earn.OrigCurCode,
	Earn.MBU,
	Earn.L01, 
	Earn.L02, 
	Earn.L03,
	Earn.L05,
	Earn.L06, 
	Earn.L07,
	Earn.L08,
	Earn.L09,
	Earn.L10,
	Earn.GD1,
	Earn.GD8,
	Earn.Rpt1CurCode,	
	CAST(ActIBNR.GroupTotal_GrossIBNR_RPT AS FLOAT) ,
	CAST(ActIBNR.GroupTotal_CededIBNR_RPT AS FLOAT)
--  CAST(ActIBNR.GroupTotal_GrossIBNR_USD as FLOAT) ,
--  CAST(ActIBNR.GroupTotal_CededIBNR_USD as FLOAT) 
HAVING
	SUM(earn.EarnPremUSD)<>0 OR SUM(earn.EarnCededPremUSD)<>0 OR SUM(earn.EarnPremRpt1)<>0 OR SUM(earn.EarnCededPremRpt1)<>0
	End

		
--DELETE #IBNR_Current_WorkTable_Asia WHERE (EarnPremUSD<>0 AND EarnPremRpt1=0) OR (EarnCededPremUSD<>0 AND EarnCededPremRpt1=0)
ELSE IF @ForceRebuild=0
	BEGIN
		UPDATE WK
		SET WK.GroupTotal_CededIBNR_RPT= ActIBNR.GroupTotal_CededIBNR_RPT,
			wk.groupTotal_GrossIBNR_RPT=ActIBNR.groupTotal_GrossIBNR_RPT
		FROM IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] WK
		INNER JOIN #ActuarialIBNR ActIBNR
			ON WK.ActuarialLOB=ActIBNR.ActuarialLob COLLATE DATABASE_DEFAULT
			AND WK.AccidentYear=ActIBNR.AccidentYear 
			AND WK.Rpt1CurCode=ActIBNR.Rpt1CurCode
			and WK.GroupTotal_CededIBNR_RPT<> ActIBNR.GroupTotal_CededIBNR_RPT  
			and wk.groupTotal_GrossIBNR_RPT  <> ActIBNR.groupTotal_GrossIBNR_RPT
	END

	--Renamed Index from tmp_ActLob to ActLob_Asia as the temporary table is replaced with Permanent table (IBNR Refactor)
	--Added logic to check whether Index exists or not and if not to create the Index (IBNR Refactor)
	IF NOT EXISTS (SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_ActLob_AsiaPac')
CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_ActLob_AsiaPac ON IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] (ActuarialLob,AccidentYear,Rpt1CurCode,OrigCurCode) 


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------
UPDATE 
	IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0,
	EarnCededPremRpt1=0
FROM
	IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON CedEx.AllocationSource LIKE '%AsiaPac%' and Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
	--Replaced Where clause in Join condition (IBNR Refactor)
--WHERE
--	CedEx.AllocationSource LIKE '%AsiaPac%'			

-- END Ceded allocation Exclusions

-- DROP TABLE #IBNR_Current_WorkTable_GroupEarnings_Asia
SELECT 
	ActuarialLob,
	AccidentYear,
	Rpt1CurCode,
	SUM(EarnPremUSD) AS GroupEarnedPremUSD,
	SUM(Earn.EarnPremRpt1) AS GroupEarnPremRpt1,
	SUM(EarnCededPremUSD) AS GroupEarnedCededPremUSD ,
	SUM(Earn.EarnCededPremRpt1) AS GroupEarnedCededPremRpt1
INTO	
	#IBNR_Current_WorkTable_GroupEarnings_Asia
FROM
	IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] Earn 
GROUP BY
	ActuarialLob,
	AccidentYear,
	Rpt1CurCode

CREATE NONCLUSTERED COLUMNSTORE INDEX idx_GE ON #IBNR_Current_WorkTable_GroupEarnings_Asia (ActuarialLob,AccidentYear,Rpt1CurCode)

--Rochamberlain replacing this update with a temp table to improve performance
--UPDATE 
--	Main
--SET
--	GroupTotal_EarnedPremRpt1Cur = CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedPremUSD ELSE T2.GroupEarnPremRpt1 END ,
--	GroupTotal_EarnedCededPremRrpt1Cur =CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedCededPremUSD ELSE T2.GroupEarnedCededPremRpt1 END  ,
--	GrossRatio=CASE 
--					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupEarnedPremUSD AS FLOAT) 
--					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 AS FLOAT)/CAST(GroupEarnPremRpt1 AS FLOAT) 
--					ELSE 0 
--				END,
--	CededRatio=CASE 
--					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupEarnedCededPremUSD AS FLOAT) 
--					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 AS FLOAT)/CAST(GroupEarnedCededPremRpt1 AS FLOAT) 
--					ELSE 0 
--				END,
--	GrossIBNR= CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupEarnedPremUSD AS FLOAT) ELSE 0 END * CAST(Main.GroupTotal_GrossIBNR_RPT AS FLOAT),
--	CededIBNR= CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupEarnedCededPremUSD AS FLOAT) ELSE 0 END * CAST(main.GroupTotal_CededIBNR_RPT AS FLOAT),
--	GrossIbnrRpt1Cur= CASE WHEN T2.GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 AS FLOAT)/CAST(T2.GroupEarnPremRpt1 AS FLOAT) ELSE 0 END * CAST(GroupTotal_GrossIBNR_RPT AS FLOAT),
--	CededIbnrRpt1Cur= CASE WHEN T2.GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 AS FLOAT)/CAST(T2.GroupEarnedCededPremRpt1 AS FLOAT) ELSE 0 END * CAST(GroupTotal_CededIBNR_RPT AS FLOAT)
--FROM
--	#IBNR_Current_WorkTable_Asia Main INNER JOIN
--	#IBNR_Current_WorkTable_GroupEarnings_Asia  T2 
--	ON Main.ActuarialLOB=t2.ActuarialLOB AND Main.AccidentYear=t2.AccidentYear AND Main.Rpt1CurCode=T2.Rpt1CurCode

SELECT
	PolicySource,
	PolicyNumber,
	CededPolicyNumber,
	PolicyYear,
	Main.ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Main.AccidentYear,
	TransactionASLOB,
	StateCode,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag ,
	EarnPremUSD,
	EarnPremRpt1,
	CAST(CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedPremUSD ELSE T2.GroupEarnPremRpt1 END AS FLOAT) AS GroupTotal_EarnedPremRpt1Cur,
	CAST(GroupTotal_GrossIBNR_RPT AS FLOAT) AS GroupTotal_GrossIBNR_RPT,
	--CAST(ActIBNR.GroupTotal_GrossIBNR_USD as FLOAT) as GroupTotal_GrossIBNR_USD,
	CAST(CASE 
					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupEarnedPremUSD AS FLOAT) 
					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 AS FLOAT)/CAST(GroupEarnPremRpt1 AS FLOAT) 
					ELSE 0 
				END AS FLOAT) AS GrossRatio,

	CAST(CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupEarnedPremUSD AS FLOAT) ELSE 0 END * CAST(Main.GroupTotal_GrossIBNR_RPT AS FLOAT) AS FLOAT) AS GrossIBNR ,

	EarnCededPremUSD,
	EarnCededPremRpt1,
	CAST(CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedCededPremUSD ELSE T2.GroupEarnedCededPremRpt1 END AS FLOAT) AS GroupTotal_EarnedCededPremRrpt1Cur,
	CAST(GroupTotal_CededIBNR_RPT AS FLOAT) AS GroupTotal_CededIBNR_RPT,	
	--CAST(ActIBNR.GroupTotal_CededIBNR_USD as FLOAT) as GroupTotal_CededIBNR_USD,	
	CAST(CASE 
					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupEarnedCededPremUSD AS FLOAT) 
					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 AS FLOAT)/CAST(GroupEarnedCededPremRpt1 AS FLOAT) 
					ELSE 0 
				END AS FLOAT) AS CededRatio,

	CAST(CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupEarnedCededPremUSD AS FLOAT) ELSE 0 END * CAST(main.GroupTotal_CededIBNR_RPT AS FLOAT) AS FLOAT) AS CededIBNR,

	ParticipantCode,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,	
	OrigCurCode,
	EarnPremOrigCur,
	EarnCededPremOrigCur,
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
	GD8,
	Main.Rpt1CurCode,
	CAST(0 AS FLOAT) AS GrossIbnrOrigCur ,
	CAST(0 AS FLOAT) AS CededIbnrOrigCur,

	CAST(CASE WHEN T2.GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 AS FLOAT)/CAST(T2.GroupEarnPremRpt1 AS FLOAT) ELSE 0 END * CAST(GroupTotal_GrossIBNR_RPT AS FLOAT) AS FLOAT) AS GrossIbnrRpt1Cur,
	CAST(CASE WHEN T2.GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 AS FLOAT)/CAST(T2.GroupEarnedCededPremRpt1 AS FLOAT) ELSE 0 END * CAST(GroupTotal_CededIBNR_RPT AS FLOAT) AS FLOAT) AS CededIbnrRpt1Cur

INTO #IBNR_Current_WorkTable_Asia_Calc
FROM  IBNR.[work].[IBNR_Current_WorkTable_AsiaPac] Main
INNER JOIN #IBNR_Current_WorkTable_GroupEarnings_Asia  T2 
ON Main.ActuarialLOB=t2.ActuarialLOB 
AND Main.AccidentYear=t2.AccidentYear 
AND Main.Rpt1CurCode=T2.Rpt1CurCode

CREATE NONCLUSTERED COLUMNSTORE INDEX tmp_ActLob ON #IBNR_Current_WorkTable_Asia_Calc (ActuarialLob,AccidentYear,Rpt1CurCode,OrigCurCode)

-- Default the USD values into reporting currency values for reporting currency=USD
UPDATE 
	#IBNR_Current_WorkTable_Asia_Calc
SET
	GrossIbnrRpt1Cur=GrossIBNR,
	CededIbnrRpt1Cur=CededIBNR
WHERE 
	Rpt1CurCode='USD'

-- commented out by Rochamberlain to implement new OC & USD update methodology below
---- OC Calculation
--UPDATE 
--	#IBNR_Current_WorkTable_Asia
--SET 
--	GrossIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' AND EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' AND EarnPremRpt1 <>0 THEN (GrossIbnrRpt1Cur/EarnPremRpt1) * EarnPremOrigCur 
--						ELSE 0 
--					 END, 
--	CededIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' AND  EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' AND  EarnCededPremRpt1<>0 THEN (CededIbnrRpt1Cur/EarnCededPremRpt1) * EarnCededPremOrigCur 
--						ELSE 0 
--					END

	
--Added by Rochamberlain to implement new OC & USD methodology
-- OC Calculation
DECLARE @FXDate VARCHAR(8)
SELECT @FXDate = MAX(ExchangeRateDate)
FROM EDW_Preprod.dbo.LOOKUP_GENIUS_CURRENCYRATES (NOLOCK)
WHERE REPLACE(ExchangeRateDate,'/','0') <= @Period 
 
SELECT * INTO #Currency_Rates
FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES (NOLOCK)
WHERE ExchangeRateDate = @FXDate


SELECT
	PolicySource,
	PolicyNumber,
	CededPolicyNumber,
	PolicyYear,
	Main.ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Main.AccidentYear,
	TransactionASLOB,
	StateCode,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag ,
	EarnPremUSD,
	EarnPremRpt1,
	CAST(GroupTotal_EarnedPremRpt1Cur AS FLOAT) AS GroupTotal_EarnedPremRpt1Cur,
	CAST(GroupTotal_GrossIBNR_RPT AS FLOAT) AS GroupTotal_GrossIBNR_RPT,
	--CAST(ActIBNR.GroupTotal_GrossIBNR_USD as FLOAT) as GroupTotal_GrossIBNR_USD,
	CAST(GrossRatio AS FLOAT) AS GrossRatio,

	CAST(CASE WHEN Main.Rpt1CurCode <> 'USD'  THEN (GrossIbnrRpt1Cur * FXRpt.ExchangeRate) ELSE GrossIBNR END AS FLOAT) AS GrossIBNR ,

	EarnCededPremUSD,
	EarnCededPremRpt1,
	CAST(GroupTotal_EarnedCededPremRrpt1Cur AS FLOAT) AS GroupTotal_EarnedCededPremRrpt1Cur,
	CAST(GroupTotal_CededIBNR_RPT AS FLOAT) AS GroupTotal_CededIBNR_RPT,	
	--CAST(ActIBNR.GroupTotal_CededIBNR_USD as FLOAT) as GroupTotal_CededIBNR_USD,	
	CAST(CededRatio AS FLOAT) AS CededRatio,

	CAST(CASE WHEN Main.Rpt1CurCode <> 'USD' THEN (CededIbnrRpt1Cur * FXRpt.ExchangeRate) ELSE CededIBNR END AS FLOAT) AS CededIBNR,

	ParticipantCode,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,	
	OrigCurCode,
	EarnPremOrigCur,
	EarnCededPremOrigCur,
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
	GD8,
	Main.Rpt1CurCode,


	--Original Logic with case added for HKD,SGD,AUD
	CASE WHEN Rpt1CurCode='USD' AND EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
		 WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN GrossIbnrRpt1Cur
		 WHEN Rpt1CurCode<>'USD' AND EarnPremRpt1 <>0 THEN (GrossIbnrRpt1Cur/EarnPremRpt1) * EarnPremOrigCur 
		 ELSE 0 
		 END AS GrossIbnrOrigCur,

	CASE WHEN Rpt1CurCode='USD' AND  EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
		 WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN CededIbnrRpt1Cur
		 WHEN Rpt1CurCode<>'USD' AND  EarnCededPremRpt1<>0 THEN (CededIbnrRpt1Cur/EarnCededPremRpt1) * EarnCededPremOrigCur 
		 ELSE 0 
		 END AS CededIbnrOrigCur,

	CAST(GrossIbnrRpt1Cur AS FLOAT) AS GrossIbnrRpt1Cur,
	CAST(CededIbnrRpt1Cur AS FLOAT) AS CededIbnrRpt1Cur

INTO #IBNR_Current_WorkTable_Asia_Final
FROM  #IBNR_Current_WorkTable_Asia_Calc Main

LEFT JOIN #Currency_Rates FXRpt 
ON Main.Rpt1CurCode=FXRpt.ISOCode COLLATE DATABASE_DEFAULT



--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='AsiaPac'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'AsiaPac' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_AsiaPac_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_AsiaPac_IN
		DROP CONSTRAINT IBNR_History_Swap_AsiaPac_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_AsiaPac_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_AsiaPac_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_AsiaPac_OUT


PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO 
	IBNR.work.IBNR_History_Swap_AsiaPac_IN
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
		CatAllocation, 
		CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		AdhocAllocationFlag,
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
		GD8,
		OrigCurCode,
		GrossIbnrOrigCur,
		CededIbnrOrigCur,
		Rpt1CurCode,
		GrossIbnrRpt1Cur,
		CededIbnrRpt1Cur
	) -- declare @adhocallocationflag INT=0, @PartitionKey int=1,@Period VARCHAR(10)='TEST',@AllocationSourceID INT =13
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
		0 AS CatAllocation, 
		'' AS CatCode,
		EarnPremUSD, 
		EarnCededPremUSD, 
		GrossIBNR, 
		CededIBNR, 
		@AdhocAllocationFlag,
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
		GD8,
		OrigCurCode,
		GrossIbnrOrigCur,
		CededIbnrOrigCur,
		Rpt1CurCode,
		GrossIbnrRpt1Cur,
		CededIbnrRpt1Cur
	FROM
		#IBNR_Current_WorkTable_Asia_Final Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer (NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch (NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default INNER JOIN
		IBNR.map.ActuarialLob ActLob (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default INNER JOIN
		IBNR.map.PolicySource PS (NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 (NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 (NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.StateCode MapState (NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB (NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol (NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart (NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default 
	WHERE
		GrossIBNR<>0 or CededIBNR<>0 OR GrossIbnrOrigCur<>0 OR CededIbnrOrigCur <>0 OR GrossIbnrRpt1Cur<>0 OR CededIbnrRpt1Cur<>0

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
		IBNR.work.IBNR_History_Swap_AsiaPac_IN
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
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
			FinProdGroupID,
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
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededAlaeIBNR,
			CededlossIBNR,
			AlaePercentage,
			LossPercentage,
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
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
			FinProdGroupID,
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
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededAlaeIBNR,
			CededlossIBNR,
			AlaePercentage,
			LossPercentage,
			Rpt1CurCode,
			GrossIbnrRpt1Cur,
			CededIbnrRpt1Cur
		FROM
			work.IBNR_History_Swap_AsiaPac_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	

	ALTER TABLE work.IBNR_History_Swap_AsiaPac_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

SET NOCOUNT OFF

END