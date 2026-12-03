

CREATE VIEW dbo.VW_IBNR_ADJCededpolicy_US_CAT
AS
SELECT DISTINCT
PolicySource,
Adj_Qtr_Accident_Year,
Insurer AS InsurerCode,
Adj_Qtr_Branch AS BranchCode,
StateCode,
ASLOB,
Adj_Qtr_Reserve_Group,
CATCODE,
Adj_Qtr_Gross_IBNR,
Adj_Qtr_Ceded_IBNR,
Adj_Qtr_Period,
CededPolicyNumber,
ISNULL(AdhocAllocationFlag,0) as AdhocAllocationFlag
FROM
IBNR.dbo.Adjustments_Qtr_US_CAT T5 (NOLOCK) LEFT OUTER JOIN
SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 (NOLOCK)
ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP
WHERE T5.PolicySource='GENIUS'
AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')



