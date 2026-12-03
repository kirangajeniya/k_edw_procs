-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_MonthlyIBNRCalculation_RI_SUN4



CREATE PROCEDURE dbo.[sp_IBNR_MonthlyIBNRCalculation_RI_SUN4]
	@Period VARCHAR(10)
AS 
BEGIN

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_MonthlyIBNRCalculation_RI
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		10/11/2013	Gray Eastaugh/Max Gluzman	Initial verstion
	******************************************************************************/


	DECLARE @Reg_Date_Prior_YearEnd SMALLDATETIME = CAST(LEFT(@Period,4) -1  as VARCHAR(4)) + '-12-01' -- Prior year end period for YTD calculation
	DECLARE @Reg_Date SMALLDATETIME=CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'
	DECLARE @Reg_Date_Year_Start SMALLDATETIME = CAST(LEFT(@Period,4) as VARCHAR(4)) + '-01-01' ;

	SELECT DISTINCT 
		CAST(ISNULL(M.ActuarialLob,'Uncoded') as VARCHAR(100))  as ActuarialLob,
		CAST(ISNULL(M.InsurerCode,'-9999') as VARCHAR(25))  as InsurerCode,
		CAST(ISNULL(M.SunBranchCode,'-9999') as VARCHAR(25)) as SunBranchCode,
		CAST(ISNULL(RPT_OFF_NAME,'Uncoded') as VARCHAR(100)) COLLATE database_default as ReportingOffice, 
		--CAST(ISNULL(Financial_LOB,'-9999') as VARCHAR(25)) COLLATE database_default as Sun_T2_Code,
		CAST(ISNULL(CONTRACT_NBR,'-9999') as VARCHAR(50)) COLLATE database_default as CONTRACT_NBR,
	--	PremiumICP ,
		LossICP ,
		--CAST(ISNULL(SIF_OIF,'Uncoded') as VARCHAR(20))  COLLATE database_default as OnShoreFlag,
		--CAST(ISNULL(T9_Code,'-9999') as VARCHAR(20)) COLLATE database_default as T9_PropCasualtyFlag ,
		ISNULL(LloydsFlag,0) As LloydsFlag
	INTO -- drop table
		#mapping  
	FROM 
		EDW_PREPROD.dbo.MAP_CONTRACT_EDW M
	WHERE 
		DIV_NAME <>'Not classified at this level'  AND
		CNTRCT_SEC<>'$NOID';
		


	SELECT 
		M.ActuarialLob   as ActuarialLob,
		M.InsurerCode   as InsurerCode,
		M.SunBranchCode  as SunBranchCode,
		--M.Sun_T2_Code   as Sun_T2_Code,
		isnull(RSU.FINANCIAL_LOB,'Uncoded') as Sun_T2_Code,
		YEAR(@reg_date) as AccidentYear,
		RSU.UNDERWRITING_YEAR as YearOfAccount,
		--M.PremiumICP as ICP,
		M.LossICP as ICP,
		CAST(RSU.aslob as VARCHAR(10)) COLLATE database_default as Aslob,
		--M.OnShoreFlag ,
		--M.T9_PropCasualtyFlag,
		isnull(RSU.T8_Code,'Uncoded') as OnshoreFlag,
		RSU.T9_CODE as  T9_PropCasualtyFlag,
		M.ReportingOffice ,
		M.CONTRACT_NBR as ContractNumber,
		M.LloydsFlag,
		RSU.Source as PolicySource,
		RSU.solvency_II_regulatory_key as sol2Key,
		SUM(ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0))  as WrittenPremUSD,
		SUM(ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0)) as WrittenCededPremUSD,
		SUM(ISNULL(SUMMABLE_UEPR_USD,0))  as UeprUSD,
		SUM(ISNULL(SUMMABLE_CEDED_UEPR_USD,0))  as UeprCededUSD,
		SUM(ISNULL(CAST(Summable_WRTN_PREM_ALL_DOC_TYPES_USD as FLOAT),0) -  ISNULL(CAST(Summable_WRTN_PREM_Reinstatement_Premium_USD as FLOAT),0) - ISNULL(CAST(SUMMABLE_UEPR_USD as FLOAT),0))  as EarnedPremUSD,
		SUM(ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_CEDED_UEPR_USD,0)) as EarnedCededPremUSD
	INTO 
		#tmpEarnedPremYTD
	FROM
		EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_SUN4 RSU LEFT JOIN 
		#mapping M on RSU.CONTRACT_NBR=M.CONTRACT_NBR COLLATE database_default
	WHERE 
		reg_date BETWEEN @Reg_Date_Year_Start and  @Reg_Date
	GROUP BY
		M.ActuarialLob,
		M.InsurerCode,
		SunBranchCode,
		--Sun_T2_Code,
		RSU.FINANCIAL_LOB,
		RSU.UNDERWRITING_YEAR,
		--M.PremiumICP,
		M.LossICP,
		CAST(RSU.aslob as VARCHAR(10))  COLLATE database_default ,
		--M.OnShoreFlag ,
		--M.T9_PropCasualtyFlag,
		RSU.T8_CODE,
		RSU.T9_CODE,
		M.ReportingOffice ,
		M.CONTRACT_NBR,
		M.LloydsFlag,
		RSU.Source,
		solvency_II_regulatory_key


	--;with Claim  as (
	--	SELECT [TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,[TIRS_CLM_CD], CAT_KEY       ,[Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,[SUMMABLE_OS_LOSS]      ,[SUMMABLE_OS_LOSS_EXP]      ,[SUMMABLE_OS_LOSS_USD]      ,[SUMMABLE_OS_LOSS_EXP_USD]      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,[SUMMABLE_Ceded_OS_LOSS]      ,[SUMMABLE_Ceded_OS_LOSS_EXP]      ,[SUMMABLE_Ceded_OS_LOSS_USD]      ,[SUMMABLE_Ceded_OS_LOSS_EXP_USD]  ,[Source]    ,[MATCH_SOURCE_FLAG]  FROM [EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS]
	--	union all
	--	SELECT [TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,-99999,		   '-9999'       ,[Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,0      ,0      ,0      ,0      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,0      ,0      ,0      ,0    ,[Source]  ,[MATCH_SOURCE_FLAG]  FROM [EDW_PREPROD].[dbo].[RS_TIRS_CUTOFF_ADJUSTMENTS]
	--)

	-- Build the claims YTD portion		
		SELECT  
			M.ActuarialLob as ActuarialLob,
			M.InsurerCode,
			M.SunBranchCode,
			--M.Sun_T2_Code,
			isnuLL(RSC.FINANCIAL_LOB,'Uncoded') as Sun_T2_Code,
			RSC.AccidentYear,
			RSC.UNDERWRITING_YEAR as YearOfAccount,
			M.LossICP as ICP,
			RSC.aslob  COLLATE database_default as Aslob,
			--M.OnShoreFlag,
			isnull(RSC.T8_Code,'Uncoded') as OnShoreFlag,
			--M.T9_PropCasualtyFlag,
			RSC.T9_CODE as T9_PropCasualtyFlag,
			M.ReportingOffice  ,
			M.CONTRACT_NBR as ContractNumber,
			M.LloydsFlag,
			RSC.Source as PolicySource,
			RSC.solvency_II_regulatory_key as sol2key,
			SUM(ISNULL(SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0)) as PaidLossUSD,
			SUM(ISNULL(SUMMABLE_LOSS_EXP_PAID_USD,0)) as PaidExpUSD, 
			SUM(ISNULL(SUMMABLE_LAE_USD,0)) as PaidLAEUSD,
			SUM(ISNULL(SUMMABLE_OS_LOSS,0)) as ReserveOrig,
			SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0)) as ReserveExpOrig,
			SUM(ISNULL(SUMMABLE_OS_LOSS_USD,0)) as ReserveUSD,
			SUM(ISNULL(SUMMABLE_OS_LOSS_EXP_USD,0)) as ReserveExpUSD,
			SUM(ISNULL(CAST(SUMMABLE_NO_CLM_RBT_USD as FLOAT),0)) as NoClaimRebatePremCreditUSD,
			SUM(ISNULL(SUMMABLE_CEDED_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CEDED_CASH_LOSS_REFUND_USD,0)) as CededPaidLossUSD,
			SUM(ISNULL(SUMMABLE_CEDED_LOSS_EXP_PAID_USD,0)) as CededPaidExpUSD, 
			SUM(ISNULL(SUMMABLE_CEDED_LAE_USD,0)) as CededPaidLAEUSD,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS,0)) as CededReserveOrig,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP,0)) as CededReserveExpOrig,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_USD,0)) as CededReserveUSD,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP_USD,0)) as CededReserveExpUSD,
			SUM(ISNULL(SUMMABLE_CEDED_NO_CLM_RBT_USD,0)) as CededNoClaimRebatePremCreditUSD
		INTO
			#tmpClaims
		FROM 
			EDW_PREPROD.dbo.RS_TIRS_CLAIMS_SUN4 RSC LEFT JOIN 
			--Claim RSC LEFT JOIN 
			#mapping M on RSC.CONTRACT_NBR=M.CONTRACT_NBR COLLATE database_default
		WHERE
			reg_date between @Reg_Date_Year_Start and @Reg_Date
		GROUP BY 			
			M.ActuarialLob,
			M.InsurerCode,
			M.SunBranchCode,
			--M.Sun_T2_Code,
			RSC.FINANCIAL_LOB,
			RSC.AccidentYear,
			RSC.UNDERWRITING_YEAR, -- YearOfAccount,
			M.LossICP,
			RSC.aslob COLLATE database_default ,
			--M.OnShoreFlag,
			--T9_PropCasualtyFlag  ,
			RSC.T8_CODE,
			RSC.T9_CODE,
			M.ReportingOffice ,
			M.CONTRACT_NBR ,
			M.LloydsFlag,
			RSC.Source,
			RSC.solvency_II_regulatory_key

	-- Merge the earned and claim data for final monthly IBNR data
	SELECT 
		COALESCE(T1.ActuarialLob COLLATE database_default ,T2.ActuarialLob COLLATE database_default ) as ActuarialLob,
		COALESCE(T1.InsurerCode COLLATE database_default ,T2.InsurerCode COLLATE database_default ) as InsurerCode,
		COALESCE(T1.SunBranchCode COLLATE database_default ,T2.SunBranchCode COLLATE database_default ) as SunBranchCode,
		COALESCE(T1.ReportingOffice COLLATE database_default ,T2.ReportingOffice COLLATE database_default ) as ReportingOffice,
		COALESCE(T1.Sun_T2_Code COLLATE database_default ,T2.Sun_T2_Code COLLATE database_default ) as Sun_T2_Code,
		COALESCE(T1.AccidentYear,T2.AccidentYear) as AccidentYear,
		COALESCE(T1.YearOfAccount COLLATE database_default,T2.YearOfAccount COLLATE database_default) as YearOfAccount,
		COALESCE(T1.ICP ,T2.ICP ) as ICP,
		COALESCE(T1.aslob COLLATE database_default ,T2.aslob COLLATE database_default ) as Aslob,
		COALESCE(T1.OnShoreFlag COLLATE database_default ,T2.OnShoreFlag COLLATE database_default ) as OnShoreFlag,
		COALESCE(T1.T9_PropCasualtyFlag COLLATE database_default ,T2.T9_PropCasualtyFlag COLLATE database_default ) as T9_PropCasualtyFlag,
		COALESCE(T1.ContractNumber COLLATE database_default ,T2.ContractNumber COLLATE database_default ) as ContractNumber,
		COALESCE(T1.LloydsFlag  ,T2.LloydsFlag) as LloydsFlag,
		COALESCE(T1.PolicySource  ,T2.PolicySource) as PolicySource,
		COALESCE(t1.sol2key, t2.sol2key) as sol2key,
		SUM(ISNULL(T1.WrittenPremUSD,0)) as WrittenPremUSD,
		SUM(ISNULL(T1.UeprUSD,0)) as UeprUSD,
		SUM(ISNULL(CAST(T1.EarnedPremUSD as FLOAT),0) - ISNULL(CAST(T2.NoClaimRebatePremCreditUSD as FLOAT),0)) as EarnedPremUSD,
		SUM(ISNULL(T2.PaidLossUSD,0)) as PaidLossUSD,
		SUM(ISNULL(T2.PaidExpUSD,0)) as PaidExpUSD, 
		SUM(ISNULL(T2.PaidLAEUSD,0)) as PaidLAEUSD,
		SUM(ISNULL(T2.ReserveUSD,0)) as ReserveUSD,
		SUM(ISNULL(T2.ReserveExpUSD,0)) as ReserveExpUSD,
		SUM(ISNULL(T2.NoClaimRebatePremCreditUSD,0)) as NoClaimRebatePremCreditUSD,
		CAST(NULL as FLOAT) as LossPickPercentage,
		CAST(NULL as MONEY) as ULAEPercentage,
		CAST(NULL as MONEY) as IBNR_LossPercentage,
		CAST(NULL as MONEY) as IBNR_AlaePercentage,
		CAST(NULL as MONEY) as IBNR_GrossLossChange,
		CAST(NULL as MONEY) as IBNR_GrossAlaeChange,
		CAST(NULL as MONEY) as IBNR_CededLossChange,
		CAST(NULL as MONEY) as IBNR_CededAlaeChange,
		CAST(NULL as MONEY) as GrossIBNRChange,
		CAST(NULL as MONEY) as CededIBNRChange,
		CAST(NULL as MONEY) as Accrued_GrossIBNR,
		CAST(NULL as MONEY) as Accrued_CededIBNR,
		CAST(NULL as MONEY) as LossPickPercentageCeded
	INTO 
		#tmpFinalMonthlyIBNR
	FROM
		#tmpEarnedPremYTD T1 FULL OUTER JOIN
		#tmpClaims T2 on
			T1.InsurerCode=T2.InsurerCode  COLLATE database_default AND
			T1.AccidentYear=T2.AccidentYear  COLLATE database_default AND
			T1.ReportingOffice=T2.ReportingOffice  COLLATE database_default AND
			T1.SunBranchCode=T2.SunBranchCode  COLLATE database_default AND
			T1.Sun_T2_Code=T2.Sun_T2_Code  COLLATE database_default AND
			T1.YearOfAccount=T2.YearOfAccount  COLLATE database_default AND
			T1.ICP=T2.ICP  AND
			T1.Aslob=T2.Aslob  COLLATE database_default AND
			T1.OnShoreFlag=T2.OnShoreFlag  COLLATE database_default AND
			T1.T9_PropCasualtyFlag=T2.T9_PropCasualtyFlag  COLLATE database_default AND
			T1.ContractNumber=T2.ContractNumber  COLLATE database_default AND
			T1.LloydsFlag=T2.LloydsFlag  and
			t1.sol2key=t2.sol2key
	GROUP BY 
		COALESCE(T1.ActuarialLob COLLATE database_default ,T2.ActuarialLob COLLATE database_default ) ,
		COALESCE(T1.InsurerCode COLLATE database_default ,T2.InsurerCode COLLATE database_default ) ,
		COALESCE(T1.SunBranchCode COLLATE database_default ,T2.SunBranchCode COLLATE database_default ),
		COALESCE(T1.ReportingOffice COLLATE database_default ,T2.ReportingOffice COLLATE database_default ),
		COALESCE(T1.Sun_T2_Code COLLATE database_default ,T2.Sun_T2_Code COLLATE database_default ),
		COALESCE(T1.AccidentYear,T2.AccidentYear),
		COALESCE(T1.YearOfAccount COLLATE database_default,T2.YearOfAccount COLLATE database_default),
		COALESCE(T1.ICP ,T2.ICP) ,
		COALESCE(T1.aslob COLLATE database_default ,T2.aslob COLLATE database_default ) ,
		COALESCE(T1.OnShoreFlag COLLATE database_default ,T2.OnShoreFlag COLLATE database_default ),
		COALESCE(T1.T9_PropCasualtyFlag COLLATE database_default ,T2.T9_PropCasualtyFlag COLLATE database_default ),
		COALESCE(T1.ContractNumber COLLATE database_default ,T2.ContractNumber COLLATE database_default ),
		COALESCE(T1.LloydsFlag  ,T2.LloydsFlag ),
		COALESCE(T1.PolicySource  ,T2.PolicySource),
		COALESCE(t1.sol2key, t2.sol2key) 

	-- Apply the current loss picks
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		LossPickPercentage=ISNULL(T2.LossPickPercent,0), 
		ULAEPercentage=ISNULL(T2.ULAEPercent,0), 
		Accrued_GrossIBNR=T2.LossPickPercent * CAST(T1.EarnedPremUSD as FLOAT),
		Accrued_CededIBNR=0, 
		LossPickPercentageCeded=ISNULL(T2.LossPickPercentCeded,0)
	FROM
		#tmpFinalMonthlyIBNR T1 INNER JOIN
		IBNR.dbo.LossPick T2
			ON T1.InsurerCode=T2.InsurerCode	collate database_default			
			AND T1.SunBranchCode=T2.LossPickT7Code	collate database_default			
			AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
	WHERE
		T2.LossPickSource='TIRS'	
		AND @Period BETWEEN REPLACE(T2.LossPickStartPeriod,'/','0') and REPLACE(T2.LossPickEndPeriod,'/','0')
		AND T1.LloydsFlag=0

-- Lloyds
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		LossPickPercentage=ISNULL(T2.LossPickPercent,0), 
		ULAEPercentage=ISNULL(T2.ULAEPercent,0), 
		Accrued_GrossIBNR=ISNULL(T2.LossPickPercent,0) * (ISNULL(T1.EarnedPremUSD,0)),
		Accrued_CededIBNR=0, 
		LossPickPercentageCeded=ISNULL(T2.LossPickPercentCeded,0)
	FROM
		#tmpFinalMonthlyIBNR T1 INNER JOIN
		IBNR.dbo.LossPick T2
			ON T1.YearOfAccount=T2.YearOfAccount
			AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
			AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
			AND T1.InsurerCode=T2.InsurerCode
			and T1.SunBranchCode=T2.Losspickt7code
	WHERE
		T2.LossPickSource='LLOYDS'		
		AND T2.LossPickEndPeriod='9999/12'  -- (Just filter on end period since the loss picks use year of account and shouldn't 'expire'
		AND T1.LloydsFlag=1


	-- End loss Picks

	-- Apply Loss/Alae split based on ASLOB mapping
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		IBNR_LossPercentage=T2.LossPercent,
		IBNR_AlaePercentage=T2.AlaePercent
	FROM
		#tmpFinalMonthlyIBNR T1 INNER JOIN
		IBNR.dbo.LossPickTirsASLOB T2
			ON T1.Aslob=T2.ASLOB COLLATE database_default
	WHERE
		T2.EndPeriod='9999/12'
	-- End loss Picks



	-- End Loss/Alae picks



	DELETE IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI WHERE SunPeriod=@Period

	INSERT INTO 
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI
		(
		SunPeriod, 
		PolicySource, 
		Sun_T1_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ActuarialLOB, 
		YearOfAccount, 
		AssumedDirectFlag, 
		TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		WrittenPremUSD,
		UeprUSD,
		EarnPremUSD, 
		EarnCededPremUSD, 
		PaidLossUSD,
		PaidExpUSD, 
		PaidLAEUSD,
		PaidLossCededUSD,
		PaidExpCededUSD, 
		PaidLAECededUSD,
		ReserveUSD,
		ReserveExpUSD,
		ReserveCededUSD,
		ReserveExpCededUSD,
		NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange, 
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange, 
		IBNR_CededAlaeChange, 
		GrossIBNRChange, 
		CededIBNRChange, 
		Accrued_GrossIBNR, 
		Accrued_CededIBNR, 
		LossPickPercentageCeded, 
		TransactionICP, 
		Sol2Key,
		LloydsFlag,
		ContractNumber
		)
	SELECT
		@Period as SunPeriod, 
		--'TIRS' as PolicySource, 
		PolicySource,
		'R' as Sun_T1_Code, 
		SunBranchCode as TransactionBranchCode, 
		InsurerCode as TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ISNULL(ActuarialLOB,'Uncoded') as ActuarialLob, 
		YearOfAccount, 
		'A' as AssumedDirectFlag, 
		ASLOB as TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		SUM(WrittenPremUSD) as WrittenPremUSD,
		SUM(UeprUSD) as UeprUSD,
		SUM(EarnedPremUSD) as EarnPremUSD, 
		0 as EarnCededPremUSD, 
		SUM(PaidLossUSD) as PaidLossUSD,
		SUM(PaidExpUSD) as PaidExpUSD, 
		SUM(PaidLAEUSD) as PaidLAEUSD,
		0 as PaidLossCededUSD,
		0 as PaidExpCededUSD,
		0 as PaidLAECededUSD,
		SUM(ReserveUSD) as ReserveUSD,
		SUM(ReserveExpUSD) as ReserveExpUSD,
		0 as ReserveCededUSD,
		0 as ReserveExpCededUSD,
		SUM(NoClaimRebatePremCreditUSD) as NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		0 as IBNR_GrossLossChange, 
		0 as IBNR_GrossAlaeChange, 
		0 as IBNR_CededLossChange, 
		0 as IBNR_CededAlaeChange, 
		0 as GrossIBNRChange, 
		0 as CededIBNRChange, 
		SUM(CAST(Accrued_GrossIBNR as FLOAT)) as Accrued_GrossIBNR, 
		0 as Accrued_CededIBNR, 
		0 as LossPickPercentageCeded, 
		ICP as TransactionICP, 
		Sol2Key,
		LloydsFlag,
		ContractNumber
	FROM
		#tmpFinalMonthlyIBNR
	GROUP BY
		SunBranchCode, 
		InsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ISNULL(ActuarialLOB,'Uncoded'), 
		YearOfAccount, 
		ASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		ICP,
		ContractNumber,
		LloydsFlag,
		PolicySource,
		Sol2Key
		
		
	UPDATE
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI
	SET	-- Accrued_GrossIBNR - ReserveExpUSD-ReserveUSD-PaidLossUSD-PaidLAEUSD-PaidExpUSD
		GrossIBNRChange=ISNULL(Accrued_GrossIBNR,0) - ISNULL(PaidLossUSD,0) - ISNULL(PaidLaeUSD,0) - /*ISNULL(PaidExpUSD,0) -*/ ISNULL(ReserveUSD,0) - ISNULL(ReserveExpUSD,0),
		CededIBNRChange=ISNULL(Accrued_CededIBNR,0) - ISNULL(PaidLossCededUSD,0) - ISNULL(PaidLaeCededUSD,0) - ISNULL(PaidExpCededUSD,0) - ISNULL(ReserveCededUSD,0) - ISNULL(ReserveExpCededUSD,0)
	WHERE
		SunPeriod=@Period


	-- Calcuate the LOSS/ALAE Amounts for Gross and Ceded
	UPDATE
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI
	SET
		IBNR_GrossLossChange=GrossIBNRChange * IBNR_LossPercentage,
		IBNR_GrossAlaeChange=GrossIBNRChange * IBNR_AlaePercentage,
		IBNR_CededLossChange=CededIBNRChange * IBNR_LossPercentage,
		IBNR_CededAlaeChange=CededIBNRChange * IBNR_AlaePercentage
	WHERE
		SunPeriod=@Period
		

		
		DROP TABLE #mapping
		DROP TABLE #tmpFinalMonthlyIBNR
		DROP TABLE #tmpEarnedPremYTD
END

