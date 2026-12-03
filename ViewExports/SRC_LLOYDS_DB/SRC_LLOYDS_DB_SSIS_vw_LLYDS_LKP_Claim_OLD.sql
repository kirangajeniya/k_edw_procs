










CREATE VIEW [SSIS].[vw_LLYDS_LKP_Claim]
AS

SELECT
   C.lClaimKey AS LClaimSummaryKey,
   cm.dtMovementDate,
   COALESCE(NULLIF(convert(varchar(20),ps.sSectionReference),''),'Uncoded') AS  [SectionReference], 
   COALESCE(NULLIF(convert(varchar(20),C.sMarketReference),''),'Uncoded') AS  [SCMReference], 
   CBL.sbureauStatus AS [STATUS],			
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CT.sBrokerCode),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CT.sBrokerCode) END  AS [Broker], 
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),P.nYearofAccount),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),P.nYearofAccount) END  AS [YearOfAccount],
   TF1.sCode AS [TrustFund],	
   TR1.sCode AS [RCC],---Risk Code
   TFIL2.scode AS [FIL2],			
   TFIL4.sFILCode4 AS [FIL4],	
   TFIL42.sFILCode4 AS [2ndFIL4],		
   CBL.sLatestCountryCode AS [CountryOfRegulation], 
   COALESCE(NULLIF(convert(varchar(20),cbl.sInsuredName),''),'Uncoded') AS  [ClaimAssured],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtLossFrom,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtLossFrom,101) END  AS [DateofLossFrom],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),c.dtLossTo,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),c.dtLossTo,101) END  AS [DateofLossTo],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtClaimMadeFrom,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtClaimMadeFrom,101) END  AS [ClaimMadeFrom],   
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),c.dtClaimMadeTo,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),c.dtClaimMadeTo,101) END  AS [ClaimMadeTo],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),TC.sCATCode),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),TC.sCATCode) END  AS [CatCode],  
   TE.sEventCode as [EventDescription],   -- varchar(2000)
   ''  AS [SeverityCode], 
   '' as [SeverityDescription],
   TT.sTransactionCode AS [TransactionTypeCode], 
   TT.sTransaction as [TransactionType],		
   TR.sCode AS [ReserveQualifierCode], 
   TR.sReserveQualifier as [ReserveQualifier], 
   TT.sTransaction as [ReserveType],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtClaim1stReported,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtClaim1stReported,101) END  AS [DateAdvised],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtLastReviewed,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtLastReviewed,101) END  AS [BureauLastSeen],
   COALESCE(NULLIF(convert(varchar(20),CM.sMovementReference),''),'Uncoded') AS  [LatestMovementReference],
   ISNULL(CS.dSectionLinePC,0) AS [SignedLinePC],   
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CR1.SCCY),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CR1.SCCY) END  AS [OriginalCCY], 
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CR2.SCCY),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CR2.SCCY) END  AS [SettlementCCY],   
   ISNULL(CM.dPaidROEOrig,0) as [OriginalCCYROE],
   ISNULL(CM.dSettROE,0) as [SettlementCCYROE],
   ISNULL(CM.dPaidToDateOrig100,0)  as [OCBureauPaidtoDate],
   ISNULL(CM.dReserveOrig100,0)   as [OCBureauOutstanding],
   ISNULL(CM.dReserveOrigShare,0) as [OCSyndicateOutstanding],
   ISNULL(CM.dPaidToDateSett100,0) as [SettlementCCYBureauPaidtoDate],
   ISNULL(CM.dReserveSett100,0) as [SettlementCCYBureauOutstanding],
   ISNULL(CM.dReserveSettShare,0) as [SettlementCCYSyndicateOutstanding],
   ISNULL(CM.dPaidToDateOrigShare,0)   as [OCSyndicatePaidtoDate],
   ISNULL(CM.dPaidToDateSettShare,0) as [SettlementCCYSyndicatePaidtoDate],
   -- new fields
   ISNULL(TOS.sCode,'Uncoded') AS LOB,
   ISNULL(P.sPolicyReference,'Uncoded') as PolicyNumber,
   ISNULL(CT.sCompanyName,'Uncoded') as BrokerCompany,
   ISNULL(TOS.sTypeOfSection,'Uncoded') as LOBName,
   --ISNULL(P.sAssuredName,'Uncoded') as AssuredCompany, same as ClaimAssured
   ISNULL(Dept.sSubDivision,'Uncoded') AS Department,
   CASE ISNULL(ProductGroup.scode,'Uncoded') WHEN 'RI' THEN 'Assumed' ELSE 'Direct' END AS BusinessType,
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),TC.sCatastrophe),''))=0 THEN 'Uncoded' ELSE CONVERT(VARCHAR(5),TC.sCatastrophe) END  AS [CatName]
   from Claim C
   
   --- Inner Joins Family Relationships

   
   INNER JOIN ClaimBureauLloyds CBL on CBL.lClaimKey =  C.lClaimKey
   INNER JOIN ClaimSection CS on CS.lClaimKey =  C.lClaimKey AND CS.lTransactionTypeKey = 15 -- Indemnity Only
   INNER JOIN ClaimMovement CM on CM.lClaimMovementKey =  CS.lLatestMovementKey -- Latest Movement
   INNER JOIN Policy P on P.lPolicyKey =  C.lPolicyKey
   Inner Join PolicySection PS on PS.lPolicySectionKey = C.lPolicySectionKey
   --- Outer Joins Lookups and Reference Data
   
   LEFT JOIN TRANSACTIONTYPE TT on TT.lTransactionTypeKey =  CS.lTransactionTypeKey
   LEFT JOIN TypeOfReserveQualifier TR on TR.lTypeOfReserveQualifierKey = CM.lTypeOfReserveQualifierKey
   LEFT JOIN Contact CT on CT.lContactKey =  C.lBrokerKey
   LEFT JOIN TypeOfTrustFund TF1 on TF1.lTypeOfTrustFundKey =  CBL.lLatestTrustFundCodeKey
   LEFT JOIN TypeOfRiskCode TR1 on TR1.lTypeOfRiskCodeKey = CBL.lLatestTypeOfRiskCodeKey
   LEFT JOIN TypeOfFILCode2 TFIL2 on TFIL2.lTypeOfFILCode2Key =  CBL.lLatestTypeOfFILCode2Key
   LEFT JOIN TypeOfFILCode4 TFIL4 on TFIL4.lTypeOfFILCode4Key =  CBL.lLatestTypeOfFILCode4Key
   LEFT JOIN TypeOfFILCode4 TFIL42 on TFIL42.lTypeOfFILCode4Key =  CBL.lLatestTypeOfFILCode4SecondKey											  
   LEFT JOIN TYPEOFEVENT TE on TE.lEventKey = C.lEventKey 
   LEFT JOIN TypeOfCat TC on TC.lCatCodeKey =  C.lCatCodeKey
   LEFT JOIN CURRENCY CR1 on CR1.LCURRENCYKEY =  CM.lPaidCcyOrigKey
   LEFT JOIN CURRENCY CR2 on CR2.LCURRENCYKEY =  CM.lSettCcyKey
   LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfSection TOS
   ON PS.lTypeOfSectionKey=TOS.lTypeOfSectionKey
   LEFT JOIN SRC_LLOYDS_DB.dbo.subdivision Dept
   ON PS.lSubdivisionKey=Dept.lSubdivisionKey
   LEFT JOIN TypeOfReportinglayer product     
   ON PS.lTypeOfReportingLayerKey=product.lTypeOfReportingLayerKey
   LEFT JOIN   TypeOfProductGroup ProductGroup
   ON Product.lTypeOfProductGroupKey=ProductGroup.lTypeOfProductGroupKey
   
   
UNION ALL  -- union for sections (Indemnity and FEE), because CCY could be different

SELECT
   C.lClaimKey AS LClaimSummaryKey,
   cm.dtMovementDate,
   COALESCE(NULLIF(convert(varchar(20),ps.sSectionReference),''),'Uncoded') AS  [SectionReference], 
   COALESCE(NULLIF(convert(varchar(20),C.sMarketReference),''),'Uncoded') AS  [SCMReference], 
   CBL.sbureauStatus AS [STATUS],			
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CT.sBrokerCode),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CT.sBrokerCode) END  AS [Broker], 
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),P.nYearofAccount),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),P.nYearofAccount) END  AS [YearOfAccount],
   TF1.sCode AS [TrustFund],	
   TR1.sCode AS [RCC],---Risck Code
   TFIL2.scode AS [FIL2],			
   TFIL4.sFILCode4 AS [FIL4],	
   TFIL42.sFILCode4 AS [2ndFIL4],		
   CBL.sLatestCountryCode AS [CountryOfRegulation], 
   COALESCE(NULLIF(convert(varchar(20),cbl.sInsuredName),''),'Uncoded') AS  [ClaimAssured],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtLossFrom,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtLossFrom,101) END  AS [DateofLossFrom],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),c.dtLossTo,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),c.dtLossTo,101) END  AS [DateofLossTo],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtClaimMadeFrom,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtClaimMadeFrom,101) END  AS [ClaimMadeFrom],   
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),c.dtClaimMadeTo,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),c.dtClaimMadeTo,101) END  AS [ClaimMadeTo],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),TC.sCATCode),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),TC.sCATCode) END  AS [CatCode],  
   TE.sEventCode as [EventDescription],   -- varchar(2000)
   ''  AS [SeverityCode], 
   '' as [SeverityDescription],
   TT.sTransactionCode AS [TransactionTypeCode], 
   TT.sTransaction as [TransactionType],		
   TR.sCode AS [ReserveQualifierCode], 
   TR.sReserveQualifier as [ReserveQualifier], 
   TT.sTransaction as [ReserveType],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtClaim1stReported,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtClaim1stReported,101) END  AS [DateAdvised],
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(10),C.dtLastReviewed,101),''))=0 THEN '1/1/1900' ELSE CONVERT(VARCHAR(10),C.dtLastReviewed,101) END  AS [BureauLastSeen],
   COALESCE(NULLIF(convert(varchar(20),CM.sMovementReference),''),'Uncoded') AS  [LatestMovementReference],
   ISNULL(CS.dSectionLinePC,0) AS [SignedLinePC],   
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CR1.SCCY),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CR1.SCCY) END  AS [OriginalCCY], 
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),CR2.SCCY),''))=0 THEN '-9999' ELSE CONVERT(VARCHAR(5),CR2.SCCY) END  AS [SettlementCCY],   
   ISNULL(CM.dPaidROEOrig,0) as [OriginalCCYROE],
   ISNULL(CM.dSettROE,0) as [SettlementCCYROE],
   ISNULL(CM.dPaidToDateOrig100,0)  as [OCBureauPaidtoDate],
   ISNULL(CM.dReserveOrig100,0)   as [OCBureauOutstanding],
   ISNULL(CM.dReserveOrigShare,0) as [OCSyndicateOutstanding],
   ISNULL(CM.dPaidToDateSett100,0) as [SettlementCCYBureauPaidtoDate],
   ISNULL(CM.dReserveSett100,0) as [SettlementCCYBureauOutstanding],
   ISNULL(CM.dReserveSettShare,0) as [SettlementCCYSyndicateOutstanding],
   ISNULL(CM.dPaidToDateOrigShare,0)   as [OCSyndicatePaidtoDate],
   ISNULL(CM.dPaidToDateSettShare,0) as [SettlementCCYSyndicatePaidtoDate],
      -- new fields
   ISNULL(TOS.sCode,'Uncoded') AS LOB,
   ISNULL(P.sPolicyReference,'Uncoded') as PolicyNumber,
   ISNULL(CT.sCompanyName,'Uncoded') as BrokerCompany,
   ISNULL(TOS.sTypeOfSection,'Uncoded') as LOBName,
--   ISNULL(P.sAssuredName,'Uncoded') as AssuredCompany, ClaimAssured
   ISNULL(Dept.sSubDivision,'Uncoded') AS Department,
   CASE ISNULL(ProductGroup.scode,'Uncoded') WHEN 'RI' THEN 'Assumed' ELSE 'Direct' END AS BusinessType,
   CASE WHEN LEN(ISNULL(CONVERT(VARCHAR(5),TC.sCatastrophe),''))=0 THEN 'Uncoded' ELSE CONVERT(VARCHAR(5),TC.sCatastrophe) END  AS [CatName]
   from Claim C
   
   --- Inner Joins Family Relationships
   
   INNER JOIN ClaimBureauLloyds CBL on CBL.lClaimKey =  C.lClaimKey
   INNER JOIN ClaimSection CS on CS.lClaimKey =  C.lClaimKey AND CS.lTransactionTypeKey = 16 -- Fee Only
   INNER JOIN ClaimMovement CM on CM.lClaimMovementKey =  CS.lLatestMovementKey -- Latest Movement
   INNER JOIN Policy P on P.lPolicyKey =  C.lPolicyKey
   Inner Join PolicySection PS on PS.lPolicySectionKey = C.lPolicySectionKey
   --- Outer Joins Lookups and Reference Data
   
   LEFT JOIN TRANSACTIONTYPE TT on TT.lTransactionTypeKey =  CS.lTransactionTypeKey
   LEFT JOIN TypeOfReserveQualifier TR on TR.lTypeOfReserveQualifierKey = CM.lTypeOfReserveQualifierKey
   LEFT JOIN Contact CT on CT.lContactKey =  C.lBrokerKey
   LEFT JOIN TypeOfTrustFund TF1 on TF1.lTypeOfTrustFundKey =  CBL.lLatestTrustFundCodeKey
   LEFT JOIN TypeOfRiskCode TR1 on TR1.lTypeOfRiskCodeKey = CBL.lLatestTypeOfRiskCodeKey
   LEFT JOIN TypeOfFILCode2 TFIL2 on TFIL2.lTypeOfFILCode2Key =  CBL.lLatestTypeOfFILCode2Key
   LEFT JOIN TypeOfFILCode4 TFIL4 on TFIL4.lTypeOfFILCode4Key =  CBL.lLatestTypeOfFILCode4Key
   LEFT JOIN TypeOfFILCode4 TFIL42 on TFIL42.lTypeOfFILCode4Key =  CBL.lLatestTypeOfFILCode4SecondKey											  
   LEFT JOIN TYPEOFEVENT TE on TE.lEventKey = C.lEventKey 
   LEFT JOIN TypeOfCat TC on TC.lCatCodeKey =  C.lCatCodeKey
   LEFT JOIN CURRENCY CR1 on CR1.LCURRENCYKEY =  CM.lPaidCcyOrigKey
   LEFT JOIN CURRENCY CR2 on CR2.LCURRENCYKEY =  CM.lSettCcyKey
   LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfSection TOS
   ON PS.lTypeOfSectionKey=TOS.lTypeOfSectionKey
   LEFT JOIN SRC_LLOYDS_DB.dbo.subdivision Dept
   ON PS.lSubdivisionKey=Dept.lSubdivisionKey
   LEFT JOIN TypeOfReportinglayer product     
   ON PS.lTypeOfReportingLayerKey=product.lTypeOfReportingLayerKey
   LEFT JOIN   TypeOfProductGroup ProductGroup
   ON Product.lTypeOfProductGroupKey=ProductGroup.lTypeOfProductGroupKey








