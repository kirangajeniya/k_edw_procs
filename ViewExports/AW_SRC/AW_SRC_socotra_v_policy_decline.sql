
CREATE VIEW socotra.v_policy_decline
AS 
SELECT	c.Id,
        c.policy_id,
        c.decline_flag,
        c.date_loss,
        c.claim_amt,
        c.driver_name,
        c.details_incident 
FROM 
		(
		SELECT	b.groupLocator AS Id,
				p.policyDisplayId AS policy_id ,
				'Y' AS decline_flag ,
				CAST(b.claim_declined_loss_date AS DATE) AS date_loss,
				CAST(b.claim_declined_amount AS MONEY) AS claim_amt ,
				b.claim_declined_driver AS driver_name ,
				b.claim_declined_desc AS details_incident,
				RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	socotra.claims_declined_group b
				LEFT JOIN socotra.policyCharacteristics pc ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
				LEFT JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
		WHERE	pc.replacedTimestamp = '1900-01-01'
				AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
		) c
WHERE	c.is_current =  1

