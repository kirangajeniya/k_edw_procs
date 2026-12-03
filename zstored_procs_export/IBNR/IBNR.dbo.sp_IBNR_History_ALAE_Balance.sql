-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_History_ALAE_Balance

-- dbo.sp_IBNR_History_ALAE_Balance '2017003'
CREATE PROCEDURE [dbo].[sp_IBNR_History_ALAE_Balance]
	@Period VARCHAR(10)
AS 
BEGIN

	IF EXISTS(SELECT TOP 1 SunPeriod FROM IBNR.dbo.IBNR_History_ALAE_Balance WHERE SunPeriod=@Period )  
	DELETE IBNR.[dbo].[IBNR_History_ALAE_Balance] WHERE SunPeriod=@Period

	INSERT INTO IBNR.[dbo].[IBNR_History_ALAE_Balance]
			   ([SunPeriod]
			   ,[Period]
			   ,[PolicySource]
			   ,[Sun_T1_Code]
			   ,[Sun_T2_Code]
			   ,[TransactionBranchCode]
			   ,[TransactionInsurerCode]
			   ,[AccidentYear]
			   ,[ActuarialLOB]
			   ,[AssumedDirectFlag]
			   ,[FinProdGroup]
			   ,[StateCode]
			   ,[PolicyYear]
			   ,[TransactionASLOB]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[IBNR_AlaePercentage]
			   ,[IBNR_LossPercentage]
			   ,[GrossALAE]
			   ,[CededALAE]
			   ,[GrossLOSS]
			   ,[CededLOSS]
			   ,[CatCode]
			   ,[TableSource]
			   ,[TransactionICP]
			   ,[Sol2Key]
			   ,[AwwFlag]
			   ,[MasterAffiliateFlag]
			   ,[AFFILIATE_BRANCH_CD]
			   ,[AFFILIATE_DEPT_CD]
			   ,[AFFILIATE_GL_T1CODE]
			   ,[MasterRegion]
			   ,[AssuredCountry]
			   ,[RiskLocationCountry],
				AllocationSource,
				OrigCurCode, 
				GrossIbnrOrigCur,
				CededIbnrOrigCur,
				GrossAlaeOrigCur,
				GrossLossOrigCur,
				CededLossOrigCur,
				CededAlaeOrigCur,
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
				GD8
			   )
	SELECT
				SunPeriod, 
				SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2) AS  Period,
				PolicySource,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				T1.TransactionInsurerCode, 
				AccidentYear,
				ActuarialLOB,
				AssumedDirectFlag,
				ISNULL(FinProdGroup,'Uncoded'),
				StateCode, 
				PolicyYear,
				TransactionASLOB, 
				SUM(GrossIBNR) AS GrossIBNR,
				SUM(CededIBNR) AS CededIBNR,
				AlaePercentage, 
				LossPercentage, 
				SUM(GrossALAEIBNR) AS GrossALAE ,
				SUM(CededALAEIBNR) AS CededALAE,
				SUM(GrossLOSSIBNR) AS GrossLOSS,
				SUM(CededLOSSIBNR) AS CededLOSS,
				CatCode, 
				AllocationSource,
				TransactionICP,
				Sol2Key, 
				AwwFlag, 
				MasterAffiliateFlag, 
				AFFILIATE_BRANCH_CD, 
				AFFILIATE_DEPT_CD, 
				AFFILIATE_GL_T1CODE, 
				MasterRegion,
				AssuredCountry,
				RiskLocationCountry,
				AllocationSource,
				OrigCurCode, 
				SUM(GrossIbnrOrigCur) AS GrossIbnrOrigCur,
				SUM(CededIbnrOrigCur) AS CededIbnrOrigCur,
				SUM(GrossIbnrOrigCur * AlaePercentage) AS GrossAlaeOrigCur,
				SUM(GrossIbnrOrigCur * LossPercentage) AS  GrossLossOrigCur,
				SUM(CededIbnrOrigCur * AlaePercentage) AS  CededLossOrigCur,
				SUM(CededIbnrOrigCur * LossPercentage) AS  CededAlaeOrigCur,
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
				GD8
	FROM	
		IBNR.dbo.IBNR_History_Direct_Detail T1 INNER JOIN
		IBNR.map.TransactionInsurer T2 ON T2.TransactionInsurerCode = T1.TransactionInsurerCode
	WHERE
		SunPeriod=@Period
		AND T2.USA=1
	GROUP BY 
			SunPeriod, 
			PolicySource,
			Sun_T1_Code, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			T1.TransactionInsurerCode, 
			AccidentYear,
			ActuarialLOB,
			AssumedDirectFlag,
			ISNULL(FinProdGroup,'Uncoded'),
			StateCode, 
			PolicyYear,
			TransactionASLOB, 
			AlaePercentage, 
			LossPercentage, 
			CatCode, 
			AllocationSource,
			TransactionICP,
			Sol2Key, 
			AwwFlag, 
			MasterAffiliateFlag, 
			AFFILIATE_BRANCH_CD, 
			AFFILIATE_DEPT_CD, 
			AFFILIATE_GL_T1CODE, 
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			AllocationSource,
			OrigCurCode, 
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
			GD8

END
