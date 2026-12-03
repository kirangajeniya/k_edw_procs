
CREATE  VIEW openbox_insight.v_PolicyLiabilityDeduction
AS
select 
pld.lPolicyLiabilityDeductionKey,
pld.lPolicyLiabilityKey,
pld.lPolicySectionKey,
pld.lPolicyActivityKey,
pld.lPolicyKey,
pld.lPolicyFolderKey,
pld.lPolicyDeductionKey,
pld.lTypeOfDeductionKey,
pld.DeductionPC,

case when pd.dFixedDeduction is null
then 
	pld.dDeductionAmount100		-- this is %ge based deduction, so use existing PLD amount
else
	-- this is Fixed deduction, so calculate the deduction amount
	convert(decimal(18,2),
	pd.dFixedDeduction * case when pd.lFixedDeductionCcyKey <> pl.lLiabilityPremiumCcyKey and isnull(pd.dFixedDeductionROE,0) > 0
							then (1 / pd.dFixedDeductionROE)	-- use fixed dedn ROE to get to base if fixed dedn ccy different to prem ccy
							else (1 / max_prem_roe.dLiabilityPremiumROE)	-- use premium ROE to get to base if fixed dedn ccy same as prem ccy
							end
	* (pl.dTotalRatedPremium100 / max_prem_roe.dLiabilityPremiumROE)	-- times this premium amount converted to base
	/ case when abs(tprem_base.totalverprem_base) >= 0.01 then tprem_base.totalverprem_base else 1 end	-- over total premium amount converted to base
	* max_prem_roe.dLiabilityPremiumROE	-- converted back to this premium ccy
	)	
end as dDeductionAmount100,

case when pd.dFixedDeduction is null
then 
	pld.dDeductionAmountW		-- this is %ge based deduction, so use existing PLD amount
else
	-- this is Fixed deduction, so calculate the deduction amount
	convert(decimal(18,2),
	pd.dFixedDeduction * case when pd.lFixedDeductionCcyKey <> pl.lLiabilityPremiumCcyKey and isnull(pd.dFixedDeductionROE,0) > 0
							then (1 / pd.dFixedDeductionROE)	-- use fixed dedn ROE to get to base if fixed dedn ccy different to prem ccy
							else (1 / max_prem_roe.dLiabilityPremiumROE)	-- use premium ROE to get to base if fixed dedn ccy same as prem ccy
							end
	* (pl.dTotalRatedPremium100 / max_prem_roe.dLiabilityPremiumROE)	-- times this premium amount converted to base
	/ case when abs(tprem_base.totalverprem_base) >= 0.01 then tprem_base.totalverprem_base else 1 end	-- over total premium amount converted to base
	* max_prem_roe.dLiabilityPremiumROE	-- converted back to this premium ccy
	* (isnull(ps.dActualEstimatedLinePC,0) / 100)
	)	
end as dDeductionAmountW,

case when pd.dFixedDeduction is null
then 
	pld.dDeductionAmountS		-- this is %ge based deduction, so use existing PLD amount
else
	-- this is Fixed deduction, so calculate the deduction amount
	convert(decimal(18,2),
	pd.dFixedDeduction * case when pd.lFixedDeductionCcyKey <> pl.lLiabilityPremiumCcyKey and isnull(pd.dFixedDeductionROE,0) > 0
							then (1 / pd.dFixedDeductionROE)	-- use fixed dedn ROE to get to base if fixed dedn ccy different to prem ccy
							else (1 / max_prem_roe.dLiabilityPremiumROE)	-- use premium ROE to get to base if fixed dedn ccy same as prem ccy
							end
	* (pl.dTotalRatedPremium100 / max_prem_roe.dLiabilityPremiumROE)	-- times this premium amount converted to base
	/ case when abs(tprem_base.totalverprem_base) >= 0.01 then tprem_base.totalverprem_base else 1 end	-- over total premium amount converted to base
	* max_prem_roe.dLiabilityPremiumROE	-- converted back to this premium ccy
	* (isnull(ps.dActualSignedLinePC,0) / 100)
	)	
end as dDeductionAmountS,

pld.lPolicyInterestDeductionCcyKey,
pld.dPolicyInterestDeductionROE,
pld.bAddition,
pld.nADDITION
from AW_SRC.openbox_insight.PolicyLiabilityDeduction pld
inner join AW_SRC.openbox_insight.policydeduction pd
on pld.lPolicyDeductionKey = pd.lPolicyDeductionKey
inner join AW_SRC.openbox_insight.PolicyLiability pl
on pld.lPolicyLiabilityKey = pl.lPolicyLiabilityKey
inner join AW_SRC.openbox_insight.policysection ps
on pl.lPolicySectionKey = ps.lPolicySectionKey
-- total premium converted to base (using max roe for that ccy), for apportioning the Fixed dedn amount across premiums
inner join (
	select x.lpolicysectionkey,sum(x.dTotalRatedPremium100 / y.dLiabilityPremiumROE) as totalverprem_base
	from AW_SRC.openbox_insight.policyliability x
	inner join (
		select lpolicysectionkey,lLiabilityPremiumCcyKey,max(dLiabilityPremiumROE) as dLiabilityPremiumROE
		from AW_SRC.openbox_insight.policyliability
		group by lpolicysectionkey,lLiabilityPremiumCcyKey
		) y
	on x.lPolicySectionKey = y.lPolicySectionKey
	and x.lLiabilityPremiumCcyKey = y.lLiabilityPremiumCcyKey
	group by x.lpolicysectionkey
) tprem_base
on pld.lPolicySectionKey = tprem_base.lPolicySectionKey
-- max roe by ccy, to resolve discrepancies due to multi prem with different ROE
inner join (
	select lpolicysectionkey,lLiabilityPremiumCcyKey,max(dLiabilityPremiumROE) as dLiabilityPremiumROE
	from AW_SRC.openbox_insight.policyliability
	group by lpolicysectionkey,lLiabilityPremiumCcyKey
) max_prem_roe
on pl.lPolicySectionKey = max_prem_roe.lPolicySectionKey
and pl.lLiabilityPremiumCcyKey = max_prem_roe.lLiabilityPremiumCcyKey


