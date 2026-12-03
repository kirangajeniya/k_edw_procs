
CREATE VIEW	socotra.v_transaction_vehicle_accessories
AS 
SELECT	 pvt2.exposureCharacteristicsLocator
		,max(accessory_type_1) as accessory_type_1
		,max(accessory_type_2) as accessory_type_2
		,max(accessory_type_3) as accessory_type_3
		,max(accessory_type_4) as accessory_type_4
		,max(accessory_type_5) as accessory_type_5
		,max(accessory_type_6) as accessory_type_6
		,max(accessory_type_7) as accessory_type_7
		,max(accessory_type_8) as accessory_type_8
		,max(accessory_type_9) as accessory_type_9
		,max(accessory_type_10) as accessory_type_10
		,max(accessory_type_11) as accessory_type_11
		,max(accessory_type_12) as accessory_type_12
		,max(accessory_type_13) as accessory_type_13
		,max(accessory_type_14) as accessory_type_14
		,max(accessory_type_15) as accessory_type_15
		,max(accessory_type_16) as accessory_type_16
		,max(accessory_type_17) as accessory_type_17
		,max(accessory_si_1) as accessory_si_1
		,max(accessory_si_2) as accessory_si_2
		,max(accessory_si_3) as accessory_si_3
		,max(accessory_si_4) as accessory_si_4
		,max(accessory_si_5) as accessory_si_5
		,max(accessory_si_6) as accessory_si_6
		,max(accessory_si_7) as accessory_si_7
		,max(accessory_si_8) as accessory_si_8
		,max(accessory_si_9) as accessory_si_9
		,max(accessory_si_10) as accessory_si_10
		,max(accessory_si_11) as accessory_si_11
		,max(accessory_si_12) as accessory_si_12
		,max(accessory_si_13) as accessory_si_13
		,max(accessory_si_14) as accessory_si_14
		,max(accessory_si_15) as accessory_si_15
		,max(accessory_si_16) as accessory_si_16
		,max(accessory_si_17) as accessory_si_17
		,MAX(accessory_type_cnt) AS accessory_type_cnt
		,MAX(accessory_si) AS accessory_si_total
FROM

(
SELECT	va.exposureCharacteristicsLocator,
		va.sum_insured AS accessory_sum_insured,
		va.accessory_type AS accessory_type,
		COUNT(1) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS accessory_type_cnt,
		SUM(va.sum_insured) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS accessory_si,
		'accessory_SI_' + CAST(RANK() OVER (PARTITION BY va.exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS accessorysisequence ,
		'accessory_type_' + CAST(RANK() OVER (PARTITION BY va.exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS accessorytypesequence
FROM	socotra.vehicle_accessories_group va WITH(NOLOCK)
) p
PIVOT
(SUM(accessory_sum_insured)
 FOR accessorysisequence IN 
		(accessory_SI_1,accessory_SI_2,accessory_SI_3,accessory_SI_4,accessory_SI_5,accessory_SI_6,accessory_SI_7,accessory_SI_8,accessory_SI_9,accessory_SI_10,accessory_SI_11,accessory_SI_12,accessory_SI_13,accessory_SI_14,accessory_SI_15,accessory_SI_16,accessory_SI_17)
) AS pvt

PIVOT
(MAX(accessory_type)
 FOR accessorytypesequence IN 
		(accessory_type_1,accessory_type_2,accessory_type_3,accessory_type_4,accessory_type_5,accessory_type_6,accessory_type_7,accessory_type_8,accessory_type_9,accessory_type_10,accessory_type_11,accessory_type_12,accessory_type_13,accessory_type_14,accessory_type_15,accessory_type_16,accessory_type_17)
) AS pvt2
GROUP BY
		pvt2.exposureCharacteristicsLocator


