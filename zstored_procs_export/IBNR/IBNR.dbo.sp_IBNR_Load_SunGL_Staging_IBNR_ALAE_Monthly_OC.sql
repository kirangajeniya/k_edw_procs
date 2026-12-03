-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_OC

-- sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_OC '2017003'
CREATE PROC dbo.sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_OC
	@Period VARCHAR(7)
AS
BEGIN
	 

	DELETE IBNR.dbo.IBNR_Monthly_SunGL_Staging WHERE Period=@Period

	INSERT INTO IBNR.dbo.IBNR_Monthly_SunGL_Staging
		(
		Period, 
		PolicySource, 
		GrossIBNRChange_Total, 
		CededIBNRChange_Total, 
		LegalEntity, 
		[Description], 
		ANAL_T1, 
		ANAL_T2, 
		AccidentYear, 
		AssumedDirectFlag, 
		StateCode, 
		TransactionASLOB,
		ANAL_T7, 
		PolicyYear, 
		TransactionICP, 
		RiskLocationCountry,
		LloydsFlag,	
		PropCasFlag,		
		OnShoreFlag, 
		USACompany,
		OrigCurCode,
		GrossIBNRChange_Total_OrigCur, 
		CededIBNRChange_Total_OrigCur,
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
		Rpt1CurCode,
		GrossIbnrChangeRpt1,
		CededIbnrChangeRpt1
)
	SELECT 
		SunPeriod as Period,
		PolicySource,
		SUM(GrossIBNRChange) as GrossIBNRChange_Total,
		SUM(CededIBNRChange) as CededIBNRChange_Total,
		T1.TransactionInsurerCode as LegalEntity,
		CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'IBNR CHG' END as [Description],
		CASE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
			ELSE Sun_T1_Code 
		END AS ANAL_T1,
		Sun_T2_Code AS ANAL_T2,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S')  THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END AS ANAL_T7,
		PolicyYear,
		TransactionICP,
		RiskLocationCountry,
		LloydsFlag,
		PropCasFlag,
		OnShoreFlag,
		InsurerMap.USA AS USACompany,
		OrigCurCode,
		SUM(GrossIBNRChangeOrigCur) AS GrossIBNRChange_Total_OrigCur, 
		SUM(CededIBNRChangeOrigCur) AS CededIBNRChange_Total_OrigCur,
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
		Rpt1CurCode,
		SUM(GrossIbnrChangeRpt1) AS GrossIbnrChangeRpt1,
		SUM(CededIbnrChangeRpt1) AS GrossIbnrChangeRpt1
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 INNER JOIN
		IBNR.map.TransactionInsurer InsurerMap ON
			T1.TransactionInsurerCode=InsurerMap.TransactionInsurerCode
	WHERE 
		SunPeriod=@Period
	GROUP BY
		SunPeriod,
		POlicySource,
		T1.TransactionInsurerCode,
		CASE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
			ELSE Sun_T1_Code 
		END,
		Sun_T2_Code ,
		CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END,
		CASE WHEN PolicySource='DRAGON' THEN FinProdGroup ELSE 'IBNR CHG' END,
		PolicyYear,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		TransactionICP,
		RiskLocationCountry,
		LloydsFlag,
		PropCasFlag,
		OnShoreFlag,
		InsurerMap.USA,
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
		GD8,
		Rpt1CurCode





	-- ALAE
	DELETE IBNR.dbo.ALAE_Monthly_SunGL_Staging WHERE Period=@Period

	INSERT INTO
		IBNR.dbo.ALAE_Monthly_SunGL_Staging
		(
		Period, 
		PolicySource, 
		LegalEntity, 
		ANAL_T7, 
		ANAL_T1, 
		ANAL_T2, 
		FinProdGroup, 
		AccidentYear, 
		AssumedDirectFlag, 
		StateCode, 
		TransactionASLOB, 
		PolicyYear,
		TransactionICP, 
		GROSS_ALAE_AMT, 
		CEDED_ALAE_AMT, 
		RiskLocationCountry,
		LloydsFlag,
		PropCasFlag,	
		OnShoreFlag, 
		USACompany,
		OrigCurCode,
		GROSS_ALAE_AMT_OrigCur, 
		CEDED_ALAE_AMT_OrigCur,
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
		CAST(SunPeriod as VARCHAR(10)) as Period,
		CAST(PolicySource as VARCHAR(25)) as PolicySource,
		CAST(Main.TransactionInsurerCode as VARCHAR(25)) as LegalEntity,
		CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END as ANAL_T7,
		CASE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
			ELSE Sun_T1_Code 
		END as ANAL_T1,
		Sun_T2_Code as ANAL_T2,
		CAST(FinProdGroup as VARCHAR(25)) as FinProdGroup,
		AccidentYear,
		CAST(AssumedDirectFlag as VARCHAR(20)) as AssumedDirectFlag,
		CAST(CASE WHEN StateCode ='Not classified at this level' THEN '-9999' ELSE StateCode END as VARCHAR(40)) as StateCode ,
		CAST(TransactionASLOB as VARCHAR(20)) as TransactionASLOB,
		PolicyYear,
		TransactionICP,
		CAST(SUM(IBNR_GrossAlaeChange) as MONEY) as GROSS_ALAE_AMT,
		CAST(SUM(IBNR_CededAlaeChange) as MONEY) as CEDED_ALAE_AMT,
		RiskLocationCountry,
		LloydsFlag,
		PropCasFlag,
		OnShoreFlag,
		US_Insurer.USA AS USACompany,
		OrigCurCode,
		SUM(IBNR_GrossAlaeChangeOrigCur) AS GROSS_ALAE_AMT_OrigCur, 
		SUM(IBNR_CededAlaeChangeOrigCur) AS CEDED_ALAE_AMT_OrigCur,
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
		IBNR.dbo.IBNR_WorkTable_Monthly_Final Main INNER JOIN
		IBNR.map.TransactionInsurer US_Insurer 
			ON Main.TransactionInsurerCode=US_Insurer.TransactionInsurerCode
	WHERE
		SunPeriod=@Period	
		AND US_Insurer.USA=1
	GROUP BY
		SunPeriod,
		PolicySource,
		Main.TransactionInsurerCode,
		CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_BRANCH_CD ELSE TransactionBranchCode END ,
		CASE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
			WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN Sun_T1_Code + 'M'
			ELSE Sun_T1_Code 
		END,
		Sun_T2_Code,
		FinProdGroup,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		PolicyYear,
		TransactionICP,
		RiskLocationCountry,
		LloydsFlag,
		PropCasFlag,
		OnShoreFlag,
		US_Insurer.USA,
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
	HAVING
		ABS(SUM(IBNR_GrossAlaeChange))>0.009 OR ABS(SUM(IBNR_CededAlaeChange))>0.009 OR ABS(SUM(IBNR_GrossAlaeChangeOrigCur))>0.009 OR ABS(SUM(IBNR_CededAlaeChangeOrigCur))>0.009
	
			
END			
