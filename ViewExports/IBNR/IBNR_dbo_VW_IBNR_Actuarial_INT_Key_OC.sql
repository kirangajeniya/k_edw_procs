


CREATE VIEW dbo.VW_IBNR_Actuarial_INT_Key_OC
AS
	SELECT
		Adj_Qtr_Reserve_Group  COLLATE DATABASE_DEFAULT AS ActuarialLob,
		Adj_Qtr_Accident_Year  COLLATE DATABASE_DEFAULT AS AccidentYear,
		Adj_Qtr_Gross_IBNR   AS GroupTotal_GrossIBNR,
		Adj_Qtr_Ceded_IBNR   AS GroupTotal_CededIBNR,
		Adj_Qtr_Period AS Adj_Qtr_Period,
		ISNULL(AdhocAllocationFlag,0) AS AdhocAllocationFlag
	FROM
		IBNR.dbo.Adjustments_Qtr (NOLOCK)
	WHERE
		PolicySource='GENIUS' AND Region='INT'
		AND (Adj_Qtr_Gross_IBNR<>0 OR Adj_Qtr_Ceded_IBNR<>0)


