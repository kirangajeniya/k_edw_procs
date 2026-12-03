-- Database: LRD
-- Schema: dbo
-- Procedure: Load_LossReserveDisclosure_Triangle


--EXEC Load_LossReserveDisclosure_Triangle 2015
CREATE PROCEDURE dbo.Load_LossReserveDisclosure_Triangle
	@LRD_ReportYear INT
AS 

BEGIN


--DECLARE @LRD_ReportYear INT = '2015';

DELETE FROM LRD.dbo.LossReserveDisclosure_Triangle WHERE LRD_ReportYear=@LRD_ReportYear
INSERT INTO LRD.dbo.LossReserveDisclosure_Triangle
    (
    LRD_ReportYear,
    Segment ,
    ProductGroup ,
	AAO_Topside_Flag,
    ReportingYear,
    AccidentYear,
    NetIbnrUSD,
    NetPaidClaimRevalueUSD,
    NetReserveRevalueUSD
    )

SELECT
    @LRD_ReportYear LRD_ReportYear,
    Segment ,
    ProductGroup ,
	IIF(SourceOfData='AAO ACQ',1,0) ,
    ReportingYear,
    AccidentYear,
    SUM(NetIbnrUSD) AS NetIbnrUSD,
    SUM(NetPaidClaimRevalueUSD) AS NetPaidClaimRevalueUSD,
    SUM(NetReserveRevalueUSD) AS NetReserveRevalueUSD
FROM
    LRD.dbo.LossReserveDisclosure_Detail
WHERE
    LRD_ReportYear=@LRD_ReportYear
	AND ReportingYear <=  @LRD_ReportYear
GROUP BY 
    LRD_ReportYear,
    Segment ,
    ProductGroup ,
	IIF(SourceOfData='AAO ACQ',1,0),
    ReportingYear,
    AccidentYear
ORDER BY
    1,2,3,4,5

;WITH allyears AS (
SELECT DISTINCT D.ReportingYear D_year FROM LossReserveDisclosure_Triangle D WHERE D.LRD_ReportYear=@LRD_ReportYear
UNION
SELECT DISTINCT D.accidentyear D_year FROM LossReserveDisclosure_Triangle d WHERE D.LRD_ReportYear=@LRD_ReportYear
)


,tally AS (

SELECT DISTINCT D.D_year ReportingYear
, D2.D_year AS accidentyear FROM allyears D
CROSS JOIN allyears D2
WHERE  D2.D_year<= D.D_year
)


--DECLARE @MAXYEAR  int  
--SELECT @MAXYEAR= MAX(reportingyear) FROM LRD.dbo.LossReserveDisclosure_Triangle  WHERE LRD_ReportYear=@LRD_ReportYear

-- ;WITH Tally (N) AS 
--        ( 
--         SELECT @MAXYEAR  UNION ALL 
--         SELECT N-1 FROM Tally WHERE N > @MAXYEAR  -6
--        ) 

INSERT INTO LRD.dbo.LossReserveDisclosure_Triangle
    (
    LRD_ReportYear,
    Segment ,
    ProductGroup ,
	AAO_Topside_Flag,
    ReportingYear,
    AccidentYear,
    NetIbnrUSD,
    NetPaidClaimRevalueUSD,
    NetReserveRevalueUSD
    )




SELECT @LRD_ReportYear,  a.segment, a.ProductGroup,a.AAO_Topside_Flag, a.ReportingYear,a.AccidentYear ,
        CAST(0 AS MONEY) AS NetIbnrUSD ,
        CAST(0 AS MONEY) AS NetPaidClaimRevalueUSD ,
        CAST(0 AS MONEY) AS NetReserveRevalueUSD
from
(
 SELECT T3.Segment,T3.ProductGroup,T3.AAO_Topside_Flag, T.ReportingYear AS ReportingYear ,T.accidentyear AS AccidentYear
FROM tally T 
   CROSS JOIN (SELECT DISTINCT Segment , ProductGroup, 	AAO_Topside_Flag FROM      LRD.dbo.LossReserveDisclosure_Triangle WHERE LRD_ReportYear=@LRD_ReportYear) T3
 EXCEPT 
SELECT DISTINCT Segment ,   ProductGroup,AAO_Topside_Flag, ReportingYear, AccidentYear  FROM      LRD.dbo.LossReserveDisclosure_Triangle WHERE LRD_ReportYear=@LRD_ReportYear
) a
WHERE a.Segment IS NOT null
	AND a.ReportingYear <=  @LRD_ReportYear



END
