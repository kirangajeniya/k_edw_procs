


CREATE VIEW [SSIS].[vw_LLYDS_LKP_PolicyDebt]

AS

/**********************************************************************************
**     Name:    vw_LLYDS_LKP_PolicyDebt
**     Desc:    Feeds tables LOOKUP_LLOYDS_POLICY_DEBT and EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
**     Tables:  

**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		10/24/2010	Rohit Motiani   Initial Version
**		08/09/2011  Rohit Motiani	Changed Allocation Sequence

**********************************************************************************/


SELECT
PS.lOriginalPolicySectionKey
,PL.lPolicyLiabilityKey
,PLCI.LPolicyLiabilityCustomInstalmentKEY
,PL.lLiabilityPremiumCcyKey
,TB.lTypeOfPremiumBasisKey
,PS.sSectionReference COLLATE Latin1_General_CI_AI AS SectionReference 
,c.sccy COLLATE Latin1_General_CI_AI AS PremiumCCY 
,TP.scode AS PremiumType
,TP.sPremiumType AS PremiumTypeDesc
,TB.scode AS PremiumBasis
,TB.sTypeOfPremiumBasis AS PremiumBasisDesc
,ISNULL(PL.dTotalRatedPremium100,0) AS d100PCPremiumOC
,ISNULL(PS.dDeductionsPC,0) AS DeductionsTotal
,ISNULL(PLCI.dVersionGrossPremium100,0) AS PremiumInstalment
,ISNULL(PLCI.nAmountPC,0) AS InstalmentPC
,PLCI.dtInstalmentInception AS InstalmentInceptionDate
,PLCI.nTermsofTradeDays AS TermsOfTrade
,PLCI.DTDUE AS DueDate
,ISNULL(PL.dLiabilityPremiumROE,0) AS OriginalPremiumRateOfExchange
,ISNULL(PS.dWrittenLinePC,0) AS WrittenLinePC
,ISNULL(PS.dActualEstimatedLinePC,0) AS EstimatedLinePC
,ISNULL(PS.dSignedLinePC,0) AS SignedLinePC
,ISNULL(PS.dSignedOrderPC,0) AS OrderPC
,ISNULL(PLCI.dVersionGrossPremium100,0) * ISNULL(PS.dActualSignedLinePC/100,0) AS Gross_PremiumOCOurShareSigned
,ISNULL(PLCI.dVersionGrossPremium100,0) * ISNULL((PS.dActualSignedLinePC/100),0)* ISNULL((PS.dDeductionsPC/100),0) AS DeductionsOCOurShareSigned
,ISNULL(PLCI.dVersionGrossPremium100,0) * (PS.dActualSignedLinePC/100)* (1-ISNULL((PS.dDeductionsPC/100),0)) AS Net_PremiumOCOurShareSigned
,ISNULl((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((PS.dActualSignedLinePC/100),0) AS GrossPremiumUSDOurShare_Signed
,ISNULL((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((PS.dActualSignedLinePC/100),0)* ISNULL((PS.dDeductionsPC/100),0) AS DeductionsUSDOurShareSigned
,ISNULL((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((PS.dActualSignedLinePC/100),0)* (1-ISNULL((PS.dDeductionsPC/100),0)) AS NetPremiumUSDOurShareSigned
,ISNULL(PLCI.dVersionGrossPremium100,0) * ISNULL(ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100,0) AS GrossPremiumOCOurShareReporting
,ISNULL(PLCI.dVersionGrossPremium100,0) * ISNULL((ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100),0)* ISNULL((PS.dDeductionsPC/100),0) AS DeductionsOCOurShareReporting
,ISNULL(PLCI.dVersionGrossPremium100,0) * (ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100)* (1-ISNULL((PS.dDeductionsPC/100),0)) AS NetPremiumOCOurShareReporting
,ISNULl((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100),0) AS GrossPremiumUSDOurShareReporting
,ISNULL((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100),0)* ISNULL((PS.dDeductionsPC/100),0) AS DeductionsUSDOurShareReporting
,ISNULL((PLCI.dVersionGrossPremium100/PL.dLiabilityPremiumROE),0) * ISNULL((ISNULL(PS.dActualSignedLinePC,PS.dActualEstimatedLinePC)/100),0)* (1-ISNULL((PS.dDeductionsPC/100),0)) AS NetPremiumUSDOurShareReporting
,ESM.sEntitySTateMember AS SectionStatus
,PS.dActualSignedLinePC AS ActualSignedLinePC
,CONVERT(MONEY,0) AS GrossAllocatedCashOriginal
,CONVERT(MONEY,0) AS [GrossAllocatedCashUSD]
,CONVERT(MONEY,0) AS [NetAllocatedCashOriginal]
,CONVERT(MONEY,0) AS [NetAllocatedCashUSD]
,CONVERT(MONEY,0) AS [GrossOutstandingDebtOriginal]
,CONVERT(MONEY,0) AS [GrossOutstandingDebtUSD]
,CONVERT(MONEY,0) AS [NetOutstandingDebtOriginal]
,CONVERT(MONEY,0) AS [NetOutstandingDebtUSD]
,CONVERT(MONEY,0) AS [GrossUnallocatedCashOriginal]
,CONVERT(MONEY,0) AS [GrossUnallocatedCashUSD]
,CONVERT(MONEY,0) AS [NetUnallocatedCashOriginal]
,CONVERT(MONEY,0) AS [NetUnallocatedCashUSD]
,ROW_NUMBER() OVER (PARTITION BY lOriginalPolicySectionKey,lLiabilityPremiumCcyKey ORDER BY (CASE WHEN PLCI.dVersionGrossPremium100 < 0 THEN PLCI.dVersionGrossPremium100 ELSE CAST(PLCI.DTDUE AS INT) END),ISNULL(PLCI.dVersionGrossPremium100,0),PLCI.LPolicyLiabilityCustomInstalmentKEY) AS AllocationSeq

FROM
PolicyLiabilityCustomInstalment PLCI
INNER JOIN PolicyLiability PL ON PL.lPolicyLiabilityKey = PLCI.lPolicyLiabilityKey--join on policy liability
INNER JOIN PolicySection PS ON PS.lPolicySectionKey = PL.lPolicySectionKey--join on policy section
INNER JOIN Policy P ON P.lPolicyKey = PS.lPolicyKey --join on policy
LEFT JOIN Currency C ON C.lCurrencykey = PL.lLiabilityPremiumCcyKey--join on currency
LEFT JOIN TypeofPremium TP ON TP.lTypeOfPremiumKey = PL.lTypeofPremiumKey--join on premium type
LEFT JOIN TypeOfPremiumBasis TB ON TB.lTypeOfPremiumBasisKey = PL.lTypeOfPremiumBasisKey--join on premium basis
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS--join on entity states
ON EIS.lInstanceKey = PS.lPolicySectionKey--join on policy section
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON --join on entity state members to get section status
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey

WHERE 1 = 1
AND P.lActivePolicyActivityKey = PS.lPolicyActivitykey -- latest Versions Only
AND EIS.lEntitykey = 614---policy section
AND ESM.sEntitySTateMember <> 'VOID'---exclude void policies


