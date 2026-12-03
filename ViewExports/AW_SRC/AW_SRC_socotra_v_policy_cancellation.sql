
CREATE VIEW socotra.v_policy_cancellation
AS 
SELECT c.Id,
       c.policy_id,
       c.cancellation_flag,
       c.date_incident,
       c.description_incident 
FROM 
		(
		SELECT	b.groupLocator AS Id,
				p.policyDisplayId AS policy_id ,
				'Y' AS cancellation_flag ,
				CAST(b.imposed_date AS DATE) AS date_incident,
				b.imposed_desc AS description_incident,
				RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	socotra.imposed_group b
				LEFT JOIN socotra.PolicyCharacteristics pc ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
				LEFT JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
				WHERE	pc.replacedTimestamp = '1900-01-01'
						AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
		) c
WHERE	c.is_current =  1

