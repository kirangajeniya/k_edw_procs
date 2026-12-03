 
CREATE VIEW [socotra].[v_modification_exposure]
AS 

WITH	
all_exposurecharacteristics
AS 
(		SELECT *,CASE WHEN NewExposureCharacteristicsLocator IS NULL THEN 0 ELSE 1 END AS changeIndicator
		FROM 
		(SELECT	DISTINCT
				m.PolicyLocator,
				em.exposurelocator,
				m.newPolicyCharacteristicsLocator AS NewPolicyCharacteristicsLocator,
				em.newExposureCharacteristicsLocator AS NewExposureCharacteristicsLocator,
				m.modificationNumber AS number,
				RANK() OVER (PARTITION BY m.PolicyLocator ORDER BY m.modificationNumber DESC) AS is_current,
				m.modificationName AS Name,
				e.vehicleId AS vehicleid
		FROM 
				socotra.modifications m WITH(NOLOCK)
				LEFT JOIN socotra.exposureModifications em WITH(NOLOCK) ON em.policyModificationLocator = m.modificationLocator
				LEFT JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = em.exposureLocator
		--WHERE	m.PolicyLocator = '100036328'
		) a
), 

all_exposurecharacteristics_rowgroup
AS 
(SELECT *,SUM(changeIndicator) OVER (PARTITION BY policylocator ORDER BY all_exposurecharacteristics.is_current DESC) AS rowgroup FROM all_exposurecharacteristics)

SELECT	
		f.Number,
		f.Name,
		f.PolicyLocator,
		f.vehicleid,
		f.ExposureLocator,
		f.NewExposureCharacteristicsLocator,
		CASE	WHEN f.NewExposureCharacteristicsLocator IS NOT NULL THEN f.NewExposureCharacteristicsLocator
		ELSE	MAX(f.NewExposureCharacteristicsLocator) OVER (PARTITION BY f.PolicyLocator,f.rowgroup,f.ExposureLocator) END AS ExposureCharacteristicsLocator_latest,
		f.is_current
FROM	
		all_exposurecharacteristics_rowgroup f


