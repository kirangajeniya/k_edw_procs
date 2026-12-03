
CREATE VIEW	socotra.v_summary_policy
AS

WITH	exclude_testpolicies
AS		(SELECT DISTINCT policylocator FROM socotra.policyCharacteristics pc WHERE pc.broker_account != 'ALLIEDWBROK_PRDTEST')

SELECT	a.policyLocator ,
		p.policydisplayid AS policyid ,
		SUM(pc.fsl_amount) AS fsl_amount,
		SUM(pc.gst_amount) AS gst_amount,
		SUM(pc.stamp_amount) AS stamp_amount,
		SUM(a.premium) AS commercial_premium,
		SUM(a.technicalPremium) AS technical_premium
FROM 
(
SELECT	pc.policyLocator,
		pc.replacedTimestamp,
		pc.perilCharacteristicsLocator ,
		pc.premium,
		pc.technicalpremium,
		RANK() OVER (PARTITION BY pc.policyLocator ORDER BY m.modificationNumber desc) AS is_latest,
		ISNULL(m.newPolicyCharacteristicsLocator , pc.PolicyCharacteristicsLocator) AS newPolicyCharacteristicsLocator
FROM	socotra.perilCharacteristics pc WITH(NOLOCK)
		LEFT JOIN socotra.modifications m WITH(NOLOCK) ON m.modificationLocator = pc.policyModificationLocator
		INNER JOIN exclude_testpolicies e ON e.policyLocator = m.policyLocator
WHERE
		pc.replacedTimestamp='1900-01-01 00:00:00.000'
) a
		LEFT JOIN socotra.policies p WITH(NOLOCK) ON p.policylocator = a.policyLocator
		LEFT JOIN socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyCharacteristicsLocator = a.newPolicyCharacteristicsLocator AND pc.replacedTimestamp = '1900-01-01 00:00:00.000'
WHERE	a.is_latest =1
GROUP BY
		a.policyLocator ,
		p.policydisplayid


