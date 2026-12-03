
CREATE	VIEW socotra.v_vehicle_youngdriver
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
        a.youngdriver_dob_flag_1,
        a.youngdriver_firstname,
        a.youngdriver_surname,
        a.license_age,
        a.youngdriver_dob,
        a.youngdriverid
FROM
(
SELECT	
		p.policy_id AS policy_id ,
		e.vehicleId AS vehicle_id ,
		'Y' AS youngdriver_dob_flag_1,
		a.driver_firstname AS youngdriver_firstname,
		a.driver_lastname AS youngdriver_surname,
		a.driver_age_licensed AS license_age ,
		CAST(a.driver_dob AS DATE) AS youngdriver_dob ,
		a.groupLocator AS youngdriverid,
		RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp  DESC) AS is_current
FROM	
		socotra.vehicle_drivers_group a WITH(NOLOCK)
		INNER JOIN socotra.exposureCharacteristics vc WITH(NOLOCK) ON vc.exposureCharacteristicLocator = a.exposureCharacteristicsLocator
		INNER JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = vc.exposureLocator
		INNER JOIN policies p ON p.policyLocator = e.policyLocator
WHERE 
		vc.replacedTimestamp = '1900-01-01'
) a
WHERE	a.is_current = 1


