-- Database: LRD
-- Schema: dbo
-- Procedure: Load_LossReserveDisclosure_Detail


/*EXEC Load_LossReserveDisclosure_Detail 2021 */
CREATE PROCEDURE dbo.Load_LossReserveDisclosure_Detail
	@LRD_ReportYear INT,
	@CloseQuarter CHAR(2)='12'
AS 

BEGIN


	DELETE dbo.LossReserveDisclosure_Detail WHERE LRD_ReportYear=@LRD_ReportYear
	
INSERT INTO LRD.dbo.LossReserveDisclosure_Detail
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
              LRD_ReportYear, 
              Segment,
              ProductGroup,
              'EDW' AS SourceOfData,
              ReportingYear, 
              ActuarialLob, 
              InsurerCode AS TransactionInsurerCode, 
              BranchCode AS TransactionBranchCode, 
              Sun_T1_Code AS SunT1Code, 
              Sun_T2_Code AS SunT2Code, 
              FinProdGroup, 
              NULL AS PolicyYear, 
              AccidentYear, 
              solvency_II_regulatory_key AS  Sol2Key, 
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
			  NULL AS division_nm,
		      NULL AS dept_nm,
			  NULL AS sub_dept_nm,
              PolicyNumber, 
              CededPolicyNumber, 
              ClaimNumber, 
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
              LRD.stgEDW.DirectCLaimTransaction Main LEFT OUTER JOIN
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
              EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FxRate ON OriginalCurrencyCode=FxRate.Isocode COLLATE database_default AND FxRate.ExchangeRateDate= CAST(@LRD_ReportYear AS CHAR(4))+'/'+@CloseQuarter
       WHERE
              LRD_ReportYear=@LRD_ReportYear
			  AND Main.AmountRetainedFlag='Not Retained'
UNION ALL
       SELECT 
              @LRD_ReportYear AS LRD_ReportYear, 
              Segment,
              ProductGroup,
              'EDW' AS SourceOfData,
              ReportingYear, 
              ActuarialLob, 
              TransactionInsurerCode, 
              TransactionBranchCode, 
              Sun_T1_Code AS SunT1Code, 
              Sun_T2_Code AS SunT2Code, 
              FinProdGroup, 
              NULL AS PolicyYear, 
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
			  NULL AS division_nm,
		      NULL AS dept_nm,
			  NULL AS sub_dept_nm,
              PolicyNumber, 
              CededPolicyNumber, 
              NULL AS ClaimNumber, 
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
       LRD.stgEDW.DirectIBNR Main INNER JOIN 
       IBNR.map.TransactionInsurer MapIns
              ON Main.TransactionInsurerID=MapIns.TransactionInsurerID INNER JOIN 
       IBNR.map.TransactionBranch MapBrch
              ON Main.TransactionBranchID=MapBrch.TransactionBranchID INNER JOIN
       IBNR.map.ActuarialLob MapActLob
              ON Main.ActuarialLobID=MapActLob.ActuarialLobID INNER JOIN
       IBNR.map.SunT1Code MapT1
              ON Main.SunT1CodeID=MapT1.SunT1CodeID INNER JOIN
       IBNR.map.SunT2Code MapT2 
              ON Main.SunT2CodeID=MapT2.SunT2CodeID LEFT OUTER JOIN
       IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroupID=MapFinProd.FinProdGroupID LEFT OUTER JOIN
       lrd.map.DirectProduct MapProd ON Main.L03=MapProd.L03  
       OUTER APPLY 
       (SELECT TOP 1 * FROM LRD.Map.DirectSegmentBranch MSB WHERE 1=1
       AND Main.L06=MSB.L06
       AND ISNULL(NULLIF(CAST(MSB.L03_Override   AS VARCHAR(100)),'%') ,ISNULL( Main.L03,'')) = ISNULL( Main.L03 ,'')
         ORDER BY PriorityKey DESC  ) MapSegBranch   OUTER APPLY
       (SELECT TOP 1 * FROM LRD.Map.DirectProductMap DPM WHERE MapSegBranch.SegmentID=DPM.SegmentID
              AND MapProd.DirectProductID=DPM.ProductID
              AND ISNULL(NULLIF(CAST(DPM.ActuarialLob_Override   AS VARCHAR(100)),'%') ,ISNULL( MapActLob.ActuarialLob,'')) = ISNULL( MapActLob.ActuarialLob ,'')
         ORDER BY PriorityKey DESC
              ) MapProdGroup  LEFT OUTER JOIN
       LRD.Map.Segment MapSegment 
              ON MapProdGroup.SegmentID=MapSegment.SegmentID LEFT OUTER JOIN
       LRD.Map.ProductGroup MapGroupName 
              ON MapProdGroup.ProductGroupID=MapGroupName.ProductGroupID
		WHERE ReportingYear <=@LRD_ReportYear

UNION ALL
       SELECT        
                     @LRD_ReportYear AS LRD_ReportYear, 
                     MapSegment.Segment,
                     MapGroupName.ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     '' AS TransactionInsurerCode, 
                     '' AS TransactionBranchCode, 
                     '' AS SunT1Code, 
                     '' AS SunT2Code, 
                     '' AS FinProdGroup, 
                     '' AS PolicyYear, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     L01 AS L01, 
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
					 NULL AS division_nm,
					 NULL AS dept_nm,
					 NULL AS sub_dept_nm,
                     NULL AS PolicyNumber, 
                     '' AS CededPolicyNumber, 
                     '' AS ClaimNumber, 
                     CAST(0 AS MONEY) AS GrossIbnrUSD, 
					 CAST(0 AS MONEY) AS CededIbnrUSD, 
					 CAST(0 AS MONEY) AS NetIbnrUSD,
                     --CASE WHEN Main.CatCoverType ='IBNR' THEN ISNULL(Amount,0) ELSE 0 END AS CededIbnrUSD, 
                     --CASE WHEN Main.CatCoverType ='IBNR' THEN ISNULL(Amount,0) ELSE 0 END AS NetIbnrUSD,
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
            @LRD_ReportYear AS LRD_ReportYear, 
            'Reinsurance' AS Segment,
            LD_PROD_MAP AS ProductGroup,
            'CATCOVER' AS SourceOfData,
            ReportingYear, 
            '' AS ActuarialLob, 
            '' AS TransactionInsurerCode, 
            '' AS TransactionBranchCode, 
            '' AS SunT1Code, 
            '' AS SunT2Code, 
            '' AS FinProdGroup, 
            '' AS PolicyYear, 
            AccidentYear, 
            '' AS Sol2Key, 
            '' AS MBU, 
            L01, 
            L02, 
            L03, 
            L04, 
            '' AS L05, 
            L06, 
            L07, 
            '' AS L08, 
            '' AS L09, 
            '' AS L10, 
            '' AS GD1, 
			NULL AS division_nm,
			NULL AS dept_nm,
			NULL AS sub_dept_nm,
            NULL AS PolicyNumber, 
            '' AS CededPolicyNumber, 
            '' AS ClaimNumber, 
            CAST(0 AS MONEY) AS GrossIbnrUSD, 
			SUM(NetIbnrUSD) OVER (Partition BY LD_PROD_MAP, AccidentYear,L01,L02, L03,L04, L06,L07 ORDER by   ReportingYear) AS CededIbnrUSD, 
			SUM(NetIbnrUSD) OVER (Partition BY LD_PROD_MAP, AccidentYear,L01,L02, L03,L04, L06,L07 ORDER by   ReportingYear) AS  NetIbnrUSD,
            CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
            CAST(0 AS MONEY) AS CededPaidClaimUSD, 
            CAST(0 AS MONEY)AS NetPaidClaimUSD, 
            CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
            CAST(0 AS MONEY) AS CededPaidClaimRevalueUSD, 
            CAST(0 AS MONEY) AS NetPaidClaimRevalueUSD, 
            CAST(0 AS MONEY) AS GrossReserveUSD, 
            CAST(0 AS MONEY)  AS CededReserveUSD, 
            CAST(0 AS MONEY)  AS NetReserveUSD, 
            CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
            CAST(0 AS MONEY)  AS CededReserveRevalueUSD, 
            CAST(0 AS MONEY) AS NetReserveRevalueUSD ,
			CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
       FROM 
(
SELECT 
	  cc.LD_PROD_MAP ,
		 Main.ReportingYear,
		  AccidentYear,
		ISNULL(Main.L01,'') AS L01, 
		ISNULL(Main.L02,'') AS L02, 
		ISNULL(Main.L03,'') AS L03, 
		ISNULL(Main.L04,'') AS L04, 
		ISNULL(Main.L06,'') AS L06, 
		ISNULL(Main.L07,'') AS L07, 

		SUM(  ISNULL(main.ReinsuranceRecoverableRetroIbnr,0) + ISNULL(main.ReinsuranceRecoverableRetroIbnrCatCover,0) + ISNULL(main.ReinsuranceRecoverableRetroIbnrXol,0))  AS NetIbnrUSD
		   FROM 
              LRD.stgEDW.CatCover_RI Main
			  LEFT JOIN LRD.map.RI_CAT_COVER CC ON Main.L03=CC.l03
		WHERE  		ReportingYear<=@LRD_ReportYear
	
			GROUP BY 
	  cc.LD_PROD_MAP ,
		 Main.ReportingYear,
		  AccidentYear,
		ISNULL(Main.L01,'') , 
		ISNULL(Main.L02,'') , 
		ISNULL(Main.L03,'') , 
		ISNULL(Main.L04,'') , 
		ISNULL(Main.L06,'') , 
		ISNULL(Main.L07,'')  
) R_Cat_IBNR


UNION ALL
       SELECT        
                     @LRD_ReportYear AS LRD_ReportYear, 
                     'Reinsurance' AS Segment,
                     cc.LD_PROD_MAP AS ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     '' AS TransactionInsurerCode, 
                     '' AS TransactionBranchCode, 
                     '' AS SunT1Code, 
                     '' AS SunT2Code, 
                     '' AS FinProdGroup, 
                     '' AS PolicyYear, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     ISNULL(Main.L01,'') AS L01, 
                     ISNULL(Main.L02,'') AS L02, 
                     ISNULL(Main.L03,'') AS L03, 
                     ISNULL(Main.L04,'') AS L04, 
                     '' AS L05, 
                     ISNULL(Main.L06,'') AS L06, 
                     ISNULL(Main.L07,'') AS L07, 
                     '' AS L08, 
                     '' AS L09, 
                     '' AS L10, 
                     '' AS GD1, 
					 NULL AS division_nm,
					 NULL AS dept_nm,
					 NULL AS sub_dept_nm,
                     NULL AS PolicyNumber, 
                     '' AS CededPolicyNumber, 
                     '' AS ClaimNumber, 
                     CAST(0 AS MONEY) AS GrossIbnrUSD, 
					 CAST(0 AS MONEY) AS CededIbnrUSD, 
					 CAST(0 AS MONEY) AS  NetIbnrUSD,
                     CAST(0 AS MONEY) AS GrossPaidClaimUSD, 
                     SUM( ISNULL(main.PaidLossRetroCeded,0) + ISNULL(main.PaidLossRetroCatCover,0) + ISNULL(main.PaidLossRetroXOL,0) + ISNULL(main.PaidLaeRetro,0)) AS CededPaidClaimUSD, 
                     SUM( ISNULL(main.PaidLossRetroCeded,0) + ISNULL(main.PaidLossRetroCatCover,0) + ISNULL(main.PaidLossRetroXOL,0) + ISNULL(main.PaidLaeRetro,0)) AS NetPaidClaimUSD, 
                     CAST(0 AS MONEY) AS GrossPaidClaimRevalueUSD, 
                     SUM( ISNULL(main.PaidLossRetroCeded,0) + ISNULL(main.PaidLossRetroCatCover,0) + ISNULL(main.PaidLossRetroXOL,0) + ISNULL(main.PaidLaeRetro,0)) AS CededPaidClaimRevalueUSD, 
                     SUM( ISNULL(main.PaidLossRetroCeded,0) + ISNULL(main.PaidLossRetroCatCover,0) + ISNULL(main.PaidLossRetroXOL,0) + ISNULL(main.PaidLaeRetro,0)) AS NetPaidClaimRevalueUSD, 
                     CAST(0 AS MONEY) AS GrossReserveUSD, 
                     SUM( ISNULL(main.ReinsuranceRecoverableRetroReserveLae,0) + ISNULL(main.ReinsuranceRecoverableRetroReserveOSLR,0) )  AS CededReserveUSD, 
                     SUM( ISNULL(main.ReinsuranceRecoverableRetroReserveLae,0) + ISNULL(main.ReinsuranceRecoverableRetroReserveOSLR,0) )  AS NetReserveUSD, 
                     CAST(0 AS MONEY) AS GrossReserveRevalueUSD, 
                     SUM( ISNULL(main.ReinsuranceRecoverableRetroReserveLae,0) + ISNULL(main.ReinsuranceRecoverableRetroReserveOSLR,0) )  AS CededReserveRevalueUSD, 
                     SUM( ISNULL(main.ReinsuranceRecoverableRetroReserveLae,0) + ISNULL(main.ReinsuranceRecoverableRetroReserveOSLR,0) )  AS NetReserveRevalueUSD ,
					CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
       FROM 
              LRD.stgEDW.CatCover_RI Main
			  LEFT JOIN LRD.map.RI_CAT_COVER CC ON Main.L03=CC.l03
		WHERE   ReportingYear<=@LRD_ReportYear 
		GROUP BY 
                     cc.LD_PROD_MAP,
                     ReportingYear, 
                     AccidentYear, 
                     ISNULL(Main.L01,''), 
                     ISNULL(Main.L02,''), 
                     ISNULL(Main.L03,''), 
                     ISNULL(Main.L04,''), 
                     ISNULL(Main.L06,''), 
                     ISNULL(Main.L07,'')
HAVING 
	SUM( ISNULL(main.PaidLossRetroCeded,0) + ISNULL(main.PaidLossRetroCatCover,0) + ISNULL(main.PaidLossRetroXOL,0) + ISNULL(main.PaidLaeRetro,0)) <>0
OR
	SUM( ISNULL(main.ReinsuranceRecoverableRetroReserveLae,0) + ISNULL(main.ReinsuranceRecoverableRetroReserveOSLR,0) ) <>0
OR 
	SUM( ISNULL(main.ReinsuranceRecoverableRetroIbnr,0) + ISNULL(main.ReinsuranceRecoverableRetroIbnrCatCover,0) + ISNULL(main.ReinsuranceRecoverableRetroIbnrXol,0) ) <>0

	
UNION ALL


	 
			 SELECT        
                     @LRD_ReportYear AS LRD_ReportYear, 
                     Segment,
                     ProductGroup,
                     'CATCOVER' AS SourceOfData,
                     ReportingYear, 
                     '' AS ActuarialLob, 
                     '' AS TransactionInsurerCode, 
                     '' AS TransactionBranchCode, 
                     '' AS SunT1Code, 
                     '' AS SunT2Code, 
                     '' AS FinProdGroup, 
                     '' AS PolicyYear, 
                     AccidentYear, 
                     '' AS Sol2Key, 
                     '' AS MBU, 
                     L01 AS L01, 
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
					 NULL AS division_nm,
					 NULL AS dept_nm,
					 NULL AS sub_dept_nm,
                     NULL AS PolicyNumber, 
                     '' AS CededPolicyNumber, 
                     '' AS ClaimNumber, 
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
						Main.L01,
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
						Main.L01,
					  Main.L03, 
					  Main.L06
			 ) a	
UNION ALL

SELECT 
@LRD_ReportYear  AS LRD_ReportYear,
'Reinsurance'  AS Segment,
T.LD_PROD_MAP   LD_PROD_MAP,
'EDW' AS SourceOfData,
R.ReportingYear,
M.ActuarialLob COLLATE DATABASE_DEFAULT AS ActuarialLob,
R.InsurerCode,
R.TransactionBranchCode,
'R'  AS SunT1Code, 
R.FINANCIAL_LOB AS SunT2Code, 
'' AS Finprodgroup,
R.YearOfAccount AS policyyear,
--R.YearOfAccount AS Accidentyear,
R.AccidentYear,
''sol2key,
R.MBU,
R.L01,
l02,
l03,
l04,
'' AS L05,
R.L06,
R.L07,
'' AS L08,
'' AS L09,
r.L10,
R.PolicySource,
R.division_nm,
R.dept_nm,
R.sub_dept_nm,
r.ContractNumber AS PolicyNumber,
NULL AS CededPolicyNumber,
NULL AS claimnumber,
ISNULL(R.GrossIBNR_ITD,0) AS GrossIbnrUSD, 
CAST(0 AS MONEY) AS CededIbnrUSD,
ISNULL(R.GrossIBNR_ITD,0) AS NetIbnrUSD,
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
  FROM LRD.stgEDW.ReinsuranceIBNR R
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON M.CONTRACT_NBR=R.contractnumber COLLATE DATABASE_DEFAULT AND M.cntrct_SEC='$NOOID'
OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T where
T.division_nm=R.division_nm
AND T.dept_nm=R.dept_nm
AND T.sub_dept_nm=  IIF(r.PolicySource='Openbox',T.sub_dept_nm ,  R.sub_dept_nm) 
) T
WHERE R.ReportingYear <=@LRD_ReportYear

UNION ALL
SELECT
h.LRD_ReportYear,
'Reinsurance' AS Segment,
IIF(h.PolicySource='TIRS', T.LD_PROD_MAP,TOB.LD_PROD_MAP) AS LD_PROD_MAP,
'EDW' AS SourceOfData,
h.ReportingYear,
M.ActuarialLob,
h.InsurerCode,
H.SunBranchCode,
'R' AS  SunT1Code, 
 h.FINANCIAL_LOB  AS SunT2Code,
'' AS  FinProdGroup,
h.YearOfAccount AS PolicyYear,
--H.YearOfAccount AS AccidentYear,
H.accidentyear,
'' AS sol2key,
       MBU, 
       L01, 
       L02, 
       L03, 
       L04, 
       '' AS L07,
       L06, 
       L07,
       '' AS L08,
       '' AS L09,
       L10, 
       h.PolicySource AS gd1, 
	   H.division_nm,
	   H.dept_nm,
	   H.sub_dept_nm,
       H.CONTRACT_NBR as PolicyNumber, 
       NULL AS CededPolicyNumber, 
       NULL AS  ClaimNumber, 
       CAST(0 AS MONEY) AS GrossIbnrUSD, 
       CAST(0 AS MONEY) AS CededIbnrUSD, 
       CAST(0 AS MONEY) AS NetIbnrUSD, 
       ISNULL(h.SUMMABLE_LOSS_PAID_USD,0)+ISNULL(h.SUMMABLE_LAE_USD,0) AS GrossPaidClaimUSD, 
       CAST(0 AS MONEY)  AS  CededPaidClaimUSD, 
       ISNULL(h.SUMMABLE_LOSS_PAID_USD,0)+ISNULL(h.SUMMABLE_LAE_USD,0) AS NetPaidClaimUSD, 
       ISNULL(h.SUMMABLE_LOSS_PAID_REVAL_USD,0)+ISNULL(h.SUMMABLE_LAE_REVAL_USD,0) as GrossPaidClaimRevalueUSD, 
       CAST(0 AS MONEY)  AS  CededPaidClaimRevalueUSD, 
       ISNULL(h.SUMMABLE_LOSS_PAID_REVAL_USD,0)+ISNULL(h.SUMMABLE_LAE_REVAL_USD,0) AS NetPaidClaimRevalueUSD, 
       ISNULL(h.SUMMABLE_OS_LOSS_USD,0) +ISNULL(H.SUMMABLE_OS_LOSS_EXP_USD,0) AS GrossReserveUSD, 
       CAST(0 AS MONEY)   AS CededReserveUSD, 
       ISNULL(h.SUMMABLE_OS_LOSS_USD,0) +ISNULL(H.SUMMABLE_OS_LOSS_EXP_USD,0) AS NetReserveUSD, 
       ISNULL(h.SUMMABLE_OS_LOSS_REVAL_USD,0) +ISNULL(H.SUMMABLE_OS_LOSS_EXP_REVAL_USD,0) AS GrossReserveRevalueUSD, 
       CAST(0 AS MONEY)  AS CededReserveRevalueUSD, 
       ISNULL(h.SUMMABLE_OS_LOSS_REVAL_USD,0) +ISNULL(H.SUMMABLE_OS_LOSS_EXP_REVAL_USD,0) AS  NetReserveRevalueUSD,
		CAST(0 AS MONEY) AS GrossIndemnityIncurredOrigCur
FROM lrd.[stgEDW].[ReinsuranceClaimTransaction] h
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON M.CONTRACT_NBR=h.CONTRACT_NBR COLLATE DATABASE_DEFAULT AND M.cntrct_SEC='$NOOID'
OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T where
T.division_nm=H.division_nm COLLATE DATABASE_DEFAULT
AND T.dept_nm=H.dept_nm COLLATE DATABASE_DEFAULT
AND T.sub_dept_nm=  H.sub_dept_nm  COLLATE DATABASE_DEFAULT
AND h.PolicySource='TIRS'
) T
OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] TOB where
TOB.division_nm=H.division_nm COLLATE DATABASE_DEFAULT
AND TOB.dept_nm=H.dept_nm COLLATE DATABASE_DEFAULT
AND h.PolicySource='Openbox'
) TOB
WHERE H.LRD_ReportYear=@LRD_ReportYear

) T1
GROUP BY 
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
       ClaimNumber




/* 
Below was removed in 2021 per Benoit Derval
Fixes to data post load for fronted RI Actuarial Lob 'US RI - Property Per Risk - Fronted Treaties'
	UPDATE 
		lrd.dbo.lossreservedisclosure_detail 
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

 End fixes for fronted RI  */


END
