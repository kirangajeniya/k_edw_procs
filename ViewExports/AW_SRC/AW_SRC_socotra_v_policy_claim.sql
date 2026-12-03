
CREATE VIEW socotra.v_policy_claim
AS 

SELECT	c.Id,
        c.policy_id,
        c.claim_flag,
        c.date_loss,
        c.claim_amt,
        c.driver_name,
        c.claim_fault,
        c.details_incident
FROM 
		(
		SELECT	b.groupLocator AS Id,
				p.policyDisplayId AS policy_id ,
				'Y' AS claim_flag ,
				CAST(b.claim_loss_date AS DATE) AS date_loss,
				CAST(b.claim_amount AS MONEY) AS claim_amt ,
				b.claim_driver AS driver_name ,
				b.claim_fault AS claim_fault ,
				b.claim_desc AS details_incident ,
				RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	socotra.claims_incurred_group b
				LEFT JOIN socotra.PolicyCharacteristics pc ON pc.policyCharacteristicsLocator = B.policyCharacteristicsLocator
				LEFT JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
		WHERE	pc.replacedTimestamp = '1900-01-01'
				AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
		) c
WHERE	c.is_current =  1

