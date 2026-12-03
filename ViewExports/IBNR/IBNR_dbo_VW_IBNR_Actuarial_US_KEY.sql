

CREATE VIEW  dbo.VW_IBNR_Actuarial_US_KEY   AS
SELECT
  Adj_Qtr_Reserve_Group as ActuarialLob,
  Adj_Qtr_Accident_Year as AccidentYear,
  Adj_Qtr_Gross_IBNR as GroupTotal_GrossIBNR,
  Adj_Qtr_Ceded_IBNR as GroupTotal_CededIBNR,
  Adj_Qtr_Period AS Adj_Qtr_Period,
  ISNULL(AdhocAllocationFlag,0) AS AdhocAllocationFlag
FROM
  IBNR.dbo.Adjustments_Qtr (NOLOCK)
WHERE
  PolicySource='GENIUS' and Region='USA'



