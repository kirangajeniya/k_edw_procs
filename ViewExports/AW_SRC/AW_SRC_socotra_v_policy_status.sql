
CREATE VIEW socotra.v_policy_status
AS 

WITH policy_bound AS 
(
SELECT	DISTINCT 
		m.policyLocator
FROM	socotra.modifications m
WHERE	m.modificationName LIKE '%policy.issue'
		AND m.issuedTimestamp != '1900-01-01 00:00:00.000'
)

SELECT	p.policyDisplayId AS policy_id,
		mv1.decision AS policy_status,
		CASE WHEN pb.PolicyLocator IS NOT NULL AND decision ='accept' THEN 'Y' ELSE 'N' END AS bound_flag ,
		CASE WHEN pb.PolicyLocator IS NULL THEN 'Y' ELSE 'N' END AS quote_flag ,
		CASE WHEN pb.PolicyLocator IS NULL AND decision = 'reject' THEN 'Y' ELSE 'N' END AS declined_flag , 
		CASE WHEN pb.PolicyLocator IS NULL AND decision = 'none' THEN 'Y' ELSE 'N' END AS referral_flag
FROM	socotra.policies p
		LEFT JOIN socotra.modifications mv1 ON mv1.PolicyLocator = p.policyLocator AND mv1.modificationNumber = 0
		LEFT JOIN policy_bound pb ON pb.PolicyLocator = p.policyLocator;



