
CREATE VIEW socotra.v_summary_vehicle_modifications
AS 

SELECT	 vehicle_id
		,MAX([modification_type_1]) AS modification_type_1
		,MAX([modification_type_2]) AS modification_type_2
		,MAX([modification_type_3]) AS modification_type_3
		,MAX([modification_type_4]) AS modification_type_4
		,MAX([modification_type_5]) AS modification_type_5
		,MAX([modification_type_6]) AS modification_type_6
		,MAX([modification_type_7]) AS modification_type_7
		,MAX([modification_type_8]) AS modification_type_8
		,MAX([modification_type_9]) AS modification_type_9
		,MAX([modification_type_10]) AS modification_type_10
		,MAX([modification_type_11]) AS modification_type_11
		,MAX([modification_type_12]) AS modification_type_12
		,MAX([modification_type_13]) AS modification_type_13
		,MAX([modification_type_14]) AS modification_type_14
		,MAX([modification_type_15]) AS modification_type_15
		,MAX([modification_type_16]) AS modification_type_16
		,MAX([modification_type_17]) AS modification_type_17
		,MAX([modification_si_1]) AS modification_si_1
		,MAX([modification_si_2]) AS modification_si_2
		,MAX([modification_si_3]) AS modification_si_3
		,MAX([modification_si_4]) AS modification_si_4
		,MAX([modification_si_5]) AS modification_si_5
		,MAX([modification_si_6]) AS modification_si_6
		,MAX([modification_si_7]) AS modification_si_7
		,MAX([modification_si_8]) AS modification_si_8
		,MAX([modification_si_9]) AS modification_si_9
		,MAX([modification_si_10]) AS modification_si_10
		,MAX([modification_si_11]) AS modification_si_11
		,MAX([modification_si_12]) AS modification_si_12
		,MAX([modification_si_13]) AS modification_si_13
		,MAX([modification_si_14]) AS modification_si_14
		,MAX([modification_si_15]) AS modification_si_15
		,MAX([modification_si_16]) AS modification_si_16
		,MAX([modification_si_17]) AS modification_si_17
		,MAX(modification_type_cnt) AS modification_type_cnt
		,MAX(modification_si) AS modification_si_total
FROM

(
SELECT	va.vehicle_id,
		va.modification_sum_insured,
		va.modification_type,
		COUNT(1) OVER (PARTITION BY va.vehicle_id) AS modification_type_cnt,
		SUM(va.modification_sum_insured) OVER (PARTITION BY va.vehicle_id) AS modification_si,
		'modification_SI_' + CAST(RANK() OVER (PARTITION BY vehicle_id ORDER BY va.modificationid) AS VARCHAR(3)) AS modificationsisequence ,
		'modification_type_' + CAST(RANK() OVER (PARTITION BY vehicle_id ORDER BY va.modificationid) AS VARCHAR(3)) AS modificationtypesequence
FROM	socotra.v_vehicle_modifications va
) p
PIVOT
(SUM(modification_sum_insured)
 FOR modificationsisequence IN 
		([modification_SI_1],[modification_SI_2],[modification_SI_3],[modification_SI_4],[modification_SI_5],[modification_SI_6],[modification_SI_7],[modification_SI_8],[modification_SI_9],[modification_SI_10],[modification_SI_11],[modification_SI_12],[modification_SI_13],[modification_SI_14],[modification_SI_15],[modification_SI_16],[modification_SI_17])
) AS pvt

PIVOT
(MAX(modification_type)
 FOR modificationtypesequence IN 
		([modification_type_1],[modification_type_2],[modification_type_3],[modification_type_4],[modification_type_5],[modification_type_6],[modification_type_7],[modification_type_8],[modification_type_9],[modification_type_10],[modification_type_11],[modification_type_12],[modification_type_13],[modification_type_14],[modification_type_15],[modification_type_16],[modification_type_17])
) AS pvt2
GROUP BY
		vehicle_id
;

