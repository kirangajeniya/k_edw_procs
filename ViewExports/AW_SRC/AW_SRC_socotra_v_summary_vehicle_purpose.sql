
CREATE VIEW socotra.v_summary_vehicle_purpose
AS 

WITH	vehicle_purpose_list
AS		(
		SELECT	vehicle_id,
				LTRIM(RTRIM(m.n.value('.[1]','varchar(8000)'))) AS Purpose,
				'Purpose_' + CAST(ROW_NUMBER() OVER (PARTITION BY t.vehicle_id ORDER BY m.n.value('.[1]','varchar(8000)')) AS VARCHAR(3)) AS PurposeSequence
		FROM
		(
		SELECT  e.vehicleid as vehicle_id,
				CAST('<XMLRoot><RowData>' + REPLACE(vc.Purpose,',','</RowData><RowData>') + '</RowData></XMLRoot>' AS XML) AS x,
				RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp DESC) AS is_current
		FROM    socotra.exposureCharacteristics vc
				LEFT JOIN socotra.exposures e ON e.exposureLocator = vc.exposurelocator
		WHERE   RTRIM(LTRIM(Purpose)) != ''
				AND vc.replacedTimestamp = '1900-01-01'
		) t
		CROSS APPLY x.nodes('/XMLRoot/RowData')m(n)
		WHERE t.is_current = 1
		--added the latest exposure logic
		)

SELECT	pvt.vehicle_id,
		pvt.purpose_cnt,
		[Purpose_1],[Purpose_2],[Purpose_3],[Purpose_4],[Purpose_5],[Purpose_6],[Purpose_7],[Purpose_8],[Purpose_9],[Purpose_10],[Purpose_11],[Purpose_12],[Purpose_13],[Purpose_14],[Purpose_15],[Purpose_16],[Purpose_17]

FROM
(
SELECT	vpl.vehicle_id,
		vpl.Purpose,
		vpl.PurposeSequence,
		COUNT(vpl.purpose) over (partition by vehicle_id) as purpose_cnt
FROM	vehicle_purpose_list vpl
) p
PIVOT
(MAX(Purpose) FOR PurposeSequence IN 
		([Purpose_1],[Purpose_2],[Purpose_3],[Purpose_4],[Purpose_5],[Purpose_6],[Purpose_7],[Purpose_8],[Purpose_9],[Purpose_10],[Purpose_11],[Purpose_12],[Purpose_13],[Purpose_14],[Purpose_15],[Purpose_16],[Purpose_17])
) AS pvt





