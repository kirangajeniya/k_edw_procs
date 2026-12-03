

CREATE VIEW dbo.VW_IBNR_ADJCededpolicy_US_CAT_DRAGON
AS
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,       
		StateCode,
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		T5.CededPolicyNumber,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR,
		Adj_Qtr_Period,
		AdhocAllocationFlag
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP  
	WHERE      
		T5.PolicySource='DRAGON' 
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')


