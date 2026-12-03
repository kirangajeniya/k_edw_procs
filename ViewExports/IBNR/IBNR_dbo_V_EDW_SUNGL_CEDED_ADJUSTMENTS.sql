

CREATE VIEW [dbo].[V_EDW_SUNGL_CEDED_ADJUSTMENTS]
	AS
		SELECT     
			CAST(SunPeriod AS VARCHAR(10)) AS Period, 
			CASE WHEN TransactionInsurerCode = 'AWNAC' THEN 'NUIC' ELSE TransactionInsurerCode END AS InsurerCode, 
			T1.finprodgroup, 
			T1.accidentyear, 
			T1.PolicyYear AS PolicyYear, 
			T1.TransactionBranchCode BranchCode, 
			'Yes' as swingrated, 
			T1.LayerNum, 
			T1.FinTreaty as treatylayer, 
			SUM(T1.cededpremiumchange) AS cededpremiumchange, 
			Sun_T1_Code, 
			Sun_T2_Code,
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
			SUM(T1.cededpremiumchange) AS CededPremiumChangeOrigCur /* This value will ALWAYS be USD as per Actuarial for swing rated treaties*/
		FROM        
			IBNR.dbo.IBNR_History_SwingRated T1 
		GROUP BY 
			CAST(SunPeriod AS VARCHAR(10)), 
			CASE WHEN TransactionInsurerCode = 'AWNAC' THEN 'NUIC' ELSE TransactionInsurerCode END, 
			T1.finprodgroup, 
			T1.accidentyear, 
			T1.PolicyYear, 
			T1.TransactionBranchCode, 
--			T1.swingrated, 
			T1.LayerNum, 
			T1.FinTreaty, 
			Sun_T1_code, 
			Sun_T2_code,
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
			OrigCurCode
		HAVING
		ABS(SUM(T1.cededpremiumchange)) >0.009



