
CREATE  VIEW [openbox_insight].[raw_underwriting_transaction]
AS
    WITH    pl_roe
              AS ( SELECT DISTINCT
                            lPolicyLiabilityKey ,
                            dLiabilityPremiumROE ,
                            lLiabilityPremiumCcyKey ,
                            lCountryKey
                   FROM     AW_SRC.openbox_insight.PolicyLiability
                 ),
            earnings_dates
              AS ( SELECT   lpolicyactivitykey ,
                            dtperiodfrom ,
                            dtperiodto,
							dtCancel
                   FROM     aw_src.openbox_insight.policyactivity
                 ),
            risk_splits
              AS ( SELECT   lPolicySectionKey ,
                            lTypeOfRCCKey ,
                            SUM(dSplitPC) AS dSplitPC
                   FROM     AW_SRC.openbox_insight.PolicySectionRCCSplit
                   GROUP BY lPolicySectionKey ,
                            lTypeOfRCCKey
                 ),
			trans_date AS
			(
				SELECT MAX(dtSigningDate) AS dtTransaction, 1 as lKey FROM AW_SRC.openbox_insight.PolicySigning
			)
    SELECT  1 AS source_key ,
            pl.lPolicyKey ,
            pl.lPolicySectionKey ,
            pl.lPolicyActivityKey ,
            pl.lPolicyLiabilityKey ,
            pl.lPolicyLiabilityDeductionKey ,
            pl.bAddition ,
            pl.dDeductionAmountW ,
            pl.dDeductionAmountS ,
            pl.lTypeOfDeductionKey ,
            CAST(NULL AS NUMERIC(18, 2)) AS dTotalRatedPremium100 ,
            pl_roe.dLiabilityPremiumROE ,
            pl_roe.lLiabilityPremiumCcyKey ,
            pl_roe.lCountryKey ,
            rs.lTypeOfRCCKey ,
            rs.dSplitPC ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionNetPremiumShareW ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionNetPremiumShareS ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionNetPremiumShareT ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionGrossPremiumShareW ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionGrossPremiumShareS ,
            CAST(NULL AS NUMERIC(18, 2)) AS dVersionGrossPremiumShareT ,
			dtperiodfrom,
			dtperiodto,
			dtCancel,
			td.dtTransaction
    FROM    AW_SRC.openbox_insight.PolicyLiabilityDeduction AS pl
            INNER JOIN pl_roe ON pl.lPolicyLiabilityKey = pl_roe.lPolicyLiabilityKey
			INNER JOIN earnings_dates d ON pl.lpolicyactivitykey = d.lpolicyactivitykey
			LEFT JOIN risk_splits rs ON pl.lPolicySectionKey = rs.lPolicySectionKey
			INNER JOIN trans_date td ON td.lKey = 1

    UNION ALL

    SELECT  1 AS source_key ,
            p.lPolicyKey ,
            p.lPolicySectionKey ,
            p.lPolicyActivityKey ,
            p.lPolicyLiabilityKey ,
            NULL ,
            NULL ,
            NULL ,
            NULL ,
            NULL ,
            p.dTotalRatedPremium100 ,
            p.dLiabilityPremiumROE ,
            p.lLiabilityPremiumCcyKey ,
            p.lCountryKey ,
            rs.lTypeOfRCCKey ,
            rs.dSplitPC ,
            p.dVersionNetPremiumShareW ,
            p.dVersionNetPremiumShareS ,
            p.dVersionNetPremiumShareT ,
            p.dVersionGrossPremiumShareW ,
            p.dVersionGrossPremiumShareS ,
            p.dVersionGrossPremiumShareT ,
			dtperiodfrom,
			dtperiodto,
			dtCancel,
			td.dtTransaction
    FROM    AW_SRC.openbox_insight.PolicyLiability AS p
			INNER JOIN earnings_dates d ON p.lpolicyactivitykey = d.lpolicyactivitykey            
			LEFT JOIN risk_splits rs ON p.lPolicySectionKey = rs.lPolicySectionKey
			INNER JOIN trans_date td ON td.lKey = 1


