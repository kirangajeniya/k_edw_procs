

CREATE VIEW V_LossReserveDisclosure_Triangle_Running_Total_Bermuda
AS 

WITH t AS (
SELECT
    LRD_ReportYear,
    Segment ,
    ProductGroup ,
	AAO_Topside_Flag,
    ReportingYear,
    AccidentYear,
    SUM(NetIbnrUSD) AS NetIbnrUSD,
    SUM(NetPaidClaimRevalueUSD) AS NetPaidClaimRevalueUSD,
    SUM(NetReserveRevalueUSD) AS NetReserveRevalueUSD
FROM
    LRD.dbo.LossReserveDisclosure_Triangle_Bermuda
GROUP BY 
    LRD_ReportYear,
    Segment ,
    ProductGroup ,
	AAO_Topside_Flag,
    ReportingYear,
    AccidentYear
)

, RT AS (
SELECT
   LRD_ReportYear,
  Segment ,
   ProductGroup ,
	AAO_Topside_Flag,
    ReportingYear,
    AccidentYear,
    NetIbnrUSD,
    SUM(NetPaidClaimRevalueUSD) OVER (Partition by LRD_ReportYear,Segment, ProductGroup,AAO_Topside_Flag, AccidentYear ORDER by   ReportingYear) NetPaidClaimRevalueITDUSD,
    SUM(NetReserveRevalueUSD) OVER (Partition BY LRD_ReportYear, Segment, ProductGroup,AAO_Topside_Flag, AccidentYear ORDER by   ReportingYear) NetReserveRevalueITDUSD
FROM T
)

SELECT
RT.LRD_ReportYear,
 Segment ,
   ProductGroup ,
--RT.ReportingYear AS RYold,
   IIF(AAO_Topside_Flag=1, CAST(ReportingYear AS CHAR(4))+ ' Acquisition',CAST(ReportingYear AS CHAR(4))) ReportingYear,
   IIF(AccidentYear <= c.SummaryCutOffYear , 'Prior',CAST( RT.AccidentYear AS CHAR(4))) AS AccidentYear,
    SUM(NetIbnrUSD)NetIbnrUSD,
    SUM(NetPaidClaimRevalueITDUSD)NetPaidClaimRevalueITDUSD,
    SUM(NetReserveRevalueITDUSD) NetReserveRevalueITDUSD,
    SUM(NetIbnrUSD + NetReserveRevalueITDUSD) as NetIBNRplusReserve,
    SUM(NetIbnrUSD + NetPaidClaimRevalueITDUSD + NetReserveRevalueITDUSD) as NetIncurred,
	C.LowerRange
    FROM RT
JOIN LRD.dbo.ReportingYearControl  C ON RT.LRD_ReportYear=C.LRD_ReportYear  
WHERE RT.ReportingYear >= C.LowerRange
AND  NOT ( AccidentYear  <= c.SummaryCutOffYear AND RT.LRD_ReportYear <> RT.ReportingYear)
AND NOT ( RT.AAO_Topside_Flag=1 AND ReportingYear<>'2015')  -- only include 2015 AAO Topsides
GROUP BY RT.LRD_ReportYear,
 Segment ,
   ProductGroup ,
	AAO_Topside_Flag,
	--RT.ReportingYear,
      IIF(AAO_Topside_Flag=1, CAST(ReportingYear AS CHAR(4))+ ' Acquisition',CAST(ReportingYear AS CHAR(4))),
   IIF(AccidentYear <= c.SummaryCutOffYear , 'Prior',CAST( RT.AccidentYear AS CHAR(4))) ,
	C.LowerRange


