
CREATE VIEW lp7.lookup_lloyds_policy_debt
AS

SELECT left(sectionreference, 10) AS policynumber,
	premiumccy AS originalcurrencycode,
	credit_control_comment,
	sum(grosspremiumocoursharereporting) AS awac_gross_premium_total,
	sum(netpremiumocoursharereporting) AS awac_net_premium_total,
	sum(grossallocatedcashoriginal + grossunallocatedcashoriginal) AS gross_cash_orig,
	sum(netallocatedcashoriginal + netunallocatedcashoriginal) AS net_cash_orig
FROM EDW_PREPROD.dbo.lookup_lloyds_policy_debt
WHERE left(sectionreference, 10) IN (
		SELECT policynumber
		FROM EDW_PREPROD.dbo.LOOKUP_BINDER
		WHERE policytype LIKE '%master%'
			AND policytype NOT LIKE '%declar%'
		)
GROUP BY left(sectionreference, 10),
	premiumccy,
	credit_control_comment
	
UNION
	
SELECT left(bind.masterpolicy, 10) AS policynumber,
	premiumccy AS originalcurrencycode,
	NULL AS credit_control_comment,
	sum(grosspremiumocoursharereporting) AS awac_gross_premium_total,
	sum(netpremiumocoursharereporting) AS awac_net_premium_total,
	sum(grossallocatedcashoriginal + grossunallocatedcashoriginal) AS gross_cash_orig,
	sum(netallocatedcashoriginal + netunallocatedcashoriginal) AS net_cash_orig
FROM EDW_PREPROD.dbo.lookup_lloyds_policy_debt debt,
	EDW_PREPROD.dbo.LOOKUP_BINDER bind
WHERE left(sectionreference, 10) = bind.policynumber
	AND bind.policytype LIKE '%dec%'
	AND NOT isnull(bind.masterpolicy, '') = ''
GROUP BY bind.masterpolicy,
	premiumccy
