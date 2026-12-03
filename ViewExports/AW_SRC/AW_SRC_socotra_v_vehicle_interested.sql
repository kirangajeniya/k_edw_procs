
CREATE VIEW socotra.v_vehicle_interested
AS

WITH policies AS 
(
SELECT	DISTINCT 
		p.policyLocator ,
		p.policyDisplayId AS policy_id
FROM	socotra.policyCharacteristics pc
		INNER JOIN socotra.policies p ON p.policyLocator = pc.policyLocator
WHERE	pc.broker_account != 'ALLIEDWBROK_PRDTEST'
)

SELECT	a.policy_id,
        a.vehicle_id,
        a.party_type_flag_1,
        a.party_name,
        a.party_type,
        a.interestedpartyid
FROM
(
SELECT	
		p.policy_id AS policy_id ,
		e.vehicleId AS vehicle_id ,
		'Y' AS party_type_flag_1,
		a.interested_name AS party_name,
		a.financing_type AS party_type,
		a.groupLocator AS interestedpartyid,
		RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp  DESC) AS is_current
FROM	
		socotra.vehicle_interested_parties_group a WITH(NOLOCK)
		INNER JOIN socotra.exposureCharacteristics vc WITH(NOLOCK) ON vc.exposureCharacteristicLocator = a.exposureCharacteristicsLocator
		INNER JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = vc.exposureLocator
		INNER JOIN policies p ON p.policyLocator = e.policyLocator
WHERE	vc.replacedTimestamp = '1900-01-01'
) a	
WHERE	a.is_current= 1

