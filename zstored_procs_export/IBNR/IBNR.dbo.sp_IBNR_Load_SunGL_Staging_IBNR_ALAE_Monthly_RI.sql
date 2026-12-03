-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_RI

-- sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_RI '2019006'
CREATE PROC dbo.sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Monthly_RI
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
		LloydsFlag,
		OrigCurCode,
		GrossIBNRChange_Total_Orig,
		CededIBNRChange_Total_Orig,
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
		gd8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice
		)
	SELECT 
		SunPeriod, 
		PolicySource, 
		SUM(GrossIBNRChange) as GrossIBNRChange_Total, 
		0.0 as CededIBNRChange_Total, 
		TransactionInsurerCode as LegalEntity, 
		Sun_T1_Code as ANAL_T1, 
		Sun_T2_Code as ANAL_T2, 
		AccidentYear, 
		CASE 
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag
			ELSE AssumedDirectFlag
		END	as ANAL_T8, 
		TransactionASLOB, 
		TransactionBranchCode as ANAL_T7, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag,
		OrigCurCode,
		SUM(GrossIBNRChangeOrig)  as GrossIBNRChange_Total_Orig,
		0.0  as CededIBNRChange_Total_Orig,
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
		IIF (l01='ASC', 'OTHERS','') AS GD8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		T1.ReportingOffice
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI T1 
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
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN  OnShoreFlag
			ELSE AssumedDirectFlag
		END, 
		TransactionASLOB, 
		TransactionBranchCode, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag,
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
		RPTCURR1_CD,
		RPTCURR2_CD,
		T1.ReportingOffice,
		SIGN(GrossIBNRChangeOrig)
	HAVING 
		(SUM(GrossIBNRChange)<>0 OR SUM(GrossIBNRChangeOrig)<>0)
	UNION
	SELECT 
		SunPeriod, 
		PolicySource, 
		0.0 as GrossIBNRChange_Total, 
		SUM(CededIBNRChange) as CededIBNRChange_Total, 
		TransactionInsurerCode as LegalEntity, 
		Sun_T1_Code as ANAL_T1, 
		Sun_T2_Code as ANAL_T2, 
		AccidentYear, 
		CASE 
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag
			ELSE AssumedDirectFlag
		END	as ANAL_T8, 
		TransactionASLOB, 
		TransactionBranchCode as ANAL_T7, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag,
		OrigCurCode,
		0.0 as GrossIBNRChange_Total_Orig,
		SUM(CededIBNRChangeOrig) as CededIBNRChange_Total_Orig,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		ISNULL(SUBSTRING(ibnr.[L07], 1, 3),'ZZZ') + ISNULL(CONVERT(VARCHAR(20), tph.[FairfaxAbbrv]), 'ZZZ') [L07],
		L08,
		L09,
		L10, 
		GD1,
		IIF (l01='ASC', 'OTHERS','') AS GD8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ibnr.ReportingOffice
	FROM	IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI ibnr 
	LEFT JOIN [EDW_PREPROD].[dbo].[TIRS_PARTICIPANT_HISTORY] tph ON ibnr.[ContractNumber] = tph.[CONTRACT_NBR] COLLATE DATABASE_DEFAULT AND tph.[RowIsCurrent] = 'Y'
	WHERE 	SunPeriod=@Period
	GROUP BY
		SunPeriod,
		PolicySource, 
		TransactionInsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		AccidentYear, 
		CASE 
			WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN  OnShoreFlag
			ELSE AssumedDirectFlag
		END, 
		TransactionASLOB, 
		TransactionBranchCode, 
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END, 
		TransactionICP, 
		T9_PropCasualtyFlag,
		LloydsFlag,
		OrigCurCode,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		ISNULL(SUBSTRING(ibnr.[L07], 1, 3),'ZZZ') + ISNULL(CONVERT(VARCHAR(20), tph.[FairfaxAbbrv]), 'ZZZ'),
		L08,
		L09,
		L10, 
		GD1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ibnr.ReportingOffice,
		SIGN(CededIBNRChange)
	HAVING 
		(SUM(CededIBNRChange)<>0 OR SUM(CededIBNRChangeOrig)<>0)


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
		GROSS_ALAE_AMT_ORIG,
		CEDED_ALAE_AMT_ORIG,
		TransactionICP, 
		T9_PropCasualtyFlag,
		lloydsflag,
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
		gd8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice
		)
	SELECT
		SunPeriod as Period,
		PolicySource as PolicySource,
		TransactionInsurerCode as LegalEntity,
		TransactionBranchCode as ANAL_T7,
		Sun_T1_Code as ANAL_T1,
		Sun_T2_Code as ANAL_T2,
		AccidentYear,
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag ELSE AssumedDirectFlag END as AssumedDirectFlag,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount,
		SUM(IBNR_GrossAlaeChange) as GROSS_ALAE_AMT,
		0.0 as CEDED_ALAE_AMT,
		SUM(IBNR_GrossAlaeChangeOrig) AS GROSS_ALAE_AMT_ORIG,
		0.0 AS CEDED_ALAE_AMT_ORIG,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag,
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
		IIF (l01='ASC', 'OTHERS','') AS GD8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI alae 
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
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag ELSE AssumedDirectFlag END,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END ,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag,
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
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice,
		SIGN(IBNR_GrossAlaeChangeOrig)
	HAVING 
		ABS(SUM(IBNR_GrossAlaeChange))>0.009 OR ABS(SUM(IBNR_GrossAlaeChangeOrig))>0.009
	UNION
	SELECT
		SunPeriod as Period,
		PolicySource as PolicySource,
		TransactionInsurerCode as LegalEntity,
		TransactionBranchCode as ANAL_T7,
		Sun_T1_Code as ANAL_T1,
		Sun_T2_Code as ANAL_T2,
		AccidentYear,
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag ELSE AssumedDirectFlag END as AssumedDirectFlag,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END as YearOfAccount,
		0.0 as GROSS_ALAE_AMT,
		SUM(IBNR_CededAlaeChange) as CEDED_ALAE_AMT,
		0.0 AS GROSS_ALAE_AMT_ORIG,
		SUM(IBNR_CededAlaeChangeOrig) AS CEDED_ALAE_AMT_ORIG,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag,
		OrigCurCode,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		ISNULL(SUBSTRING(alae.[L07], 1, 3),'ZZZ') + ISNULL(CONVERT(VARCHAR(20), tph.[FairfaxAbbrv]), 'ZZZ') [L07],
		L08,
		L09,
		L10, 
		GD1,
		IIF (l01='ASC', 'OTHERS','') AS GD8,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI alae 
	LEFT JOIN [EDW_PREPROD].[dbo].[TIRS_PARTICIPANT_HISTORY] tph ON alae.[ContractNumber] = tph.[CONTRACT_NBR] COLLATE DATABASE_DEFAULT AND tph.[RowIsCurrent] = 'Y'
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
		CASE WHEN ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag ELSE AssumedDirectFlag END,
		TransactionASLOB,
		CASE WHEN LloydsFlag=1 THEN YearOfAccount ELSE NULL END ,
		TransactionICP,
		T9_PropCasualtyFlag,
		LloydsFlag,
		OrigCurCode,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		ISNULL(SUBSTRING(alae.[L07], 1, 3),'ZZZ') + ISNULL(CONVERT(VARCHAR(20), tph.[FairfaxAbbrv]), 'ZZZ'),
		L08,
		L09,
		L10, 
		GD1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		ReportingOffice,
		SIGN(IBNR_CededAlaeChange)
	HAVING 
		ABS(SUM(IBNR_CededAlaeChange))>0.009 OR ABS(SUM(IBNR_CededAlaeChangeOrig))>0.009

					
END			
