-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_RI_SUN4



CREATE PROCEDURE dbo.[sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_RI_SUN4]
	@Period VARCHAR(7)
-- Build Sun Monthly Transaction table
-- Build monthly summary at detail level needed for SunGL
AS
BEGIN
	
	DELETE IBNR.dbo.IBNR_Monthly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'

	INSERT INTO IBNR.dbo.IBNR_Monthly_SunGL_Staging_RI
		(
		Period, 
		PolicySource, 
		GrossIBNRChange_Total, 
		CededIBNRChange_Total, 
		LegalEntity, 
		ANAL_T1, 
		ANAL_T2, 
		AccidentYear, 
		ANAL_T8, 
		TransactionASLOB, 
		ANAL_T7, 
		YearOfAccount, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag
		)
	SELECT 
		SunPeriod, 
		PolicySource, 
		SUM(GrossIBNRChange) as GrossIBNRChange_Total, 
		SUM(CededIBNRChange) as CededIBNRChange_Total, 
		TransactionInsurerCode as LegalEntity, 
		Sun_T1_Code as ANAL_T1, 
		Sun_T2_Code as ANAL_T2, 
		AccidentYear, 
		CASE 
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
			ELSE AssumedDirectFlag
		END	as ANAL_T8, 
		TransactionASLOB, 
		TransactionBranchCode as ANAL_T7, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI_SUN4 T1 
	WHERE 
		SunPeriod=@Period
	GROUP BY
		SunPeriod,
		PolicySource, 
		TransactionInsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		AccidentYear, 
		CASE 
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN  OnShoreFlag
			ELSE AssumedDirectFlag
		END, 
		TransactionASLOB, 
		TransactionBranchCode, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag
	HAVING 
		(SUM(GrossIBNRChange)<>0 OR SUM(CededIBNRChange)<>0)

	-- ALAE
	DELETE IBNR.dbo.ALAE_Monthly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'

	INSERT INTO
		IBNR.dbo.ALAE_Monthly_SunGL_Staging_RI
		(
		Period, 
		PolicySource, 
		LegalEntity, 
		ANAL_T7, 
		ANAL_T1, 
		ANAL_T2, 
		AccidentYear, 
		ANAL_T8, 
		TransactionASLOB, 
		YearOfAccount, 
		GROSS_ALAE_AMT, 
		CEDED_ALAE_AMT, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		lloydsflag
		)
	SELECT
		SunPeriod as Period,
		PolicySource as PolicySource,
		TransactionInsurerCode as LegalEntity,
		TransactionBranchCode as ANAL_T7,
		Sun_T1_Code as ANAL_T1,
		Sun_T2_Code as ANAL_T2,
		AccidentYear,
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag ELSE AssumedDirectFlag END as AssumedDirectFlag,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount,
		SUM(IBNR_GrossAlaeChange) as GROSS_ALAE_AMT,
		SUM(IBNR_CededAlaeChange) as CEDED_ALAE_AMT,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI_SUN4
	WHERE
		SunPeriod=@Period	AND
		TransactionInsurerCode =('AUR')
	GROUP BY
		SunPeriod,
		PolicySource,
		TransactionInsurerCode ,
		TransactionBranchCode,
		Sun_T1_Code,
		Sun_T2_Code,
		AccidentYear,
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag ELSE AssumedDirectFlag END,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END ,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag
	HAVING 
		ABS(SUM(IBNR_GrossAlaeChange))>0.009 OR 
		ABS(SUM(IBNR_CededAlaeChange))>0.009
				

					
END			
