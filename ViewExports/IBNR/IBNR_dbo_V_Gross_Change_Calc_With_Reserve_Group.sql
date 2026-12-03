CREATE VIEW dbo.V_Gross_Change_Calc_With_Reserve_Group
AS
SELECT     T1.SunPeriod, T1.PolicySource, CASE WHEN T2.RESERVEGROUP IS NULL THEN 'Uncoded' ELSE T2.RESERVEGROUP END AS ActuarialLOB, 
                      T1.Sun_T1_Code, T1.Sun_T2_Code, T1.TransactionBranchCode, T1.TransactionInsurerCode, T1.AssumedDirectFlag, T1.StateCode, T1.FinProdGroup, 
                      T1.PolicyYear, T1.AccidentYear, T1.TransactionASLOB, T1.GrossIBNR_Qtr_Change, T1.GrossIBNR_CurrentQTR, T1.GrossIBNR_ChangeMth, 
                      T1.GrossIBNR_PreviousQTR, T1.CatLoss, T1.TopSideIBNR
FROM         dbo.IBNR_Chg_Calc_Gross_Quarter_Final AS T1 LEFT OUTER JOIN
                      dbo.DW_ALLOC_MAPPING_TABLE AS T2 ON T1.FinProdGroup = T2.FINANCIAL_PRODUCT_GRP

