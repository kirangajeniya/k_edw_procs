			
			
CREATE VIEW [SSIS].[vw_LLYDS_LKP_Claim]
AS
                SELECT  
            C.lClaimKey AS LClaimSummaryKey ,
            cm.dtMovementDate AS ClaimMovementDate ,
            api.dtPeriodStart as acc_period,
            cmbl.nMessageNumberSCM as scm_msg_no,
            cmbl.sCurrentLPSONumber as lpsono,
            cmbl.dtCurrentLPSODate as lpsodate,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), ps.sSectionReference), ''),
                     'Uncoded') AS [SectionReference] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), C.sMarketReference), ''),
                     'Uncoded') AS [SCMReference] ,
            CBL.sbureauStatus AS [STATUS] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CT.sBrokerCode), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CT.sBrokerCode)
            END AS [Broker] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), P.nYearofAccount), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), P.nYearofAccount)
            END AS [YearOfAccount] ,
            TF1.sCode AS [TrustFund] ,
            TR1.sCode AS [RCC] ,---Risk Code
            TFIL2.scode AS [FIL2] ,
            TFIL4.sFILCode4 AS [FIL4] ,
            TFIL42.sFILCode4 AS [2ndFIL4] ,
            CBL.sLatestCountryCode AS [CountryOfRegulation] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), cbl.sInsuredName), ''),
                     'Uncoded') AS [ClaimAssured] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtLossFrom, 101), '')) = 0
                 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtLossFrom, 101)
            END AS [DateofLossFrom] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), c.dtLossTo, 101), '')) = 0
                 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), c.dtLossTo, 101)
            END AS [DateofLossTo] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtClaimMadeFrom, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtClaimMadeFrom, 101)
            END AS [ClaimMadeFrom] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), c.dtClaimMadeTo, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), c.dtClaimMadeTo, 101)
            END AS [ClaimMadeTo] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), TC.sCATCode), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), TC.sCATCode)
            END AS [CatCode] ,
            TE.sEventCode AS [EventDescription] ,   -- varchar(2000)
            '' AS [SeverityCode] ,
            '' AS [SeverityDescription] ,
            TT.sTransactionCode AS [TransactionTypeCode] ,
            TT.sTransaction AS [TransactionType] ,
            TR.sCode AS [ReserveQualifierCode] ,
            TR.sReserveQualifier AS [ReserveQualifier] ,
            TT.sTransaction AS [ReserveType] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtClaim1stReported, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtClaim1stReported, 101)
            END AS [DateAdvised] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtLastReviewed, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtLastReviewed, 101)
            END AS [BureauLastSeen] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), CM.sMovementReference), ''),
                     'Uncoded') AS [LatestMovementReference] ,
            ISNULL(CS.dSectionLinePC, 0) AS [SignedLinePC] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CR1.SCCY), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CR1.SCCY)
            END AS [OriginalCCY] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CR2.SCCY), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CR2.SCCY)
            END AS [SettlementCCY] ,
            ISNULL(CM.dPaidROEOrig, 0) AS [OriginalCCYROE] ,
            ISNULL(CM.dSettROE, 0) AS [SettlementCCYROE] ,
            ISNULL(cm.dPaymentOrig100, 0) AS [OCBureauPaidtoDate] , --
            ISNULL(cm.dTotalReserveMovementOrig100, 0) AS [OCBureauOutstanding] ,
            ISNULL(cm.dTotalReserveMovementOrigShare, 0) AS [OCSyndicateOutstanding] ,
            ISNULL(cm.dPaymentSett100, 0) AS [SettlementCCYBureauPaidtoDate] , --
            ISNULL(cm.dTotalReserveMovementSett100, 0) AS [SettlementCCYBureauOutstanding] ,
            ISNULL(cm.dTotalReserveMovementSettShare, 0) AS [SettlementCCYSyndicateOutstanding] ,
		        ISNULL(cm.dPaymentOrigShare, 0) AS [OCSyndicatePaidtoDate] ,
            ISNULL(CM.dPaymentSettShare, 0) AS [SettlementCCYSyndicatePaidtoDate] ,
            ISNULL(TOS.sCode, 'Uncoded') AS LOB ,
            ISNULL(P.sPolicyReference, 'Uncoded') AS PolicyNumber ,
            ISNULL(CT.sCompanyName, 'Uncoded') AS BrokerCompany ,
            ISNULL(TOS.sTypeOfSection, 'Uncoded') AS LOBName ,
            ISNULL(Dept.sSubDivision, 'Uncoded') AS Department ,
            CASE ISNULL(ProductGroup.scode, 'Uncoded')
              WHEN 'RI' THEN 'Assumed'
              ELSE 'Direct'
            END AS BusinessType ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), TC.sCatastrophe), '')) = 0
                 THEN 'Uncoded'
                 ELSE CONVERT(VARCHAR(5), TC.sCatastrophe)
            END AS [CatName] ,
            cm.lClaimMovementKey AS lClaimMovementKey,
            P.sUMR as UMR,
            C.sUCR as UCR,
            CM.sNarrative as claim_movement_desc,
            C.sClaimDescription as claim_desc,
            P.sAssuredName as assured
    FROM    Claim C --- Inner Joins Family Relationships
            INNER JOIN ClaimBureauLloyds CBL ON CBL.lClaimKey = C.lClaimKey
            INNER JOIN ClaimSection CS ON CS.lClaimKey = C.lClaimKey
                                          AND CS.lTransactionTypeKey = 15 -- Indemnity Only
            INNER JOIN ClaimMovement CM ON CM.lClaimSectionKey = CS.lClaimSectionKey -- Latest Movement
            INNER JOIN Policy P ON P.lPolicyKey = C.lPolicyKey
            INNER JOIN PolicySection PS ON PS.lPolicySectionKey = C.lPolicySectionKey
            inner join ClaimMovementBureauLloyds cmbl on cm.lClaimMovementKey = cmbl.lClaimMovementKey
   --- Outer Joins Lookups and Reference Data
            LEFT JOIN TRANSACTIONTYPE TT ON TT.lTransactionTypeKey = CS.lTransactionTypeKey
            LEFT JOIN TypeOfReserveQualifier TR ON TR.lTypeOfReserveQualifierKey = CM.lTypeOfReserveQualifierKey
            LEFT JOIN Contact CT ON CT.lContactKey = C.lBrokerKey
            LEFT JOIN TypeOfTrustFund TF1 ON TF1.lTypeOfTrustFundKey = CBL.lLatestTrustFundCodeKey
            LEFT JOIN TypeOfRiskCode TR1 ON TR1.lTypeOfRiskCodeKey = CBL.lLatestTypeOfRiskCodeKey
            LEFT JOIN TypeOfFILCode2 TFIL2 ON TFIL2.lTypeOfFILCode2Key = CBL.lLatestTypeOfFILCode2Key
            LEFT JOIN TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
            LEFT JOIN TypeOfFILCode4 TFIL42 ON TFIL42.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4SecondKey
            LEFT JOIN TYPEOFEVENT TE ON TE.lEventKey = C.lEventKey
            LEFT JOIN TypeOfCat TC ON TC.lCatCodeKey = C.lCatCodeKey
            LEFT JOIN CURRENCY CR1 ON CR1.LCURRENCYKEY = CM.lPaidCcyOrigKey
            LEFT JOIN CURRENCY CR2 ON CR2.LCURRENCYKEY = CM.lSettCcyKey
            LEFT JOIN TypeOfSection TOS ON PS.lTypeOfSectionKey = TOS.lTypeOfSectionKey
            LEFT JOIN subdivision Dept ON PS.lSubdivisionKey = Dept.lSubdivisionKey
            LEFT JOIN TypeOfReportinglayer product ON PS.lTypeOfReportingLayerKey = product.lTypeOfReportingLayerKey
            LEFT JOIN TypeOfProductGroup ProductGroup ON Product.lTypeOfProductGroupKey = ProductGroup.lTypeOfProductGroupKey
            left join AccountPeriod api on cm.lAccountPeriodKey = api.lAccountPeriodKey
            
    UNION ALL  -- union for sections (Indemnity and FEE), because CCY could be different
    
    SELECT  C.lClaimKey AS LClaimSummaryKey ,
            cm.dtMovementDate AS ClaimMovementDate ,
            api.dtPeriodStart as acc_period,
            cmbl.nMessageNumberSCM as scm_msg_no,
            cmbl.sCurrentLPSONumber as lpsono,
            cmbl.dtCurrentLPSODate as lpsodate,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), ps.sSectionReference), ''),
                     'Uncoded') AS [SectionReference] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), C.sMarketReference), ''),
                     'Uncoded') AS [SCMReference] ,
            CBL.sbureauStatus AS [STATUS] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CT.sBrokerCode), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CT.sBrokerCode)
            END AS [Broker] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), P.nYearofAccount), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), P.nYearofAccount)
            END AS [YearOfAccount] ,
            TF1.sCode AS [TrustFund] ,
            TR1.sCode AS [RCC] ,---Risk Code
            TFIL2.scode AS [FIL2] ,
            TFIL4.sFILCode4 AS [FIL4] ,
            TFIL42.sFILCode4 AS [2ndFIL4] ,
            CBL.sLatestCountryCode AS [CountryOfRegulation] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), cbl.sInsuredName), ''),
                     'Uncoded') AS [ClaimAssured] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtLossFrom, 101), '')) = 0
                 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtLossFrom, 101)
            END AS [DateofLossFrom] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), c.dtLossTo, 101), '')) = 0
                 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), c.dtLossTo, 101)
            END AS [DateofLossTo] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtClaimMadeFrom, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtClaimMadeFrom, 101)
            END AS [ClaimMadeFrom] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), c.dtClaimMadeTo, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), c.dtClaimMadeTo, 101)
            END AS [ClaimMadeTo] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), TC.sCATCode), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), TC.sCATCode)
            END AS [CatCode] ,
            TE.sEventCode AS [EventDescription] ,   -- varchar(2000)
            '' AS [SeverityCode] ,
            '' AS [SeverityDescription] ,
            TT.sTransactionCode AS [TransactionTypeCode] ,
            TT.sTransaction AS [TransactionType] ,
            TR.sCode AS [ReserveQualifierCode] ,
            TR.sReserveQualifier AS [ReserveQualifier] ,
            TT.sTransaction AS [ReserveType] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtClaim1stReported, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtClaim1stReported, 101)
            END AS [DateAdvised] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10), C.dtLastReviewed, 101),
                                 '')) = 0 THEN '1/1/1900'
                 ELSE CONVERT(VARCHAR(10), C.dtLastReviewed, 101)
            END AS [BureauLastSeen] ,
            COALESCE(NULLIF(CONVERT(VARCHAR(20), CM.sMovementReference), ''),
                     'Uncoded') AS [LatestMovementReference] ,
            ISNULL(CS.dSectionLinePC, 0) AS [SignedLinePC] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CR1.SCCY), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CR1.SCCY)
            END AS [OriginalCCY] ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), CR2.SCCY), '')) = 0
                 THEN '-9999'
                 ELSE CONVERT(VARCHAR(5), CR2.SCCY)
            END AS [SettlementCCY] ,
            ISNULL(CM.dPaidROEOrig, 0) AS [OriginalCCYROE] ,
            ISNULL(CM.dSettROE, 0) AS [SettlementCCYROE] ,
            ISNULL(cm.dPaymentOrig100, 0) AS [OCBureauPaidtoDate] , --
            ISNULL(cm.dTotalReserveMovementOrig100, 0) AS [OCBureauOutstanding] ,
            ISNULL(cm.dTotalReserveMovementOrigShare, 0) AS [OCSyndicateOutstanding] ,
            ISNULL(cm.dPaymentSett100, 0) AS [SettlementCCYBureauPaidtoDate] , --
            ISNULL(cm.dTotalReserveMovementSett100, 0) AS [SettlementCCYBureauOutstanding] ,
            ISNULL(cm.dTotalReserveMovementSettShare, 0) AS [SettlementCCYSyndicateOutstanding] ,
	          ISNULL(cm.dPaymentOrigShare, 0) AS [OCSyndicatePaidtoDate] ,
            ISNULL(CM.dPaymentSettShare, 0) AS [SettlementCCYSyndicatePaidtoDate] ,
            ISNULL(TOS.sCode, 'Uncoded') AS LOB ,
            ISNULL(P.sPolicyReference, 'Uncoded') AS PolicyNumber ,
            ISNULL(CT.sCompanyName, 'Uncoded') AS BrokerCompany ,
            ISNULL(TOS.sTypeOfSection, 'Uncoded') AS LOBName ,
            ISNULL(Dept.sSubDivision, 'Uncoded') AS Department ,
            CASE ISNULL(ProductGroup.scode, 'Uncoded')
              WHEN 'RI' THEN 'Assumed'
              ELSE 'Direct'
            END AS BusinessType ,
            CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5), TC.sCatastrophe), '')) = 0
                 THEN 'Uncoded'
                 ELSE CONVERT(VARCHAR(5), TC.sCatastrophe)
            END AS [CatName] ,
            cm.lClaimMovementKey AS lClaimMovementKey,
            P.sUMR as UMR,
            C.sUCR as UCR,
            CM.sNarrative as claim_movement_desc,
            C.sClaimDescription as claim_desc,
            P.sAssuredName as assured
    FROM    Claim C --- Inner Joins Family Relationships
            INNER JOIN ClaimBureauLloyds CBL ON CBL.lClaimKey = C.lClaimKey
            INNER JOIN ClaimSection CS ON CS.lClaimKey = C.lClaimKey
                                          AND CS.lTransactionTypeKey = 16 -- Fee Only
            INNER JOIN ClaimMovement CM ON CM.lClaimSectionKey = CS.lClaimSectionKey -- Latest Movement   INNER JOIN Policy P on P.lPolicyKey =  C.lPolicyKey
            INNER JOIN Policy P ON P.lPolicyKey = C.lPolicyKey
            INNER JOIN PolicySection PS ON PS.lPolicySectionKey = C.lPolicySectionKey
            inner join ClaimMovementBureauLloyds cmbl on cm.lClaimMovementKey = cmbl.lClaimMovementKey
   --- Outer Joins Lookups and Reference Data
            LEFT JOIN TRANSACTIONTYPE TT ON TT.lTransactionTypeKey = CS.lTransactionTypeKey
            LEFT JOIN TypeOfReserveQualifier TR ON TR.lTypeOfReserveQualifierKey = CM.lTypeOfReserveQualifierKey
            LEFT JOIN Contact CT ON CT.lContactKey = C.lBrokerKey
            LEFT JOIN TypeOfTrustFund TF1 ON TF1.lTypeOfTrustFundKey = CBL.lLatestTrustFundCodeKey
            LEFT JOIN TypeOfRiskCode TR1 ON TR1.lTypeOfRiskCodeKey = CBL.lLatestTypeOfRiskCodeKey
            LEFT JOIN TypeOfFILCode2 TFIL2 ON TFIL2.lTypeOfFILCode2Key = CBL.lLatestTypeOfFILCode2Key
            LEFT JOIN TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key
            LEFT JOIN TypeOfFILCode4 TFIL42 ON TFIL42.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4SecondKey
            LEFT JOIN TYPEOFEVENT TE ON TE.lEventKey = C.lEventKey
            LEFT JOIN TypeOfCat TC ON TC.lCatCodeKey = C.lCatCodeKey
            LEFT JOIN CURRENCY CR1 ON CR1.LCURRENCYKEY = CM.lPaidCcyOrigKey
            LEFT JOIN CURRENCY CR2 ON CR2.LCURRENCYKEY = CM.lSettCcyKey
            LEFT JOIN TypeOfSection TOS ON PS.lTypeOfSectionKey = TOS.lTypeOfSectionKey
            LEFT JOIN subdivision Dept ON PS.lSubdivisionKey = Dept.lSubdivisionKey
            LEFT JOIN TypeOfReportinglayer product ON PS.lTypeOfReportingLayerKey = product.lTypeOfReportingLayerKey
            LEFT JOIN TypeOfProductGroup ProductGroup ON Product.lTypeOfProductGroupKey = ProductGroup.lTypeOfProductGroupKey
            left join AccountPeriod api on cm.lAccountPeriodKey = api.lAccountPeriodKey
            
            







