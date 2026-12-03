
CREATE VIEW socotra.v_vehicle_attachments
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
        a.attachment_type_flag_1,
        a.attachment_type,
        a.attachment_sum_insured,
        a.attachment_desc,
        a.attachmentid
FROM	
(
SELECT	
		p.policy_id AS policy_id ,
		e.vehicleId AS vehicle_id ,
		'Y' AS attachment_type_flag_1,
		a.attachment_type AS attachment_type,
		CAST(a.sum_insured AS MONEY) AS attachment_sum_insured,
		'' AS attachment_desc,
		a.groupLocator AS attachmentid,
		RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp  DESC) AS is_current
FROM	
		socotra.vehicle_attachments_group a WITH(NOLOCK)
		INNER JOIN socotra.exposureCharacteristics vc WITH(NOLOCK) ON vc.exposureCharacteristicLocator = a.exposureCharacteristicsLocator
		INNER JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = vc.exposureLocator
		INNER JOIN policies p ON p.policyLocator = e.policyLocator
WHERE 
		vc.replacedTimestamp = '1900-01-01'
) a		WHERE a.is_current = 1	

