
CREATE VIEW socotra.v_vehicle_accessories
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
        a.accessory_type_flag_1,
        a.accessory_type,
        a.accessory_sum_insured,
        a.accessory_desc,
        a.accessoryid
FROM
(
SELECT	
		p.policy_id AS policy_id ,
		e.vehicleId AS vehicle_id ,
		'Y' AS accessory_type_flag_1,
		a.accessory_type AS accessory_type,
		CAST(a.sum_insured AS MONEY) AS accessory_sum_insured,
		'' AS accessory_desc,
		a.groupLocator AS accessoryid,
		RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp  DESC) AS is_current

FROM	
		socotra.vehicle_accessories_group a WITH(NOLOCK) 
		INNER JOIN socotra.exposureCharacteristics vc WITH(NOLOCK) ON vc.exposureCharacteristicLocator = a.exposureCharacteristicsLocator
		INNER JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = vc.exposureLocator
		INNER JOIN policies p ON p.policyLocator = e.policyLocator
WHERE 
		vc.replacedTimestamp = '1900-01-01'
) a
WHERE	a.is_current = 1

