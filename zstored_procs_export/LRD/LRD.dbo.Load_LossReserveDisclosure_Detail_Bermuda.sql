-- Database: LRD
-- Schema: dbo
-- Procedure: Load_LossReserveDisclosure_Detail_Bermuda



CREATE PROCEDURE dbo.Load_LossReserveDisclosure_Detail_Bermuda
	@LRD_ReportYear INT
AS 

BEGIN


DELETE FROM LRD.dbo.LossReserveDisclosure_Detail_Bermuda WHERE LRD_ReportYear=@LRD_ReportYear;

INSERT INTO  lrd.dbo.LossReserveDisclosure_Detail_Bermuda
	(
    LRD_ReportYear,
    Segment,
    ProductGroup,
    SourceOfData,
    ReportingYear,
    ActuarialLob,
    TransactionInsurerCode,
    TransactionBranchCode,
    SunT1Code,
    SunT2Code,
    FinProdGroup,
    PolicyYear,
    AccidentYear,
    Sol2Key,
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
    division_nm,
    dept_nm,
    sub_dept_nm,
    PolicyNumber,
    CededPolicyNumber,
    ClaimNumber,
    GrossIbnrUSD,
    CededIbnrUSD,
    NetIbnrUSD,
    GrossPaidClaimUSD,
    CededPaidClaimUSD,
    NetPaidClaimUSD,
    GrossPaidClaimRevalueUSD,
    CededPaidClaimRevalueUSD,
    NetPaidClaimRevalueUSD,
    GrossReserveUSD,
    CededReserveUSD,
    NetReserveUSD,
    GrossReserveRevalueUSD,
    CededReserveRevalueUSD,
    NetReserveRevalueUSD,
    GrossIndemnityIncurredOrigCur
	)	
SELECT 
    LRD_ReportYear,
    Segment,
    ProductGroup,
    SourceOfData,
    ReportingYear,
    ActuarialLob,
    TransactionInsurerCode,
    TransactionBranchCode,
    SunT1Code,
    SunT2Code,
    FinProdGroup,
    PolicyYear,
    AccidentYear,
    Sol2Key,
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
    division_nm,
    dept_nm,
    sub_dept_nm,
    PolicyNumber,
    CededPolicyNumber,
    ClaimNumber,
    GrossIbnrUSD,
    CededIbnrUSD,
    NetIbnrUSD,
    GrossPaidClaimUSD,
    CededPaidClaimUSD,
    NetPaidClaimUSD,
    GrossPaidClaimRevalueUSD,
    CededPaidClaimRevalueUSD,
    NetPaidClaimRevalueUSD,
    GrossReserveUSD,
    CededReserveUSD,
    NetReserveUSD,
    GrossReserveRevalueUSD,
    CededReserveRevalueUSD,
    NetReserveRevalueUSD,
    GrossIndemnityIncurredOrigCur
FROM 
	lrd.dbo.LossReserveDisclosure_Detail
WHERE 
	LRD_ReportYear=@LRD_ReportYear AND 
	ISNULL(L01,'') NOT IN ('LSL','LSS','LCM') 


END
