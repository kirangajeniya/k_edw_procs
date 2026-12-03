
CREATE VIEW socotra.v_policy_suspension
AS 
SELECT	c.Id,
        c.policy_id,
        c.suspension_flag,
        c.year_incident,
        c.driver_name,
        c.details_incident 
FROM 
		(
		SELECT	b.groupLocator AS Id ,
				p.policyDisplayId AS policy_id ,
				'Y' AS suspension_flag ,
				year(b.driver_restricted_date) AS year_incident,
				b.driver_restricted_name AS driver_name ,
				b.driver_restricted_desc AS details_incident,
				RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	[socotra].[driver_restricted_group] b
				LEFT JOIN socotra.policyCharacteristics pc ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
				LEFT JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
		WHERE	pc.replacedTimestamp = '1900-01-01'
				AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
		) c
WHERE	c.is_current =  1

