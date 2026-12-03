
CREATE VIEW	socotra.v_transaction_vehicle_interestedparty
AS 

SELECT	 pvt.exposureCharacteristicsLocator
		,MAX([party_type_1]) AS party_type_1
		,MAX([party_type_2]) AS party_type_2
		,MAX([party_type_3]) AS party_type_3
		,MAX([party_type_4]) AS party_type_4
		,MAX([party_type_5]) AS party_type_5
		,MAX([party_type_6]) AS party_type_6
		,MAX([party_type_7]) AS party_type_7
		,MAX([party_type_8]) AS party_type_8
		,MAX([party_type_9]) AS party_type_9
		,MAX([party_type_10]) AS party_type_10
		,MAX([party_type_11]) AS party_type_11
		,MAX([party_type_12]) AS party_type_12
		,MAX([party_type_13]) AS party_type_13
		,MAX([party_type_14]) AS party_type_14
		,MAX([party_type_15]) AS party_type_15
		,MAX([party_type_16]) AS party_type_16
		,MAX([party_type_17]) AS party_type_17
		,MAX(party_type_cnt) AS party_type_cnt
FROM

(
SELECT	va.exposureCharacteristicsLocator,
		va.financing_type AS party_type,
		COUNT(va.groupLocator) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS party_type_cnt,
		'party_type_' + CAST(RANK() OVER (PARTITION BY va.exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS party_type_sequence
FROM	socotra.vehicle_interested_parties_group va WITH(NOLOCK)
) p
PIVOT
(MAX(party_type)
 FOR party_type_sequence IN 
		([party_type_1],[party_type_2],[party_type_3],[party_type_4],[party_type_5],[party_type_6],[party_type_7],[party_type_8],[party_type_9],[party_type_10],[party_type_11],[party_type_12],[party_type_13],[party_type_14],[party_type_15],[party_type_16],[party_type_17])
) AS pvt

GROUP BY
		pvt.exposureCharacteristicsLocator

