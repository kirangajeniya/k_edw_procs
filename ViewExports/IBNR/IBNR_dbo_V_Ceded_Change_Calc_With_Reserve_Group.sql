CREATE VIEW dbo.V_Ceded_Change_Calc_With_Reserve_Group
AS
SELECT		
		SunPeriod, PolicySource, 
		CASE WHEN T2.RESERVEGROUP IS NULL THEN 'Uncoded' ELSE T2.RESERVEGROUP END ActuarialLOB,
		Sun_T1_Code, Sun_T2_Code, TransactionBranchCode, TransactionInsurerCode, 
		FinProdGroup, PolicyYear, AccidentYear, TransactionASLOB, 
		CededIBNR_Qtr_Change, CededIBNR_CurrentQTR, CededIBNR_ChangeMth, CededIBNR_PreviousQTR
	FROM
		IBNR.dbo.IBNR_Chg_Calc_Ceded_Quarter_Final_Dragon T1 INNER JOIN
		IBNR.dbo.DW_ALLOC_MAPPING_TABLE T2 ON
			T1.FinProdGroup=T2.FINANCIAL_PRODUCT_GRP

