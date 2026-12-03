
CREATE VIEW	socotra.v_transaction_vehicle_youngdriver
AS

SELECT	 pvt2.exposureCharacteristicsLocator
		,MAX([youngdriver_DOB_1]) AS youngdriver_DOB_1
		,MAX([youngdriver_DOB_2]) AS youngdriver_DOB_2
		,MAX([youngdriver_DOB_3]) AS youngdriver_DOB_3
		,MAX([youngdriver_DOB_4]) AS youngdriver_DOB_4
		,MAX([youngdriver_DOB_5]) AS youngdriver_DOB_5
		,MAX([youngdriver_DOB_6]) AS youngdriver_DOB_6
		,MAX([youngdriver_DOB_7]) AS youngdriver_DOB_7
		,MAX([youngdriver_DOB_8]) AS youngdriver_DOB_8
		,MAX([youngdriver_DOB_9]) AS youngdriver_DOB_9
		,MAX([youngdriver_DOB_10]) AS youngdriver_DOB_10
		,MAX([youngdriver_DOB_11]) AS youngdriver_DOB_11
		,MAX([youngdriver_DOB_12]) AS youngdriver_DOB_12
		,MAX([youngdriver_DOB_13]) AS youngdriver_DOB_13
		,MAX([youngdriver_DOB_14]) AS youngdriver_DOB_14
		,MAX([youngdriver_DOB_15]) AS youngdriver_DOB_15
		,MAX([youngdriver_DOB_16]) AS youngdriver_DOB_16
		,MAX([youngdriver_DOB_17]) AS youngdriver_DOB_17
		,MAX([youngdriver_AgeObtain_1]) AS youngdriver_AgeObtain_1
		,MAX([youngdriver_AgeObtain_2]) AS youngdriver_AgeObtain_2
		,MAX([youngdriver_AgeObtain_3]) AS youngdriver_AgeObtain_3
		,MAX([youngdriver_AgeObtain_4]) AS youngdriver_AgeObtain_4
		,MAX([youngdriver_AgeObtain_5]) AS youngdriver_AgeObtain_5
		,MAX([youngdriver_AgeObtain_6]) AS youngdriver_AgeObtain_6
		,MAX([youngdriver_AgeObtain_7]) AS youngdriver_AgeObtain_7
		,MAX([youngdriver_AgeObtain_8]) AS youngdriver_AgeObtain_8
		,MAX([youngdriver_AgeObtain_9]) AS youngdriver_AgeObtain_9
		,MAX([youngdriver_AgeObtain_10]) AS youngdriver_AgeObtain_10
		,MAX([youngdriver_AgeObtain_11]) AS youngdriver_AgeObtain_11
		,MAX([youngdriver_AgeObtain_12]) AS youngdriver_AgeObtain_12
		,MAX([youngdriver_AgeObtain_13]) AS youngdriver_AgeObtain_13
		,MAX([youngdriver_AgeObtain_14]) AS youngdriver_AgeObtain_14
		,MAX([youngdriver_AgeObtain_15]) AS youngdriver_AgeObtain_15
		,MAX([youngdriver_AgeObtain_16]) AS youngdriver_AgeObtain_16
		,MAX([youngdriver_AgeObtain_17]) AS youngdriver_AgeObtain_17
		,MAX(YoungDriver_DOB_cnt) AS youngdriver_cnt
FROM

(
SELECT	va.exposureCharacteristicsLocator,
		va.driver_dob AS youngdriver_dob,
		va.driver_age_licensed AS license_age,
		COUNT(1) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS youngdriver_dob_cnt,
		'youngdriver_DOB_' + CAST(RANK() OVER (PARTITION BY exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS youngdriver_DOB_sequence ,
		'youngdriver_AgeObtain_' + CAST(RANK() OVER (PARTITION BY exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS youngdriver_AgeObtain_sequence
FROM	socotra.vehicle_drivers_group va WITH(NOLOCK)
) p
PIVOT
(MAX(youngdriver_dob)
 FOR youngdriver_DOB_sequence IN 
		([youngdriver_DOB_1],[youngdriver_DOB_2],[youngdriver_DOB_3],[youngdriver_DOB_4],[youngdriver_DOB_5],[youngdriver_DOB_6],[youngdriver_DOB_7],[youngdriver_DOB_8],[youngdriver_DOB_9],[youngdriver_DOB_10],[youngdriver_DOB_11],[youngdriver_DOB_12],[youngdriver_DOB_13],[youngdriver_DOB_14],[youngdriver_DOB_15],[youngdriver_DOB_16],[youngdriver_DOB_17])
) AS pvt

PIVOT
(MAX(license_age)
 FOR youngdriver_AgeObtain_sequence IN 
		([youngdriver_AgeObtain_1],[youngdriver_AgeObtain_2],[youngdriver_AgeObtain_3],[youngdriver_AgeObtain_4],[youngdriver_AgeObtain_5],[youngdriver_AgeObtain_6],[youngdriver_AgeObtain_7],[youngdriver_AgeObtain_8],[youngdriver_AgeObtain_9],[youngdriver_AgeObtain_10],[youngdriver_AgeObtain_11],[youngdriver_AgeObtain_12],[youngdriver_AgeObtain_13],[youngdriver_AgeObtain_14],[youngdriver_AgeObtain_15],[youngdriver_AgeObtain_16],[youngdriver_AgeObtain_17])
) AS pvt2
GROUP BY
		pvt2.exposureCharacteristicsLocator


