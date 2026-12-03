
CREATE VIEW socotra.v_policy_insolvency
AS
SELECT	c.Id,
        c.policy_id,
        c.insolvency_flag,
        c.date_incident,
        c.description_incident
FROM 
		( 
		SELECT	b.groupLocator AS Id,
				p.policyDisplayId AS policy_id ,
				'Y' AS insolvency_flag ,
				CAST(b.insolvent_date AS DATE) AS date_incident,
				b.insolvent_desc AS description_incident,
				RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	socotra.insolvent_group b
				LEFT JOIN socotra.PolicyCharacteristics pc ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
				LEFT JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
		WHERE	pc.replacedTimestamp = '1900-01-01'
				AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
		) c
WHERE	c.is_current =  1


