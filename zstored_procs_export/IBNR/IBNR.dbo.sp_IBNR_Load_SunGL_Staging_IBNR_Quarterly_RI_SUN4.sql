-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_Quarterly_RI_SUN4

CREATE PROC [dbo].[sp_IBNR_Load_SunGL_Staging_IBNR_Quarterly_RI_SUN4]
	@Period VARCHAR(7)
-- Build Sun Quarterly Transaction table
-- Build Quarterly summary at detail level needed for SunGL
AS
BEGIN
	
	DELETE IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'


	INSERT INTO IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI
		(
		Period, 
		PolicySource, 
		GrossIBNRChange_Total, 
		CededIBNRChange_Total, 
		LegalEntity, 
		CatCode,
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
			sum(GrossIBNRQtrChange)as GrossIBNRChange_Total ,
			sum(CededIBNRQtrChange)as CededIBNRChange_Total ,
			TransactionInsurerCode as LegalEntity, 
			CASE WHEN CatCode in ('-9999','Uncoded') OR CatCode IS NULL THEN '' ELSE  CATCODE END as CATCODE,
			Sun_T1_Code as ANAL_T1, 
			Sun_T2_Code as ANAL_T2, 
			AccidentYear, 
			CASE 
				WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
				ELSE 'A'
			END	as ANAL_T8, 
			TransactionASLOB, 
			TransactionBranchCode as ANAL_T7, 
			YearOfAccount, 
			TransactionICP, 
			T9_PropCasualtyFlag,
			LloydsFlag
		FROM IBNR.dbo.IBNR_History_RI_Changes
		WHERE 
			SunPeriod=@Period
		GROUP BY SunPeriod, 
			PolicySource,
			TransactionInsurerCode, 
			CatCode,
			Sun_T1_Code, 
			Sun_T2_Code, 
			AccidentYear, 
			CASE 
				WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
				ELSE 'A'
			END, 
			TransactionASLOB, 
			TransactionBranchCode, 
			YearOfAccount, 
			TransactionICP, 
			T9_PropCasualtyFlag,
			LloydsFlag
			HAVING 
			( sum(GrossIBNRQtrChange) not between -.005 and  .005 OR  sum(CededIBNRQtrChange) not between -.005 and  .005)
			--(sum(GrossIBNRQtrChange)<>0 OR sum(CededIBNRQtrChange)<>0)

		
	-- ALAE
	DELETE IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'

	INSERT INTO
		IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI
		(
			Period, 
			PolicySource, 
			LegalEntity, 
			CatCode,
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
			CASE WHEN CatCode in ('-9999','Uncoded') OR CatCode IS NULL THEN '' ELSE  CATCODE END as CATCODE, 
			TransactionBranchCode as ANAL_T7,
			Sun_T1_Code as ANAL_T1,
			Sun_T2_Code as ANAL_T2,
			AccidentYear,
			CASE 
				WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
				ELSE 'A'
			END	as ANAL_T8, 
			TransactionASLOB,
			CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount,
			sum(GROSS_ALAE_AMT)as GROSS_ALAE_AMT ,
			sum(CEDED_ALAE_AMT)as CEDED_ALAE_AMT ,
			TransactionICP,
			T9_PropCasualtyFlag,
			LloydsFlag
		FROM IBNR.dbo.IBNR_History_RI_Changes C 
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
			ON C.transactionaslob=P.ASLOB   --COLLATE database_default
				and	P.EndPeriod='9999/12'
		WHERE 
			SunPeriod=@Period and 
			TransactionInsurerCode =('AUR')
		group by
			SunPeriod ,
			PolicySource ,
			TransactionInsurerCode ,
			TransactionBranchCode ,
			CatCode,
			Sun_T1_Code ,
			Sun_T2_Code ,
			AccidentYear,
			CASE 
				WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
				ELSE 'A'
			END	, 
			TransactionASLOB,
			CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END ,
			TransactionICP,
			T9_PropCasualtyFlag,
			LloydsFlag	
		Having 	 
		ABS(SUM(GROSS_ALAE_AMT))>0.009 OR 
		ABS(SUM(CEDED_ALAE_AMT))>0.009			
END			
