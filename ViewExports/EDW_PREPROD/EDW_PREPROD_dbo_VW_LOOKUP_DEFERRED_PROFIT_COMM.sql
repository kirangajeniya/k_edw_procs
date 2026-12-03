
CREATE VIEW [dbo].[VW_LOOKUP_DEFERRED_PROFIT_COMM]
AS 
SELECT  ps.sSectionReference COLLATE Latin1_General_CI_AI AS SectionReference ,
        ps.sSectionReference AS SectionReference_AS ,
        p.sPolicyReference COLLATE Latin1_General_CI_AI AS PolicyNumber ,
        p.sPolicyReference AS PolicyNumber_AS ,
        pd.dDeductionPC AS ProfitCommissionPCT ,
        CASE ISNULL(pd.dDeductionPC, 0)
          WHEN 0 THEN c.SCCY
          ELSE NULL
        END AS FixedProfitCommissionCCY ,
        CASE ISNULL(pd.dDeductionPC, 0)
          WHEN 0 THEN pd.dFixedDeductionROE
          ELSE NULL
        END AS FixedDeductionROE ,
        CASE ISNULL(pd.dDeductionPC, 0)
          WHEN 0 THEN pd.dFixedDeduction
          ELSE NULL
        END AS ProfitCommissionFixedAmount_Orig ,
        pd.dFixedDeduction / pd.dFixedDeductionROE AS ProfitCommissionFixedAmount_USD ,
        'Yes' AS IsProfitCommissionDeferred
FROM    src_lloyds_db.dbo.Policy P
INNER JOIN src_lloyds_db.dbo.Policysection ps
        ON P.lPolicyKey = PS.lPolicyKey
INNER JOIN src_lloyds_db.dbo.policydeduction pd
        ON ps.lPolicySectionKey = pd.lPolicySectionKey
INNER JOIN src_lloyds_db.dbo.TypeOfDeduction tod
        ON pd.lTypeOfDeductionKey = tod.lTypeOfDeductionKey
           AND tod.sDeduction IN ( 'Profit Commission Payable',
                                   'Profit Commission (Estimate)' )
LEFT JOIN src_lloyds_db.dbo.currency c
        ON pd.lFixedDeductionCcyKey = c.LCURRENCYKEY
WHERE   P.lActivePolicyActivityKey = ps.lPolicyActivityKey
        AND pd.bDeferred = -1



