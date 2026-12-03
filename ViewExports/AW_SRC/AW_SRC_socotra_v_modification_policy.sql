
CREATE	VIEW [socotra].[v_modification_policy]
AS 

WITH	
all_policycharacteristics
AS 
(		SELECT *,CASE WHEN NewPolicyCharacteristicsLocator IS NULL THEN 0 ELSE 1 END AS changeIndicator
		FROM 
		(SELECT	DISTINCT
				m.policyLocator AS PolicyLocator,
				m.newPolicyCharacteristicsLocator AS NewPolicyCharacteristicsLocator,
				m.modificationNumber AS number,
				RANK() OVER (PARTITION BY m.PolicyLocator ORDER BY m.modificationNumber DESC) AS is_current,
				m.modificationName AS name,
				p.policyDisplayId AS policy_id,
				pc.startTimestamp AS StartTimestamp,
				pc.endTimestamp AS EndTimestamp,
				m.premiumChange,
				m.PremiumChangeCurrency
		FROM 
				socotra.modifications m WITH(NOLOCK)
				LEFT JOIN socotra.policyCharacteristics pc ON pc.policyLocator = m.policyLocator AND pc.policyCharacteristicsLocator = m.newPolicyCharacteristicsLocator
				LEFT JOIN socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
		) a
), 

all_policycharacteristics_rowgroup
AS 
(SELECT *,SUM(ap.changeIndicator) OVER (PARTITION BY ap.policylocator ORDER BY ap.is_current DESC) AS rowgroup FROM all_policycharacteristics ap)

SELECT	
		f.StartTimestamp,
		f.EndTimestamp,
		f.PremiumChange,
		f.Number AS endorsement_number,
		f.Name AS endorsement_name,
		f.PolicyLocator ,
		f.policy_id ,
		NewPolicyCharacteristicsLocator AS PolicyCharacteristicsLocator,
		CASE	WHEN f.NewPolicyCharacteristicsLocator IS NOT NULL THEN f.NewPolicyCharacteristicsLocator
		ELSE	MAX(f.NewPolicyCharacteristicsLocator) OVER (PARTITION BY f.PolicyLocator,f.rowgroup) END AS PolicyCharacteristicsLocator_latest,
		f.is_current

FROM	
		all_policycharacteristics_rowgroup f




