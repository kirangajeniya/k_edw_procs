
CREATE VIEW socotra.v_vehicle_purpose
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

		SELECT	
				t.policy_id,
				t.vehicle_id,
				LTRIM(RTRIM(m.n.value('.[1]','varchar(8000)'))) AS vehicle_purpose,
				CONVERT(VARCHAR(500),HASHBYTES('SHA1',t.policy_id + t.vehicle_id + LTRIM(RTRIM(m.n.value('.[1]','varchar(8000)')))) ) AS PurposeId
		FROM
		(
		SELECT  e.vehicleid AS vehicle_id,
				p.policy_id AS policy_id,
				CAST('<XMLRoot><RowData>' + REPLACE(vc.purpose,',','</RowData><RowData>') + '</RowData></XMLRoot>' AS XML) AS x,
				RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp  DESC) AS is_current
		FROM    socotra.exposureCharacteristics vc WITH(NOLOCK)
				INNER JOIN socotra.exposures e WITH(NOLOCK) ON e.exposureLocator = vc.exposureLocator
				INNER JOIN policies p ON e.policyLocator = p.policyLocator
		WHERE   RTRIM(LTRIM(Purpose)) != ''
				AND vc.replacedTimestamp = '1900-01-01'
		) t 
		CROSS APPLY x.nodes('/XMLRoot/RowData')m(n)
		WHERE
        t.is_current = 1


