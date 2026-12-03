CREATE VIEW  dbo.DirectClaimCountByAccidentYear_Bermuda
AS
	SELECT 
		LRD_ReportYear,segment, ProductGroup,AccidentYear,COUNT(DISTINCT ClaimNumber) AS ClaimCount 
	FROM
		(
			SELECT 	
				LRD_ReportYear,segment, ProductGroup,AccidentYear,ClaimNumber
			FROM 
				lrd.dbo.LossReserveDisclosure_Detail_Bermuda
			WHERE Segment<>'Reinsurance' 
			GROUP BY 
				LRD_ReportYear,segment, ProductGroup,AccidentYear,ClaimNumber
			HAVING  SUM(GrossIndemnityIncurredOrigCur)>1
		) ClaimQuery
	GROUP BY 
		LRD_ReportYear,segment, ProductGroup,AccidentYear
UNION ALL
	SELECT 
		LRD_ReportYear,segment, ProductGroup,AccidentYear,SUM(ClaimCount) AS ClaimCount 
	FROM
		stgEDW.AAO_Manual_ClaimCount
	GROUP BY 
		LRD_ReportYear,segment, ProductGroup,AccidentYear



