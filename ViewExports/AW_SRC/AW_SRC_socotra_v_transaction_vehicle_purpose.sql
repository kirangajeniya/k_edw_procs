
CREATE	VIEW	socotra.v_transaction_vehicle_purpose
AS

WITH	vehicle_purpose_list
AS		(
		SELECT	exposureCharacteristicLocator,
				LTRIM(RTRIM(m.n.value('.[1]','varchar(8000)'))) AS Purpose,
				'Purpose_' + CAST(ROW_NUMBER() OVER (PARTITION BY t.exposureCharacteristicLocator ORDER BY m.n.value('.[1]','varchar(8000)')) AS VARCHAR(3)) AS PurposeSequence
		FROM
		(
		SELECT  vc.exposureCharacteristicLocator,
				CAST('<XMLRoot><RowData>' + REPLACE(vc.Purpose,',','</RowData><RowData>') + '</RowData></XMLRoot>' AS XML) AS x
		FROM    socotra.exposureCharacteristics vc WITH(NOLOCK)
				--LEFT JOIN socotra.exposures e ON e.exposureLocator = vc.exposurelocator
		WHERE   RTRIM(LTRIM(Purpose)) != ''
		)t
		CROSS APPLY x.nodes('/XMLRoot/RowData')m(n)
		)

SELECT	pvt.exposureCharacteristicLocator AS exposureCharacteristicsLocator,
		pvt.purpose_cnt,
		[Purpose_1],[Purpose_2],[Purpose_3],[Purpose_4],[Purpose_5],[Purpose_6],[Purpose_7],[Purpose_8],[Purpose_9],[Purpose_10],[Purpose_11],[Purpose_12],[Purpose_13],[Purpose_14],[Purpose_15],[Purpose_16],[Purpose_17]

FROM
(
SELECT	vpl.exposureCharacteristicLocator,
		vpl.Purpose,
		vpl.PurposeSequence,
		COUNT(vpl.purpose) over (partition by exposureCharacteristicLocator) as purpose_cnt
FROM	vehicle_purpose_list vpl
) p
PIVOT
(MAX(Purpose) FOR PurposeSequence IN 
		([Purpose_1],[Purpose_2],[Purpose_3],[Purpose_4],[Purpose_5],[Purpose_6],[Purpose_7],[Purpose_8],[Purpose_9],[Purpose_10],[Purpose_11],[Purpose_12],[Purpose_13],[Purpose_14],[Purpose_15],[Purpose_16],[Purpose_17])
) AS pvt;
