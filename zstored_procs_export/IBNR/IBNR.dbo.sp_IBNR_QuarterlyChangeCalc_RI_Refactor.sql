-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_RI_Refactor


-- sp_IBNR_QuarterlyChangeCalc_RI_Refactor '2013003','N'
CREATE   PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_RI_Refactor]
	@Period VARCHAR(10),		-- Expects period in the sunperiod format ie. 2014001
	@LloydsFlag bit,  -- Expects 0 for non lloyds and 1 for lloyds
	@CatOption VARCHAR(1),		-- Expects Y for CAT or N for Non-Cat
	@AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_RI_Refactor
	**		Desc:	Quarterly change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		03/18/2014	Gray Eastaugh	Initial verstion
	**      11/06/2024  Infosys         Updated to add Q1,Q3 Adjustment related changes
	******************************************************************************/

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	
		

BEGIN

IF @AdhocAllocationFlag =0 
	BEGIN  

	DECLARE @Period_Current VARCHAR(10)
	DECLARE @Period_Prev VARCHAR(10)
	DECLARE @Period_SpecialAdjustment VARCHAR(7)
	
	SET @Period_Current=@Period
	SET @Period_Prev = CASE RIGHT(@Period_Current,2)
						WHEN '03' THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
						WHEN '06' THEN LEFT(@Period_Current,4) + '003'
						WHEN '09' THEN LEFT(@Period_Current,4) + '006'
						WHEN '12' THEN LEFT(@Period_Current,4) + '009'
						END 
						
	-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
					
	SET @Period_SpecialAdjustment = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN CAST((CAST(LEFT(@Period_Current,4) as INT)) AS CHAR(4)) + '009' 
					WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					END


	-- Create Summary table for interim monthly changes
	DECLARE @LastIBNRMonthYTD VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calcs
	SELECT @LastIBNRMonthYTD=MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI -- The last month that we have run Monthly IBNR Process

	IF @Period<@LastIBNRMonthYTD  
	  BEGIN
		SET @LastIBNRMonthYTD=@Period	
	  END

	IF @CatOption='N'
		BEGIN
			TRUNCATE TABLE IBNR.dbo.IBNR_Chg_Calc_Quarter_Monthly_RI
		IF LEFT(@Period_Prev,4) = LEFT(@Period_Current,4)
		BEGIN  -- This is 2nd, 3rd, or 4th quarter so need to subtract previous QTR YTD monthly amount from current QTR to get accurate amount
			PRINT 'Qurater Monthly calc - subtracting previous QTR monthly YTD amount'
			INSERT INTO
				IBNR.dbo.IBNR_Chg_Calc_Quarter_Monthly_RI
				(
					LastRun, 
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					GrossIBNRMonthlyChange, 
					CededIBNRMonthlyChange, 
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
				)
			SELECT
					GETDATE() as LastRun,
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					SUM(CASE 
						WHEN SunPeriod=@Period_Prev THEN -1 *  GrossIBNRChange
						WHEN SunPeriod=@LastIBNRMonthYTD THEN  GrossIBNRChange
						END )as GrossIBNRMonthlyChange, 
					SUM(CASE 
						WHEN SunPeriod=@Period_Prev THEN -1 *  CededIBNRChange 
						WHEN SunPeriod=@LastIBNRMonthYTD THEN  CededIBNRChange 
						END) as CededIBNRMonthlyChange,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
				FROM
					IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI T1a-- LEFT OUTER JOIN
				WHERE
					SunPeriod in (@LastIBNRMonthYTD,@Period_Prev) 
				GROUP BY
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
			END
		
		ELSE  -- This is the first quarter of the year so only need to get the first quarter changes and not subtract previous quarter YTD monthly changes
		BEGIN
			PRINT 'First Qurater Monthly calc'
			INSERT INTO
				IBNR.dbo.IBNR_Chg_Calc_Quarter_Monthly_RI
				(
					LastRun, 
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					GrossIBNRMonthlyChange, 
					CededIBNRMonthlyChange, 
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
				)
			SELECT
					GETDATE() as LastRun,
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					SUM(GrossIBNRChange) as GrossIBNRMonthlyChange,
					SUM(CededIBNRChange) as CededIBNRMonthlyChange,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
				FROM
					IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI T1a
				WHERE
					SunPeriod=@LastIBNRMonthYTD
				AND NOT ReportingOffice = 'FIRV'
				GROUP BY
					PolicySource, 
					ActuarialLOB, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					ReportingOffice,
					AccidentYear, 
					YearOfAccount, 
					TransactionASLOB, 
					TransactionICP,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					Sol2Key,
					LloydsFlag,
					ContractNumber
		END
	END	-- Check for Non Cat  as we don't need to run the above for CAT option


	IF @CatOption='Y'
	BEGIN
		DELETE 	IBNR.dbo.IBNR_History_RI_Changes WHERE SunPeriod=@Period AND CatCode<>'-9999' and lloydsflag=@LloydsFlag
	END
ELSE
	BEGIN
		DELETE 	IBNR.dbo.IBNR_History_RI_Changes WHERE SunPeriod=@Period AND CatCode='-9999' and lloydsflag=@LloydsFlag
	END


	SELECT 
		@Period_Current as SunPeriod,
		COALESCE(T1.PolicySource COLLATE DATABASE_DEFAULT, T2.PolicySource COLLATE DATABASE_DEFAULT, T3.PolicySource COLLATE DATABASE_DEFAULT,CatLoss.PolicySource COLLATE DATABASE_DEFAULT) as PolicySource,
		COALESCE(T1.ActuarialLOB COLLATE DATABASE_DEFAULT, T2.ActuarialLOB COLLATE DATABASE_DEFAULT, T3.ActuarialLOB COLLATE DATABASE_DEFAULT,CatLoss.ActuarialLob COLLATE DATABASE_DEFAULT) as ActuarialLOB,
		COALESCE(T1.Sun_T2_Code COLLATE DATABASE_DEFAULT, T2.Sun_T2_Code COLLATE DATABASE_DEFAULT, T3.Sun_T2_Code COLLATE DATABASE_DEFAULT,CatLoss.Sun_T2_Code COLLATE DATABASE_DEFAULT) as Sun_T2_Code,
		COALESCE(T1.TransactionBranchCode COLLATE DATABASE_DEFAULT, T2.TransactionBranchCode COLLATE DATABASE_DEFAULT, T3.TransactionBranchCode COLLATE DATABASE_DEFAULT,CatLoss.TransactionBranchCode COLLATE DATABASE_DEFAULT) as TransactionBranchCode,
		COALESCE(T1.TransactionInsurerCode COLLATE DATABASE_DEFAULT, T2.TransactionInsurerCode COLLATE DATABASE_DEFAULT, T3.TransactionInsurerCode COLLATE DATABASE_DEFAULT,CatLoss.TransactionInsurerCode COLLATE DATABASE_DEFAULT) as TransactionInsurerCode,
		COALESCE(T1.ReportingOffice COLLATE DATABASE_DEFAULT, T2.ReportingOffice COLLATE DATABASE_DEFAULT, T3.ReportingOffice COLLATE DATABASE_DEFAULT,CatLoss.ReportingOffice COLLATE DATABASE_DEFAULT) as ReportingOffice,
		COALESCE(T1.AccidentYear , T2.AccidentYear, T3.AccidentYear,CatLoss.AccidentYear) as AccidentYear,
		COALESCE(T1.YearOfAccount , T2.YearOfAccount, T3.YearOfAccount,CatLoss.YearOfAccount) as YearOfAccount,
		COALESCE(T1.TransactionASLOB COLLATE DATABASE_DEFAULT, T2.TransactionASLOB COLLATE DATABASE_DEFAULT, T3.TransactionASLOB COLLATE DATABASE_DEFAULT,CatLoss.TransactionASLOB COLLATE DATABASE_DEFAULT) as TransactionASLOB,
		COALESCE(T1.TransactionICP , T2.TransactionICP , T3.TransactionICP,CatLoss.TransactionICP ) as TransactionICP,
		COALESCE(T1.OnShoreFlag , T2.OnShoreFlag, T3.OnShoreFlag,CatLoss.OnShoreFlag) as OnShoreFlag,
		COALESCE(T1.T9_PropCasualtyFlag , T2.T9_PropCasualtyFlag, T3.T9_PropCasualtyFlag,CatLoss.T9_PropCasualtyFlag) as T9_PropCasualtyFlag,
		COALESCE(T1.Sol2Key , T2.Sol2Key, T3.Sol2Key,CatLoss.Sol2Key) as Sol2Key,
		COALESCE(T1.LloydsFlag , T2.LloydsFlag, T3.LloydsFlag,CatLoss.LloydsFlag) as LloydsFlag,
		COALESCE(T1.ContractNumber  COLLATE DATABASE_DEFAULT, T2.ContractNumber COLLATE DATABASE_DEFAULT, T3.ContractNumber COLLATE DATABASE_DEFAULT,CatLoss.ContractNumber COLLATE DATABASE_DEFAULT) as ContractNumber,
		CASE 
			WHEN @CatOption ='Y' THEN 
				COALESCE(T1.CatCode COLLATE DATABASE_DEFAULT, T2.CatCode COLLATE DATABASE_DEFAULT, CatLoss.CatCode COLLATE DATABASE_DEFAULT)
			ELSE 
				'-9999' 
		END	as CatCode,
		CASE WHEN @CatOption='Y' THEN 
-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
--		ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRPrevious,0) + ISNULL(CatLoss.GrossCatLossTotal,0)
		ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(GrossIBNRSpecialAdjustment,0) + ISNULL(CatLoss.GrossCatLossTotal,0)
		ELSE 
--		ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRMonthlyChange,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(CatLoss.GrossCatLossTotal,0)
		ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRMonthlyChange,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(GrossIBNRSpecialAdjustment,0)
		- ISNULL(CatLoss.GrossCatLossTotal,0)
		END as GrossIBNR_Qtr_Change,
		ISNULL(GrossIBNRCurrent,0) GrossIBNRCurrent, 
		ISNULL(GrossIBNRPrevious,0) GrossIBNRPrevious,
		ISNULL(GrossIBNRMonthlyChange,0) GrossIBNRMonthlyChange,
		ISNULL(CatLoss.GrossCatLossTotal,0) as GrossCatLoss,
		CASE 
			WHEN @CatOption='Y' THEN	
			-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
			--ISNULL(CededIBNRCurrent,0) - ISNULL(CededIBNRPrevious,0) - ISNULL(CatLoss.CededCatLossTotal,0)
			ISNULL(CededIBNRCurrent,0) - ISNULL(CededIBNRPrevious,0)  - ISNULL(CededIBNRSpecialAdjustment,0) - ISNULL(CatLoss.CededCatLossTotal,0)
		ELSE	
			--ISNULL(CededIBNRCurrent,0) - (ISNULL(CededIBNRMonthlyChange,0) * -1) - ISNULL(CededIBNRPrevious,0) + ISNULL(CededCatLossTotal,0)
			ISNULL(CededIBNRCurrent,0) - (ISNULL(CededIBNRMonthlyChange,0) * -1) - ISNULL(CededIBNRPrevious,0) 
			- ISNULL(CededIBNRSpecialAdjustment,0) + ISNULL(CededCatLossTotal,0)
		END as CededIBNRQtrChange,
		ISNULL(CededIBNRCurrent,0) CededIBNRCurrent, 
		ISNULL(CededIBNRPrevious,0) CededIBNRPrevious,
		ISNULL(CededIBNRMonthlyChange,0) CededIBNRMonthly,
		ISNULL(CatLoss.CededCatLossTotal,0) as CededCatLoss
		into #IBNR_History_RI_Changes
	FROM
	(
		SELECT
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			SUM(GrossIBNR) as GrossIBNRCurrent,
			SUM(CededIBNR) as CededIBNRCurrent,			
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END as 	CatCode
		FROM
			IBNR.dbo.IBNR_History_RI_Detail
		WHERE
			SunPeriod=@Period_Current 
			AND CatAllocation=@CatOption
			AND NOT ReportingOffice = 'FIRV'
		GROUP BY
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END
	) T1 /* Current Quarter */  FULL OUTER JOIN
	(
		SELECT
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			SUM(GrossIBNR) as GrossIBNRPrevious,
			SUM(CededIBNR) as CededIBNRPrevious,	
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END as 	CatCode
		FROM
			IBNR.dbo.IBNR_History_RI_Detail
		WHERE
			SunPeriod=@Period_Prev 
			AND CatAllocation=@CatOption
			AND NOT ReportingOffice = 'FIRV'
		GROUP BY
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END
	) T2 /* Previous Quarter */  ON
			T1.PolicySource=T2.PolicySource COLLATE DATABASE_DEFAULT AND
			T1.ActuarialLOB=T2.ActuarialLOB COLLATE DATABASE_DEFAULT AND
			T1.Sun_T2_Code =T2.Sun_T2_Code COLLATE DATABASE_DEFAULT AND
			T1.TransactionBranchCode=T2.TransactionBranchCode COLLATE DATABASE_DEFAULT AND
			T1.TransactionInsurerCode=T2.TransactionInsurerCode COLLATE DATABASE_DEFAULT AND
			T1.ReportingOffice=T2.ReportingOffice COLLATE DATABASE_DEFAULT AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.YearOfAccount =T2.YearOfAccount AND
			T1.TransactionASLOB=T2.TransactionASLOB COLLATE DATABASE_DEFAULT AND
			T1.TransactionICP=T2.TransactionICP  AND 
			T1.OnShoreFlag=T2.OnShoreFlag COLLATE DATABASE_DEFAULT AND
			T1.CatCode=T2.CatCode COLLATE DATABASE_DEFAULT AND
			T1.T9_PropCasualtyFlag=T2.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT AND
			T1.Sol2Key=T2.Sol2Key AND
			T1.Lloydsflag=T2.Lloydsflag AND
			T1.ContractNumber=T2.ContractNumber COLLATE DATABASE_DEFAULT
			FULL OUTER JOIN
			
			-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
			(
		SELECT
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, --Q1/Q3 Adjustment related changes-- 
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment, --Q1/Q3 Adjustment related changes--
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END as 	CatCode
		FROM
			IBNR.dbo.IBNR_History_RI_Detail
		WHERE
			SunPeriod=@Period_SpecialAdjustment 
			AND CatAllocation=@CatOption
			AND NOT ReportingOffice = 'FIRV'
		GROUP BY
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END
	) T4 /* Special Adjustment */  ON
			T1.PolicySource=T4.PolicySource COLLATE DATABASE_DEFAULT AND
			T1.ActuarialLOB=T4.ActuarialLOB COLLATE DATABASE_DEFAULT AND
			T1.Sun_T2_Code =T4.Sun_T2_Code COLLATE DATABASE_DEFAULT AND
			T1.TransactionBranchCode=T4.TransactionBranchCode COLLATE DATABASE_DEFAULT AND
			T1.TransactionInsurerCode=T4.TransactionInsurerCode COLLATE DATABASE_DEFAULT AND
			T1.ReportingOffice=T4.ReportingOffice COLLATE DATABASE_DEFAULT AND
			T1.AccidentYear=T4.AccidentYear AND
			T1.YearOfAccount =T4.YearOfAccount AND
			T1.TransactionASLOB=T4.TransactionASLOB COLLATE DATABASE_DEFAULT AND
			T1.TransactionICP=T4.TransactionICP  AND 
			T1.OnShoreFlag=T4.OnShoreFlag COLLATE DATABASE_DEFAULT AND
			T1.CatCode=T4.CatCode COLLATE DATABASE_DEFAULT AND
			T1.T9_PropCasualtyFlag=T4.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT AND
			T1.Sol2Key=T4.Sol2Key AND
			T1.Lloydsflag=T4.Lloydsflag AND
			T1.ContractNumber=T4.ContractNumber COLLATE DATABASE_DEFAULT
			FULL OUTER JOIN
			-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
			
		IBNR.dbo.IBNR_Chg_Calc_Quarter_Monthly_RI T3 ON
			T1.PolicySource=T3.PolicySource COLLATE DATABASE_DEFAULT AND
			T1.ActuarialLOB=T3.ActuarialLOB COLLATE DATABASE_DEFAULT AND
			T1.Sun_T2_Code =T3.Sun_T2_Code COLLATE DATABASE_DEFAULT AND
			T1.TransactionBranchCode=T3.TransactionBranchCode COLLATE DATABASE_DEFAULT AND
			T1.TransactionInsurerCode=T3.TransactionInsurerCode COLLATE DATABASE_DEFAULT AND
			T1.ReportingOffice=T3.ReportingOffice COLLATE DATABASE_DEFAULT AND
			T1.AccidentYear=T3.AccidentYear AND
			T1.YearOfAccount =T3.YearOfAccount AND
			T1.TransactionASLOB=T3.TransactionASLOB COLLATE DATABASE_DEFAULT AND
			T1.TransactionICP=T3.TransactionICP  AND 
			T1.OnShoreFlag=T3.OnShoreFlag COLLATE DATABASE_DEFAULT AND
			T1.CatCode='-9999' COLLATE DATABASE_DEFAULT AND
			T1.T9_PropCasualtyFlag=T3.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT AND
			T1.Sol2Key=T3.Sol2Key AND
			T1.Lloydsflag=T3.Lloydsflag AND
			T1.ContractNumber=T3.ContractNumber COLLATE DATABASE_DEFAULT
			 FULL OUTER JOIN
		(SELECT 
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END as CatCode,
			SUM(ISNULL(ClaimPaidUSD,0) + ISNULL(ClaimReserveUSD,0)) as GrossCatLossTotal, 
			SUM(ISNULL(CededClaimPaidUSD,0) + ISNULL(CededClaimReserveUSD,0)) as CededCatLossTotal
		  FROM 
			IBNR.dbo.IBNR_WorkTable_QTD_Final_RI
		  WHERE 
			SunPeriod=@Period_Current  		
			AND NOT ReportingOffice = 'FIRV'
		  GROUP BY 
			PolicySource, 
			ActuarialLOB, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CASE	
				WHEN @CatOption='Y' THEN CatCode
				ELSE '-9999'
			END
			) CatLoss ON
			T1.PolicySource=CatLoss.PolicySource COLLATE DATABASE_DEFAULT AND
			T1.ActuarialLOB=CatLoss.ActuarialLOB COLLATE DATABASE_DEFAULT AND
			T1.Sun_T2_Code =CatLoss.Sun_T2_Code COLLATE DATABASE_DEFAULT AND
			T1.TransactionBranchCode=CatLoss.TransactionBranchCode COLLATE DATABASE_DEFAULT AND
			T1.TransactionInsurerCode=CatLoss.TransactionInsurerCode COLLATE DATABASE_DEFAULT AND
			T1.ReportingOffice=CatLoss.ReportingOffice COLLATE DATABASE_DEFAULT AND
			T1.AccidentYear=CatLoss.AccidentYear AND
			T1.YearOfAccount =CatLoss.YearOfAccount AND
			T1.TransactionASLOB=CatLoss.TransactionASLOB COLLATE DATABASE_DEFAULT AND
			T1.TransactionICP=CatLoss.TransactionICP   AND 
			T1.OnShoreFlag=CatLoss.OnShoreFlag COLLATE DATABASE_DEFAULT AND
			T1.CatCode=CatLoss.CatCode COLLATE DATABASE_DEFAULT AND
			T1.T9_PropCasualtyFlag=CatLoss.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT AND
			T1.Sol2Key=CatLoss.Sol2Key AND
			T1.Lloydsflag=CatLoss.Lloydsflag AND
			T1.ContractNumber=CatLoss.ContractNumber COLLATE DATABASE_DEFAULT




	IF @CatOption='Y'
		BEGIN
			--DELETE 	IBNR.dbo.IBNR_History_RI_Changes WHERE SunPeriod=@Period AND CatCode IS NULL
			  DELETE 	#IBNR_History_RI_Changes WHERE SunPeriod=@Period AND CatCode IS NULL
		END
	
			
		;With HRC as(
			SELECT 
				SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				SUM(GrossIBNR_Qtr_Change) as GrossIBNRQtrChange, 
				SUM(GrossIBNRCurrent) as GrossIBNRCurrent, 
				SUM(GROSSIBNRPREVIOUS) as  GROSSIBNRPREVIOUS, 
				SUM(GrossIBNRMonthlyChange) as GROSSIBNRMONTHLY,
				SUM(GROSSCATLOSS) as GROSSCATLOSS, 
				SUM(CededIBNRQtrChange) as CededIBNRQtrChange,  
				SUM(CededIBNRCurrent) as CededIBNRCurrent,
				SUM(CededIBNRPrevious) as CededIBNRPrevious,	
				SUM(CededIBNRMonthly) as CededIBNRMonthly,	
				SUM(CededCatLoss) as CededCatLoss
		  FROM
		#IBNR_History_RI_Changes C where C.CatCode='-9999'
		 --IBNR.dbo.IBNR_History_RI_Changes C
		 group by SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode
		)	
	
	INSERT INTO
		IBNR.dbo.IBNR_History_RI_Changes
		(
			SunPeriod,
			PolicySource, 
			ActuarialLOB,
			Sun_T1_Code, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			ReportingOffice,
			AccidentYear, 
			YearOfAccount, 
			TransactionASLOB, 
			TransactionICP,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			Sol2Key,
			LloydsFlag,
			ContractNumber,
			CatCode,
			TreatyAccidentYearPercent,
			AlaePercent,
			LossPercent,
			GrossIBNRQtrChange, 
			GROSS_ALAE_AMT,
			CEDED_ALAE_AMT,
			GROSS_NON_ALAE_AMT,
			CEDED_NON_ALAE_AMT,
			GrossIBNRCurrent, 
			GrossIBNRPrevious, 
			GrossIBNRMonthly, 
			GrossCatLoss, 
			CededIBNRQtrChange, 
			CededIBNRCurrent, 
			CededIBNRPrevious, 
			CededIBNRMonthly, 
			CededCatLoss,
			AdhocAllocationFlag
		)  -- select top 10 * from IBNR.dbo.IBNR_History_RI_Changes
	
		
	
		SELECT 
				SunPeriod,
				PolicySource, 
				HRC.ActuarialLOB, 
				'R' as Sun_T1_Code,
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				isnull(M.AccidentYear,HRC.YearOfAccount) as AccidentYear , 
				HRC.YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				M.TreatyAccidentYearPercent,
				P.AlaePercent,
				P.LossPercent,
				GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as GrossIBNRQtrChange, 

				(GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.AlaePercent as GROSS_ALAE_AMT ,
				(CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.AlaePercent as CEDED_ALAE_AMT ,

				(GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.LossPercent as GROSS_NON_ALAE_AMT ,
				(CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.LossPercent as CEDED_NON_ALAE_AMT ,


				GrossIBNRCurrent	* isnull(M.TreatyAccidentYearPercent,1) as GrossIBNRCurrent,
				GROSSIBNRPREVIOUS	* isnull(M.TreatyAccidentYearPercent,1) as GROSSIBNRPREVIOUS,
				GROSSIBNRMONTHLY	* isnull(M.TreatyAccidentYearPercent,1) as GROSSIBNRMONTHLY,
				GROSSCATLOSS		* isnull(M.TreatyAccidentYearPercent,1) as GROSSCATLOSS,
				CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRQtrChange,
				CededIBNRCurrent	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRCurrent,
				CededIBNRPrevious	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRPrevious,
				CededIBNRMonthly	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRMonthly,
				CededCatLoss		* isnull(M.TreatyAccidentYearPercent,1) as CededCatLoss,
				0	as AdhocAllocationFlag
		 FROM HRC 
		left join [dbo].[TreatyAccidentYearMatrix_RI] M on 
		M.ActuarialLOB=HRC.ActuarialLOB
		and replace (M.Period,'/','0')=HRC.SunPeriod
		and M.YearofAccount=HRC.YearOfAccount
		AND M.AdhocAllocationFlag=0
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
			ON HRC.transactionaslob=P.ASLOB   --COLLATE database_default
					and	P.EndPeriod='9999/12'
		where LloydsFlag= @LloydsFlag
		union all 
	
		SELECT 
				SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				'R' as Sun_T1_Code,
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				Yearofaccount,
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				1,

				P.AlaePercent,
				P.LossPercent,
				SUM(GrossIBNR_Qtr_Change) as GrossIBNRQtrChange, 

				SUM(GrossIBNR_Qtr_Change  * P.AlaePercent)  as GROSS_ALAE_AMT ,
				SUM(CededIBNRQtrChange    * P.AlaePercent)  as CEDED_ALAE_AMT ,

				SUM(GrossIBNR_Qtr_Change  * P.LossPercent)  as GROSS_NON_ALAE_AMT ,
				SUM(CededIBNRQtrChange    * P.LossPercent)  as CEDED_NON_ALAE_AMT ,

				SUM(GrossIBNRCurrent) as GrossIBNRCurrent,
				SUM(GROSSIBNRPREVIOUS) as  GROSSIBNRPREVIOUS,
				SUM(GrossIBNRMonthlyChange) as GROSSIBNRMONTHLY,
				SUM(GROSSCATLOSS) as GROSSCATLOSS,

				SUM(CededIBNRQtrChange) as CededIBNRQtrChange,
				SUM(CededIBNRCurrent) as CededIBNRCurrent,
				SUM(CededIBNRPrevious) as CededIBNRPrevious,
				SUM(CededIBNRMonthly) as CededIBNRMonthly,
				SUM(CededCatLoss) as CededCatLoss,
				0	as AdhocAllocationFlag
		  FROM
		#IBNR_History_RI_Changes C
			LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
			ON C.transactionaslob=P.ASLOB   --COLLATE database_default
					and	P.EndPeriod='9999/12'	
		 where   C.CatCode<>'-9999' and  lloydsflag=@LloydsFlag

		 group by SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				Yearofaccount,
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				P.AlaePercent,
				P.LossPercent



	 DROP TABLE #IBNR_History_RI_Changes

	END


IF @AdhocAllocationFlag =1 and @catoption='N'
	BEGIN
			DELETE FROM IBNR.dbo.IBNR_History_RI_Changes where AdhocAllocationFlag =1 and catcode='-9999'and SunPeriod=	@Period  and lloydsflag=@LloydsFlag
					
			;With adhoc_NON_CAT_data as (
			SELECT 
			SunPeriod,	PolicySource, ActuarialLob,	ContractNumber,	TransactionInsurerCode,	TransactionBranchCode,	ReportingOffice	,Sun_T2_Code,	YearofAccount,	TransactionICP,	TransactionASLOB,	OnShoreFlag,	T9_PropCasualtyFlag,	CatCode,	Lloydsflag,	Sol2Key
			,SUM(isnull(GrossIBNR,0)) as GrossIBNRQtrChange,	SUM(isnull(CededIBNR,0)) as  CededIBNRQtrChange
			 FROM IBNR.[dbo].[IBNR_History_RI_Detail]
			where sunperiod=@Period
			and AdhocAllocationFlag =1 and catcode='-9999'
			GROUP BY 
			SunPeriod,	PolicySource, ActuarialLob,	ContractNumber,	TransactionInsurerCode,	TransactionBranchCode,	ReportingOffice	,Sun_T2_Code,	YearofAccount,	TransactionICP,	TransactionASLOB,	OnShoreFlag,	T9_PropCasualtyFlag,	CatCode,	Lloydsflag,	Sol2Key
		)


		INSERT INTO
			IBNR.dbo.IBNR_History_RI_Changes
			(
				SunPeriod,
				PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				TreatyAccidentYearPercent,
				AlaePercent,
				LossPercent,
				GrossIBNRQtrChange, 
				GROSS_ALAE_AMT,
				CEDED_ALAE_AMT,
				GROSS_NON_ALAE_AMT,
				CEDED_NON_ALAE_AMT,
				GrossIBNRCurrent, 
				GrossIBNRPrevious, 
				GrossIBNRMonthly, 
				GrossCatLoss, 
				CededIBNRQtrChange, 
				CededIBNRCurrent, 
				CededIBNRPrevious, 
				CededIBNRMonthly, 
				CededCatLoss,
				AdhocAllocationFlag
			)  

			SELECT 
				SunPeriod,
				PolicySource, 
				H.ActuarialLOB, 
				'R' as Sun_T1_Code,
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				isnull(M.AccidentYear,H.YearOfAccount) as AccidentYear , 
				H.YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				M.TreatyAccidentYearPercent,
				P.AlaePercent,
				P.LossPercent,
				GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as GrossIBNRQtrChange, 
				(GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.AlaePercent as GROSS_ALAE_AMT ,
				(CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.AlaePercent as CEDED_ALAE_AMT ,
				(GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.LossPercent as GROSS_NON_ALAE_AMT ,
				(CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1))  * P.LossPercent as CEDED_NON_ALAE_AMT ,
				GrossIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as GrossIBNRCurrent,
				0 as GROSSIBNRPREVIOUS,
				0 as GROSSIBNRMONTHLY,
				0 as GROSSCATLOSS,
				CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRQtrChange,
				CededIBNRQtrChange	* isnull(M.TreatyAccidentYearPercent,1) as CededIBNRCurrent,
				0 as CededIBNRPrevious,
				0 as CededIBNRMonthly,
				0 as CededCatLoss,
				1	as AdhocAllocationFlag
		FROM adhoc_NON_CAT_data H
			left join ibnr.[dbo].[TreatyAccidentYearMatrix_RI] M on 
		M.ActuarialLOB=H.ActuarialLOB
		and replace (M.Period,'/','0')=H.SunPeriod
		and M.YearofAccount=H.YearOfAccount
		AND M.AdhocAllocationFlag=1
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
		ON H.transactionaslob=P.ASLOB   --COLLATE database_default
		and	P.EndPeriod='9999/12'
		where   lloydsflag=@LloydsFlag
	END 

IF @AdhocAllocationFlag =1 and @catoption='Y'
	BEGIN
			DELETE FROM IBNR.dbo.IBNR_History_RI_Changes where AdhocAllocationFlag =1 and catcode<> '-9999'and SunPeriod=	@Period  and lloydsflag=@LloydsFlag
		
			INSERT INTO
			IBNR.dbo.IBNR_History_RI_Changes
			(
				SunPeriod,
				PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				YearOfAccount, 
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				TreatyAccidentYearPercent,
				AlaePercent,
				LossPercent,
				GrossIBNRQtrChange, 
				GROSS_ALAE_AMT,
				CEDED_ALAE_AMT,
				GROSS_NON_ALAE_AMT,
				CEDED_NON_ALAE_AMT,
				GrossIBNRCurrent, 
				GrossIBNRPrevious, 
				GrossIBNRMonthly, 
				GrossCatLoss, 
				CededIBNRQtrChange, 
				CededIBNRCurrent, 
				CededIBNRPrevious, 
				CededIBNRMonthly, 
				CededCatLoss,
				AdhocAllocationFlag
			)  

					
		SELECT 
				SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				'R' as Sun_T1_Code,
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				Yearofaccount,
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				1,

				P.AlaePercent,
				P.LossPercent,
				SUM(isnull(GrossIBNR,0)) as GrossIBNRQtrChange, 

				SUM(isnull(GrossIBNR,0)  * P.AlaePercent)  as GROSS_ALAE_AMT ,
				SUM(isnull(CededIBNR,0)    * P.AlaePercent)  as CEDED_ALAE_AMT ,

				SUM(isnull(GrossIBNR,0)  * P.LossPercent)  as GROSS_NON_ALAE_AMT ,
				SUM(isnull(CededIBNR,0)    * P.LossPercent)  as CEDED_NON_ALAE_AMT ,

				SUM(isnull(GrossIBNR,0)  * P.LossPercent)  as  GrossIBNRCurrent,
				0  GROSSIBNRPREVIOUS,
				0 GROSSIBNRMONTHLY,
				0 as GROSSCATLOSS,

				SUM(isnull(CededIBNR,0)) as CededIBNRQtrChange,
				SUM(isnull(CededIBNR,0)) as CededIBNRCurrent,
				0 as CededIBNRPrevious,
				0 as CededIBNRMonthly,
				0 as CededCatLoss,
				1	as AdhocAllocationFlag
		  FROM IBNR.[dbo].[IBNR_History_RI_Detail] H
			LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
			ON H.transactionaslob=P.ASLOB   --COLLATE database_default
					and	P.EndPeriod='9999/12'	
		 where   H.CatCode<>'-9999'
		 and  sunperiod=@Period
			and AdhocAllocationFlag =1
			 and lloydsflag=@LloydsFlag
			AND NOT ReportingOffice = 'FIRV'
		 group by SunPeriod,
				PolicySource, 
				ActuarialLOB, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				ReportingOffice,
				AccidentYear, 
				Yearofaccount,
				TransactionASLOB, 
				TransactionICP,
				OnShoreFlag,
				T9_PropCasualtyFlag,
				Sol2Key,
				LloydsFlag,
				ContractNumber,
				CatCode,
				P.AlaePercent,
				P.LossPercent

	END 

END 