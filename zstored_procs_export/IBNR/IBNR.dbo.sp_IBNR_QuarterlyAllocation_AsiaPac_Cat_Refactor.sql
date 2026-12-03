-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_AsiaPac_Cat_Refactor



-- [sp_IBNR_QuarterlyAllocation_AsiaPac_Cat_Refactor] '2024006',0   
CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyAllocation_AsiaPac_Cat_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_AsiaPac_Cat_Refactor
	**		Desc:	Allocation process for AsiaPac CAT 
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2021-05-12	Gray Eastaugh	Initial verstion
	**      2023-05-05  Rochamberlain   SD-211740 implement new OC & USD methodology. replacing updates with temp tabes to improve performance
	**      2024-11-01	Infosys			Modified SP to otimize the execution time and created permanent table 
	******************************************************************************/

BEGIN


DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)



-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT

-- DECLARE @periodINT INT =2020012; DROP TABLE #tmpADJ ; DECLARE @AdhocAllocationFlag INT=0;DECLARE @Period VARCHAR(10)='2020012';DECLARE @Period_ITD VARCHAR(10);SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

	SELECT
		Main.Rpt1CurCode,
		ActuarialLob,
		CAST(LEFT(L04,4) AS INT) AS AccidentYear,
		L04 ,
		GrossIbnrRpt1 AS GroupTotal_GrossIBNR_Rpt,
		CededIbnrRpt1 AS GroupTotal_CededIBNR_Rpt
	INTO
		#tmpADJ
	FROM 
		IBNR.dbo.Adjustments_Qtr_AsiaPac_CAT Main(NOLOCK)
	WHERE
		SunPeriod=@PeriodInt
		AND (GrossIbnrRpt1<>0 OR CededIbnrRpt1<>0)
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag


--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='AsiaPac Cat'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
		
	BEGIN 
	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
	IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Asiapac_CAT')
	DROP INDEX IDX_Asiapac_CAT ON IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT


TRUNCATE TABLE IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT;

INSERT INTO IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT
SELECT
	@period as [workperiod],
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
	CAST(0 as FLOAT) as GroupTotal_EarnedPremRpt1Cur,
	CAST(ActIBNR.GroupTotal_GrossIBNR_RPT as FLOAT) as GroupTotal_GrossIBNR_RPT,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	SUM(Earn.EarnCededPremUSD) AS EarnCededPremUSD,
	SUM(Earn.EarnCededPremRpt1) AS EarnCededPremRpt1,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremRrpt1Cur,
	CAST(ActIBNR.GroupTotal_CededIBNR_RPT as FLOAT) as GroupTotal_CededIBNR_RPT,	
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,	
	Earn.OrigCurCode,
	SUM(Earn.EarnPremOrigCur) as EarnPremOrigCur,
	SUM(Earn.EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	Earn.MBU,
	Earn.L01, 
	Earn.L02, 
	Earn.L03,
	ActIBNR.L04 as L04,
	Earn.L05,
	Earn.L06, 
	Earn.L07,
	Earn.L08,
	Earn.L09,
	Earn.L10,
	Earn.GD1,
	Earn.GD8,
	Earn.Rpt1CurCode,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededIbnrOrigCur,
	CAST(0 as FLOAT) as GrossIbnrRpt1Cur,
	CAST(0 as FLOAT) as CededIbnrRpt1Cur
	--Created a Permanent table in place of temporary table (IBNR Refactor)
--INTO	-- select * from  drop table IBNR.WORK.IBNR_Current_WorkTable_Asia_CAT
	 --#IBNR_Current_WorkTable_Asia
	
FROM  
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)  JOIN
	#tmpADJ ActIBNR(NOLOCK) 
		ON Earn.ActuarialLOB=ActIBNR.ActuarialLob 
		AND Earn.AccidentYear=ActIBNR.AccidentYear 
		AND Earn.Rpt1CurCode=ActIBNR.Rpt1CurCode
		AND 	Earn.TransactionInsurerCode IN ('AWLB','AWOZ','AWAS','AWSP') AND Earn.AwwFlag <>'Y'
--Removed the where claus and added to join condition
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
	ActIBNR.L04,
	Earn.L05,
	Earn.L06, 
	Earn.L07,
	Earn.L08,
	Earn.L09,
	Earn.L10,
	Earn.GD1,
	Earn.GD8,
	Earn.Rpt1CurCode,	
	CAST(ActIBNR.GroupTotal_GrossIBNR_Rpt as FLOAT) ,
	CAST(ActIBNR.GroupTotal_CededIBNR_RPT as FLOAT) 
HAVING
	SUM(earn.EarnPremRpt1)<>0 OR SUM(earn.EarnCededPremRpt1)<>0 OR SUM(Earn.EarnPremUSD)<>0 OR SUM(Earn.EarnCededPremUSD)<>0
END

ELSE IF @ForceRebuild=0
	BEGIN
		UPDATE WK
		SET WK.GroupTotal_CededIBNR_RPT= ActIBNR.GroupTotal_CededIBNR_RPT,
		wk.groupTotal_GrossIBNR_RPT=ActIBNR.groupTotal_GrossIBNR_RPT
			FROM IBNR.work.IBNR_Current_WorkTable_Asiapac_CAT WK
		INNER JOIN #tmpADJ ActIBNR
		ON wk.ActuarialLOB=ActIBNR.ActuarialLob 
		AND wk.AccidentYear=ActIBNR.AccidentYear 
		AND wk.Rpt1CurCode=ActIBNR.Rpt1CurCode
		And wk.L04=ActIBNR.L04
		And wk.groupTotal_GrossIBNR_RPT<>ActIBNR.GroupTotal_GrossIBNR_Rpt
		And wk.grouptotal_cededIBNR_RPT<>ActIBNR.GroupTotal_CededIBNR_Rpt
		
	END

	--Recreating the index once data is inserted into the final table (IBNR Refactor)
IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Asiapac_CAT')
CREATE INDEX IDX_Asiapac_CAT ON IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT (ActuarialLob,L04,Rpt1CurCode)


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0,
	EarnCededPremRpt1=0
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
WHERE
	CedEx.AllocationSource LIKE '%AsiaPac%'			

-- END Ceded allocation Exclusions

-- DROP TABLE #IBNR_Current_WorkTable_GroupEarnings_Asia
SELECT 
	ActuarialLob,
	L04,
	Rpt1CurCode,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(Earn.EarnPremRpt1) AS GroupEarnPremRpt1,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD ,
	SUM(Earn.EarnCededPremRpt1) AS GroupEarnedCededPremRpt1
INTO	-- select * from 
	#IBNR_Current_WorkTable_GroupEarnings_Asia
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT Earn(NOLOCK)
	--FROM
	  --#IBNR_Current_WorkTable_Asia 
	  ----Created a Permanent table in place of temporary table (IBNR Refactor)
GROUP BY
	ActuarialLob,
	L04,
	Rpt1CurCode

CREATE INDEX idx_GE ON #IBNR_Current_WorkTable_GroupEarnings_Asia (ActuarialLob,L04,Rpt1CurCode)

--Rochamberlain replacing this update with a temp table to improve performance
--UPDATE 
--	Main
--SET
--	GroupTotal_EarnedPremRpt1Cur = CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedPremUSD ELSE T2.GroupEarnPremRpt1 END ,
--	GroupTotal_EarnedCededPremRrpt1Cur =CASE WHEN Main.Rpt1CurCode ='USD' THEN T2.GroupEarnedCededPremUSD ELSE T2.GroupEarnedCededPremRpt1 END  ,
--	GrossRatio=CASE 
--					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) 
--					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 as FLOAT)/CAST(GroupEarnPremRpt1 as FLOAT) 
--					ELSE 0 
--				END,
--	CededRatio=CASE 
--					WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) 
--					WHEN Main.Rpt1CurCode<>'USD' AND GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 as FLOAT)/CAST(GroupEarnedCededPremRpt1 as FLOAT) 
--					ELSE 0 
--				END,
--	GrossIBNR= CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END * CAST(Main.GroupTotal_GrossIBNR_RPT as FLOAT),
--	CededIBNR= CASE WHEN Main.Rpt1CurCode='USD' AND GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END * CAST(main.GroupTotal_CededIBNR_RPT as FLOAT),
--	GrossIbnrRpt1Cur= CASE WHEN T2.GroupEarnPremRpt1 <> 0 THEN CAST(EarnPremRpt1 as FLOAT)/CAST(T2.GroupEarnPremRpt1 as FLOAT) ELSE 0 END * CAST(GroupTotal_GrossIBNR_RPT as FLOAT),
--	CededIbnrRpt1Cur= CASE WHEN T2.GroupEarnedCededPremRpt1 <> 0 THEN CAST(EarnCededPremRpt1 as FLOAT)/CAST(T2.GroupEarnedCededPremRpt1 as FLOAT) ELSE 0 END * CAST(GroupTotal_CededIBNR_RPT as FLOAT)
--FROM
--	IBNR.WORK.IBNR_Current_WorkTable_Asia_CAT Main INNER JOIN
--	#IBNR_Current_WorkTable_GroupEarnings_Asia  T2 
--	ON Main.ActuarialLOB=t2.ActuarialLOB AND Main.L04=t2.L04 AND Main.Rpt1CurCode=T2.Rpt1CurCode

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
	Main.L04,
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

INTO	-- select * from  drop table IBNR.WORK.IBNR_Current_WorkTable_Asia_CAT
	 #IBNR_Current_WorkTable_Asia_Calc
FROM  IBNR.WORK.IBNR_Current_WorkTable_Asiapac_CAT Main(NOLOCK)
--FROM
  --#IBNR_Current_WorkTable_Asia 
INNER JOIN #IBNR_Current_WorkTable_GroupEarnings_Asia  T2 (NOLOCK)
ON Main.ActuarialLOB=t2.ActuarialLOB 
AND Main.L04=t2.L04 
AND Main.Rpt1CurCode=T2.Rpt1CurCode



-- Default the USD values into reporting currency values for reporting currency=USD
UPDATE 
	#IBNR_Current_WorkTable_Asia_Calc
SET
	GrossIbnrRpt1Cur=GrossIBNR,
	CededIbnrRpt1Cur=CededIBNR
WHERE 
	Rpt1CurCode='USD'


-- commented out by Rochamberlain to implement new OC & USD methodology below
---- OC Calculation
--UPDATE 
--	IBNR.WORK.IBNR_Current_WorkTable_Asia_CAT
--SET 
--	GrossIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' and EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' and EarnPremRpt1 <>0 THEN (GrossIbnrRpt1Cur/EarnPremRpt1) * EarnPremOrigCur 
--						ELSE 0 
--					 END, 
--	CededIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' and  EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' and  EarnCededPremRpt1<>0 THEN (CededIbnrRpt1Cur/EarnCededPremRpt1) * EarnCededPremOrigCur 
--						ELSE 0 
--					END

	
--Added by Rochamberlain to implement new OC & USD methodology. replacing this with a temp table to improve performance
-- OC Calculation
--UPDATE Main
	
--SET 
--	GrossIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' AND EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' AND EarnPremRpt1 <>0 THEN (GrossIbnrRpt1Cur * FXRpt.ExchangeRate) / FXOrig.ExchangeRate 
--						ELSE 0 
--					 END, 
--	CededIbnrOrigCur=CASE 
--						WHEN Rpt1CurCode='USD' AND  EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
--						WHEN Rpt1CurCode<>'USD' AND  EarnCededPremRpt1<>0 THEN (CededIbnrRpt1Cur * FXRpt.ExchangeRate) / FXOrig.ExchangeRate
--						ELSE 0 
--					END,
--	GrossIBNR= CASE WHEN Main.Rpt1CurCode <> 'USD'  THEN (GrossIbnrRpt1Cur * FXRpt.ExchangeRate) ELSE GrossIBNR END,

--	CededIBNR= CASE WHEN Main.Rpt1CurCode <> 'USD' THEN (CededIbnrRpt1Cur * FXRpt.ExchangeRate) ELSE CededIBNR END 

--FROM IBNR.WORK.IBNR_Current_WorkTable_Asia_CAT Main 
--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FXOrig 
--ON LEFT(@Period,4) + '/' + RIGHT(@Period,2) = FXOrig.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS--may need to use exchangeratedate instead
--AND Main.OrigCurCode=FXOrig.ISOCode COLLATE DATABASE_DEFAULT

--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FXRpt 
--ON LEFT(@Period,4) + '/' + RIGHT(@Period,2) = FXRpt.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS--may need to use exchangeratedate instead
--AND Main.Rpt1CurCode=FXRpt.ISOCode COLLATE DATABASE_DEFAULT

DECLARE @FXDate VARCHAR(8)

SELECT @FXDate = MAX(ExchangeRateDate)
FROM EDW_Preprod.dbo.LOOKUP_GENIUS_CURRENCYRATES
WHERE REPLACE(ExchangeRateDate,'/','0') <= @Period 

SELECT * INTO #Currency_Rates
FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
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
FROM  #IBNR_Current_WorkTable_Asia_Calc Main(NOLOCK)
LEFT JOIN #Currency_Rates FXOrig (NOLOCK) 
ON Main.OrigCurCode=FXOrig.ISOCode COLLATE DATABASE_DEFAULT

LEFT JOIN #Currency_Rates FXRpt (NOLOCK)
ON Main.Rpt1CurCode=FXRpt.ISOCode COLLATE DATABASE_DEFAULT


--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='AsiaPac Cat'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'AsiaPacCat' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_AsiaPacCat_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_AsiaPacCat_IN
		DROP CONSTRAINT IBNR_History_Swap_AsiaPacCat_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_AsiaPacCat_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_AsiaPacCat_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_AsiaPacCat_OUT


PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO 
	IBNR.work.IBNR_History_Swap_AsiaPacCat_IN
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
		1 AS CatAllocation, 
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
		#IBNR_Current_WorkTable_Asia_Final Main (NOLOCK) INNER JOIN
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
		IBNR.work.IBNR_History_Swap_AsiaPacCat_IN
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
			work.IBNR_History_Swap_AsiaPacCat_OUT(NOLOCK) 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	
	ALTER TABLE work.IBNR_History_Swap_AsiaPacCat_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

SET NOCOUNT OFF

END