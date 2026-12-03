-- Database: LRD
-- Schema: ffx
-- Procedure: Load_LossReserveDisclosure_Detail

--  ffx.Load_LossReserveDisclosure_Detail 2019009
CREATE PROCEDURE ffx.Load_LossReserveDisclosure_Detail 	@SunPeriod VARCHAR(7)

AS 

BEGIN

DECLARE @LRD_ReportYear INT=DATEPART(YEAR,CAST(LEFT(@SunPeriod,4) + '-' + RIGHT(@Sunperiod,2) + '-01' AS DATETIME))
DECLARE @QTR TINYINT =  DATEPART(QUARTER,CAST(LEFT(@SunPeriod,4) + '-' + RIGHT(@Sunperiod,2) + '-01' AS DATETIME))


DELETE ffx.LossReserveDisclosure_Detail WHERE SunPeriod=@SunPeriod
	
INSERT INTO LRD.ffx.LossReserveDisclosure_Detail
       (
		LRD_ReportYear,
		SunPeriod,
		Qtr,
		Segment,
		ProductGroup,
		SourceOfData,
		ReportingYear,
		ActuarialLob,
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
		GrossIbnrUSD,
		CededIbnrUSD,
		NetIbnrUSD,
		GrossPaidClaimUSD ,
		CededPaidClaimUSD ,
		NetPaidClaimUSD,
		GrossPaidClaimRevalueUSD ,
		CededPaidClaimRevalueUSD ,
		NetPaidClaimRevalueUSD ,
		GrossReserveUSD ,
		CededReserveUSD ,
		NetReserveUSD,
		GrossReserveRevalueUSD ,
		CededReserveRevalueUSD ,
		NetReserveRevalueUSD ,
		GrossIndemnityIncurredOrigCur 
       )
SELECT 
		@LRD_ReportYear AS LRD_ReportYear, 
		@SunPeriod AS SunPeriod,
		@Qtr AS QTR,
		Segment,
		ProductGroup,
		SourceOfData,
		ReportingYear, 
		ActuarialLob, 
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
		SUM(GrossIbnrUSD) AS GrossIbnrUSD, 
		SUM(CededIbnrUSD) AS CededIbnrUSD, 
		SUM(NetIbnrUSD) AS NetIbnrUSD,
		SUM(GrossPaidClaimUSD) AS GrossPaidClaimUSD, 
		SUM(CededPaidClaimUSD) AS CededPaidClaimUSD, 
		SUM(NetPaidClaimUSD) AS NetPaidClaimUSD, 
		SUM(GrossPaidClaimRevalueUSD) AS GrossPaidClaimRevalueUSD, 
		SUM(CededPaidClaimRevalueUSD) AS CededPaidClaimRevalueUSD, 
		SUM(NetPaidClaimRevalueUSD) AS NetPaidClaimRevalueUSD, 
		SUM(GrossReserveUSD) AS GrossReserveUSD, 
		SUM(CededReserveUSD) AS CededReserveUSD, 
		SUM(NetReserveUSD) AS NetReserveUSD, 
		SUM(GrossReserveRevalueUSD) AS GrossReserveRevalueUSD, 
		SUM(CededReserveRevalueUSD) AS CededReserveRevalueUSD, 
		SUM(NetReserveRevalueUSD) AS NetReserveRevalueUSD,
		SUM(GrossIndemnityIncurredOrigCur) AS GrossIndemnityIncurredOrigCur
FROM
(
       SELECT 
              Segment,
              ProductGroup,
              'EDW' AS SourceOfData,
              ReportingYear, 
              ActuarialLob, 
              AccidentYear, 
				Sol2Key, 
              MBU, 
              L01, 
              L02, 
              Main.L03, 
              L04, 
              L05, 
              Main.L06, 
              L07, 
              L08, 
              L09, 
              L10, 
              GD1, 
              CAST(0 AS MONEY) AS GrossIbnrUSD, 
              CAST(0 AS MONEY) AS CededIbnrUSD, 
              CAST(0 AS MONEY) AS NetIbnrUSD, 
              CLM_PD_USD AS GrossPaidClaimUSD, 
              CLM_PD_RI_USD AS  CededPaidClaimUSD, 
              CLM_PD_USD + CLM_PD_RI_USD AS NetPaidClaimUSD, 
              (CLM_PD_ORIG * FxRate.ExchangeRate) as GrossPaidClaimRevalueUSD, 
              (CLM_PD_RI_ORIG * FxRate.ExchangeRate) AS CededPaidClaimRevalueUSD, 
              (CLM_PD_ORIG * FxRate.ExchangeRate) + (CLM_PD_RI_ORIG * FxRate.ExchangeRate) AS NetPaidClaimRevalueUSD, 
              CLM_RES_USD AS GrossReserveUSD, 
              CLM_RES_RI_USD AS CededReserveUSD, 
              CLM_RES_USD + CLM_RES_RI_USD as NetReserveUSD, 
              CLM_RES_ORIG * FxRate.ExchangeRate AS GrossReserveRevalueUSD, 
              CLM_RES_RI_ORIG * FxRate.ExchangeRate AS CededReserveRevalueUSD, 
              (CLM_RES_ORIG * FxRate.ExchangeRate) + (CLM_RES_RI_ORIG * FxRate.ExchangeRate) AS  NetReserveRevalueUSD,
			  CLM_IND_PD_ORIG + CLM_IND_RES_ORIG AS GrossIndemnityIncurredOrigCur
       FROM 
              LRD.ffx.DirectClaimTransaction Main LEFT OUTER JOIN
              lrd.map.DirectProduct MapProd ON Main.L03=MapProd.L03 
              OUTER APPLY 
              (SELECT TOP 1 * FROM LRD.Map.DirectSegmentBranch MSB WHERE 1=1
              AND Main.L06=MSB.L06
              AND ISNULL(NULLIF(CAST(MSB.L03_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.L03,'')) = ISNULL( Main.L03 ,'')
                ORDER BY PriorityKey DESC  ) MapSegBranch   OUTER APPLY
              (SELECT TOP 1 * FROM LRD.Map.DirectProductMap DPM WHERE MapSegBranch.SegmentID=DPM.SegmentID
                     AND MapProd.DirectProductID=DPM.ProductID
                     AND ISNULL(NULLIF(CAST(DPM.ActuarialLob_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.ActuarialLob,'')) = ISNULL( Main.ActuarialLob ,'')
                ORDER BY PriorityKey DESC
                     ) MapProdGroup  LEFT OUTER JOIN
              LRD.Map.Segment MapSegment 
                     ON MapProdGroup.SegmentID=MapSegment.SegmentID LEFT OUTER JOIN
              LRD.Map.ProductGroup MapGroupName 
                     ON MapProdGroup.ProductGroupID=MapGroupName.ProductGroupID LEFT OUTER JOIN
              EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FxRate ON OriginalCurrencyCode=FxRate.Isocode COLLATE database_default AND FxRate.ExchangeRateDate= CAST(LEFT(@SunPeriod,4) +'/' + RIGHT(@Sunperiod,2) AS VARCHAR(7))
       WHERE
              Main.SunPeriod=@SunPeriod
UNION ALL
       SELECT 
              Segment,
              ProductGroup,
              'EDW' AS SourceOfData,
              ReportingYear, 
              ActuarialLob, 
              AccidentYear, 
              Sol2Key, 
              MBU, 
              L01, 
              L02, 
              Main.L03, 
              L04, 
              L05, 
              Main.L06, 
              L07, 
              L08, 
              L09, 
              L10, 
              GD1, 
              ISNULL(GrossIbnrUSD,0) AS GrossIbnrUSD, 
              ISNULL(CededIbnrUSD,0) AS CededIbnrUSD, 
              ISNULL(GrossIbnrUSD,0) - ISNULL(CededIbnrUSD,0) AS NetIbnrUSD,
              CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
              CAST(0 AS MONEY) AS CededPaidClaimUSD, 
              CAST(0 AS MONEY) AS NetPaidClaimUSD, 
              CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
              CAST(0 AS MONEY) AS CededPaidClaimRevalueUSD, 
              CAST(0 AS MONEY) AS NetPaidClaimRevalueUSD, 
              CAST(0 AS MONEY) AS GrossReserveUSD, 
              CAST(0 AS MONEY) AS CededReserveUSD, 
              CAST(0 AS MONEY) AS NetReserveUSD, 
              CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
              CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
              CAST(0 AS MONEY) AS NetReserveRevalueUSD,
			CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
FROM 
       LRD.ffx.DirectIBNR Main LEFT JOIN 
       lrd.map.DirectProduct MapProd ON Main.L03=MapProd.L03  
       OUTER APPLY 
       (SELECT TOP 1 * FROM LRD.Map.DirectSegmentBranch MSB WHERE 1=1
       AND Main.L06=MSB.L06
       AND ISNULL(NULLIF(CAST(MSB.L03_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.L03,'')) = ISNULL( Main.L03 ,'')
         ORDER BY PriorityKey DESC  ) MapSegBranch   OUTER APPLY
       (SELECT TOP 1 * FROM LRD.Map.DirectProductMap DPM WHERE MapSegBranch.SegmentID=DPM.SegmentID
              AND MapProd.DirectProductID=DPM.ProductID
              AND ISNULL(NULLIF(CAST(DPM.ActuarialLob_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.ActuarialLob,'')) = ISNULL( Main.ActuarialLob ,'')
         ORDER BY PriorityKey DESC
              ) MapProdGroup  LEFT OUTER JOIN
       LRD.Map.Segment MapSegment 
              ON MapProdGroup.SegmentID=MapSegment.SegmentID LEFT OUTER JOIN
       LRD.Map.ProductGroup MapGroupName 
              ON MapProdGroup.ProductGroupID=MapGroupName.ProductGroupID
		WHERE 
			Main.SunPeriod=@SunPeriod 
UNION ALL
       SELECT        
            MapSegment.Segment,
            MapGroupName.ProductGroup,
            'CATCOVER' AS SourceOfData,
            ReportingYear, 
            '' AS ActuarialLob, 
            AccidentYear, 
            '' AS Sol2Key, 
            '' AS MBU, 
            '' AS L01, 
            '' AS L02, 
            Main.L03, 
            '' AS L04, 
            '' AS L05, 
            Main.L06, 
            '' AS L07, 
            '' AS L08, 
            '' AS L09, 
            '' AS L10, 
            '' AS GD1, 
            CAST(0 AS MONEY) AS GrossIbnrUSD, 
			CAST(0 AS MONEY) AS CededIbnrUSD, 
			CAST(0 AS MONEY) AS NetIbnrUSD,
            CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
            CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS CededPaidClaimUSD, 
            CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS NetPaidClaimUSD, 
            CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
            CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS CededPaidClaimRevalueUSD, 
            CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS NetPaidClaimRevalueUSD, 
            CAST(0 AS MONEY) AS GrossReserveUSD, 
            CAST(0 AS MONEY) AS CededReserveUSD, 
            CAST(0 AS MONEY) AS NetReserveUSD, 
            CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
            CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
            CAST(0 AS MONEY) AS NetReserveRevalueUSD ,
			CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
       FROM 
              LRD.dbo.V_CATCOVER Main LEFT OUTER JOIN
              lrd.map.DirectProduct MapProd ON Main.L03=MapProd.L03  
              OUTER APPLY 
              (SELECT TOP 1 * FROM LRD.Map.DirectSegmentBranch MSB WHERE 1=1
              AND Main.L06=MSB.L06
              AND ISNULL(NULLIF(CAST(MSB.L03_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.L03,'')) = ISNULL( Main.L03 ,'')
                ORDER BY PriorityKey DESC  ) MapSegBranch   OUTER APPLY
              (SELECT TOP 1 * FROM LRD.Map.DirectProductMap DPM WHERE MapSegBranch.SegmentID=DPM.SegmentID
                     AND MapProd.DirectProductID=DPM.ProductID
                     AND ISNULL(NULLIF(CAST(DPM.ActuarialLob_Override   AS VARCHAR(100)),'%') ,ISNULL( 'CATCOVER','')) = ISNULL( 'CATCOVER' ,'')
                ORDER BY PriorityKey DESC
                     ) MapProdGroup  LEFT OUTER JOIN
              LRD.Map.Segment MapSegment 
                     ON MapProdGroup.SegmentID=MapSegment.SegmentID LEFT OUTER JOIN
              LRD.Map.ProductGroup MapGroupName 
                     ON MapProdGroup.ProductGroupID=MapGroupName.ProductGroupID
       WHERE
              ReportingYear<=@LRD_ReportYear
              AND MapSegment.Segment IN ('North American Insurance','Global Markets Insurance')
			  AND MAIN.l02 not IN ('RBM','RIN','RUS')
UNION ALL

       SELECT        
                     'Reinsurance' AS Segment,
                     cc.LD_PROD_MAP AS ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     '' AS L01, 
                     '' AS L02, 
                     Main.L03, 
                     '' AS L04, 
                     '' AS L05, 
                     Main.L06, 
                     '' AS L07, 
                     '' AS L08, 
                     '' AS L09, 
                     '' AS L10, 
                     '' AS GD1, 
                     CAST(0 AS MONEY) AS GrossIbnrUSD, 
					 CAST(0 AS MONEY) AS CededIbnrUSD, 
					 CAST(0 AS MONEY) AS NetIbnrUSD,
                     CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
                     CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS CededPaidClaimUSD, 
                     CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS NetPaidClaimUSD, 
                     CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
                     CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS CededPaidClaimRevalueUSD, 
                     CASE WHEN Main.CatCoverType ='PAID' THEN  ISNULL(Amount,0) ELSE 0 END AS NetPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS GrossReserveUSD, 
                     CAST(0 AS MONEY) AS CededReserveUSD, 
                     CAST(0 AS MONEY) AS NetReserveUSD, 
                     CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS NetReserveRevalueUSD ,
					CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
       FROM 
              LRD.dbo.V_CATCOVER Main
			  LEFT JOIN LRD.map.RI_CAT_COVER CC ON Main.L03=CC.l03
		WHERE  	l02 IN ('RBM','RIN','RUS') and
              ReportingYear<=@LRD_ReportYear 
	
UNION ALL
	 
	   SELECT        
                     'Reinsurance' AS Segment,
                     LD_PROD_MAP AS ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     '' AS L01, 
                     '' AS L02, 
                     L03, 
                     '' AS L04, 
                     '' AS L05, 
                     L06, 
                     '' AS L07, 
                     '' AS L08, 
                     '' AS L09, 
                     '' AS L10, 
                     '' AS GD1, 
                     CAST(0 AS MONEY) AS GrossIbnrUSD, 
                      SUM(-NETIBNRUSD) OVER (Partition BY LD_PROD_MAP, AccidentYear, l03, l06 ORDER by   ReportingYear) CededIbnrUSD, 
                      SUM(NETIBNRUSD) OVER (Partition BY LD_PROD_MAP, AccidentYear, l03, l06 ORDER by   ReportingYear)  AS NetIbnrUSD,
                     CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
                     CAST(0 AS MONEY) AS CededPaidClaimUSD, 
                     CAST(0 AS MONEY) AS NetPaidClaimUSD, 
                     CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS CededPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS NetPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS GrossReserveUSD, 
                     CAST(0 AS MONEY) AS CededReserveUSD, 
                     CAST(0 AS MONEY) AS NetReserveUSD, 
                     CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS NetReserveRevalueUSD ,
					CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
       FROM 
             (
			 	 SELECT
	  cc.LD_PROD_MAP ,
		 Main.ReportingYear,
		  AccidentYear,
		 Main.l03,
		 l06, 
		SUM(  ISNULL(Amount,0))  AS NetIbnrUSD
		   FROM 
              LRD.dbo.V_CATCOVER Main
			  LEFT JOIN LRD.map.RI_CAT_COVER CC ON Main.L03=CC.l03
		WHERE  	l02 IN ('RBM','RIN','RUS') 
			  AND Main.CatCoverType ='IBNR' 
			  AND  ReportingYear<=@LRD_ReportYear 
			GROUP BY 
			 cc.LD_PROD_MAP ,
			Main.ReportingYear,
		  AccidentYear,
		 Main.l03,
		 l06
			 ) a
	
UNION ALL


	 
			 SELECT        
                     Segment,
                     ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     '' AS L01, 
                     '' AS L02, 
                     L03, 
                     '' AS L04, 
                     '' AS L05, 
                     L06, 
                     '' AS L07, 
                     '' AS L08, 
                     '' AS L09, 
                     '' AS L10, 
                     '' AS GD1, 
                     CAST(0 AS MONEY) AS GrossIbnrUSD, 
                     SUM(-NETIBNRUSD) OVER (Partition BY Segment, ProductGroup, AccidentYear,l03,l06 ORDER by   ReportingYear) CededIbnrUSD, 
                     SUM(NETIBNRUSD) OVER (Partition BY Segment, ProductGroup, AccidentYear,l03,l06 ORDER by   ReportingYear)  AS NetIbnrUSD,
                     CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
                     CAST(0 AS MONEY)  AS CededPaidClaimUSD, 
                     CAST(0 AS MONEY) AS NetPaidClaimUSD, 
                     CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS  CededPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS  NetPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS GrossReserveUSD, 
                     CAST(0 AS MONEY) AS CededReserveUSD, 
                     CAST(0 AS MONEY) AS NetReserveUSD, 
                     CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
                     CAST(0 AS MONEY) AS NetReserveRevalueUSD ,
						CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
	   FROM 
             (
			 	 SELECT
				      MapSegment.Segment,
                     MapGroupName.ProductGroup,
					  ReportingYear, 
					    AccidentYear, 
					  Main.L03, 
					  Main.L06, 
		SUM(  ISNULL(Amount,0))  AS NetIbnrUSD
		 FROM 
              LRD.dbo.V_CATCOVER Main LEFT OUTER JOIN
              lrd.map.DirectProduct MapProd ON Main.L03=MapProd.L03  
              OUTER APPLY 
              (SELECT TOP 1 * FROM LRD.Map.DirectSegmentBranch MSB WHERE 1=1
              AND Main.L06=MSB.L06
              AND ISNULL(NULLIF(CAST(MSB.L03_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.L03,'')) = ISNULL( Main.L03 ,'')
                ORDER BY PriorityKey DESC  ) MapSegBranch   OUTER APPLY
              (SELECT TOP 1 * FROM LRD.Map.DirectProductMap DPM WHERE MapSegBranch.SegmentID=DPM.SegmentID
                     AND MapProd.DirectProductID=DPM.ProductID
                     AND ISNULL(NULLIF(CAST(DPM.ActuarialLob_Override   AS VARCHAR(100)),'%') ,ISNULL( 'CATCOVER','')) = ISNULL( 'CATCOVER' ,'')
                ORDER BY PriorityKey DESC
                     ) MapProdGroup  LEFT OUTER JOIN
              LRD.Map.Segment MapSegment 
                     ON MapProdGroup.SegmentID=MapSegment.SegmentID LEFT OUTER JOIN
              LRD.Map.ProductGroup MapGroupName 
                     ON MapProdGroup.ProductGroupID=MapGroupName.ProductGroupID
       WHERE 	l02 NOT IN ('RBM','RIN','RUS') 
           AND MapSegment.Segment IN ('North American Insurance','Global Markets Insurance')
          and    ReportingYear<=@LRD_ReportYear
			  AND Main.CatCoverType ='IBNR' 
			  AND  ReportingYear<=  @LRD_ReportYear 
			GROUP BY 
		  MapSegment.Segment,
                     MapGroupName.ProductGroup,
					  ReportingYear, 
					    AccidentYear, 
					  Main.L03, 
					  Main.L06

			 ) a	

UNION ALL

	SELECT 
		'Reinsurance'  AS Segment,
		ProductGroup,
		'EDW' AS SourceOfData,
		ReportingYear,
		ActuarialLob,
		AccidentYear,
		sol2key,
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
		PolicySource,
		ISNULL(GrossIbnrUSD,0) AS GrossIbnrUSD, 
		CAST(0 AS MONEY) AS CededIbnrUSD,
		ISNULL(GrossIbnrUSD,0) AS NetIbnrUSD,
		CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
		CAST(0 AS MONEY) AS CededPaidClaimUSD, 
		CAST(0 AS MONEY) AS NetPaidClaimUSD, 
		CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
		CAST(0 AS MONEY) AS CededPaidClaimRevalueUSD, 
		CAST(0 AS MONEY) AS NetPaidClaimRevalueUSD, 
		CAST(0 AS MONEY) AS GrossReserveUSD, 
		CAST(0 AS MONEY) AS CededReserveUSD, 
		CAST(0 AS MONEY) AS NetReserveUSD, 
		CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
		CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
		CAST(0 AS MONEY) AS NetReserveRevalueUSD,
		CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
	FROM 
		LRD.ffx.ReinsuranceIBNR
	WHERE 
		SunPeriod=@SunPeriod
UNION ALL
	SELECT 
		'Reinsurance'  AS Segment,
		ProductGroup,
		'EDW' AS SourceOfData,
		ReportingYear,
		ActuarialLob,
		AccidentYear,
		sol2key,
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
		PolicySource,
		CAST(0 AS MONEY) AS GrossIbnrUSD, 
		CAST(0 AS MONEY) AS CededIbnrUSD,
		CAST(0 AS MONEY) AS NetIbnrUSD,
		ISNULL(SUMMABLE_LOSS_PAID_USD,0)+ISNULL(SUMMABLE_LAE_USD,0) AS GrossPaidClaimUSD, 
		CAST(0 AS MONEY) AS CededPaidClaimUSD, 
		ISNULL(SUMMABLE_LOSS_PAID_USD,0)+ISNULL(SUMMABLE_LAE_USD,0) AS NetPaidClaimUSD, 
		ISNULL(SUMMABLE_LOSS_PAID_REVAL_USD,0)+ISNULL(SUMMABLE_LAE_REVAL_USD,0) AS GrossPaidClaimRevalueUSD, 
		CAST(0 AS MONEY) AS CededPaidClaimRevalueUSD, 
		ISNULL(SUMMABLE_LOSS_PAID_REVAL_USD,0)+ISNULL(SUMMABLE_LAE_REVAL_USD,0) AS NetPaidClaimRevalueUSD, 
		ISNULL(SUMMABLE_OS_LOSS_USD,0) +ISNULL(SUMMABLE_OS_LOSS_EXP_USD,0) AS GrossReserveUSD, 
		CAST(0 AS MONEY) AS CededReserveUSD, 
		ISNULL(SUMMABLE_OS_LOSS_USD,0) +ISNULL(SUMMABLE_OS_LOSS_EXP_USD,0) AS NetReserveUSD, 
		ISNULL(SUMMABLE_OS_LOSS_REVAL_USD,0) +ISNULL(SUMMABLE_OS_LOSS_EXP_REVAL_USD,0) AS GrossReserveRevalueUSD, 
		CAST(0 AS MONEY) AS CededReserveRevalueUSD, 
		ISNULL(SUMMABLE_OS_LOSS_REVAL_USD,0) +ISNULL(SUMMABLE_OS_LOSS_EXP_REVAL_USD,0) AS NetReserveRevalueUSD,
		CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
	FROM 
		LRD.ffx.ReinsuranceClaimTransaction
	WHERE 
		SunPeriod=@SunPeriod
) T1
GROUP BY 
       Segment,
       ProductGroup,
       SourceOfData,
       ReportingYear, 
       ActuarialLob, 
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
       GD1




-- Fixes to data post load for fronted RI Actuarial Lob 'US RI - Property Per Risk - Fronted Treaties'
	UPDATE 
		lrd.ffx.lossreservedisclosure_detail 
	SET
		CededIbnrUSD= GrossIbnrUSD,
		NetIbnrUSD = 0,
		CededPaidClaimUSD= -1 * GrossPaidClaimUSD,
		NetPaidClaimUSD = 0,
		CededPaidClaimRevalueUSD= -1 * GrosspaidClaimRevalueUSD,
		NetPaidClaimRevalueUSD = 0,
		CededReserveUSD = -1 * GrossReserveUsd,
		NetReserveUSD=0,
		CededReserveRevalueUSD= - 1 * GrossReserveRevalueUSD,
		NetReserveRevalueUSD=0
	WHERE 
		actuariallob='US RI - Property Per Risk - Fronted Treaties'
		AND LRD_ReportYear=@LRD_ReportYear

-- End fixes for fronted RI 


END
