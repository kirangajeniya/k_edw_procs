
CREATE VIEW	socotra.v_transaction_vehicle_attachment
AS 

SELECT	 exposureCharacteristicsLocator
		,MAX(attachment_type_1) AS attachment_type_1
		,MAX(attachment_type_2) AS attachment_type_2
		,MAX(attachment_type_3) AS attachment_type_3
		,MAX(attachment_type_4) AS attachment_type_4
		,MAX(attachment_type_5) AS attachment_type_5
		,MAX(attachment_type_6) AS attachment_type_6
		,MAX(attachment_type_7) AS attachment_type_7
		,MAX(attachment_type_8) AS attachment_type_8
		,MAX(attachment_type_9) AS attachment_type_9
		,MAX(attachment_type_10) AS attachment_type_10
		,MAX(attachment_type_11) AS attachment_type_11
		,MAX(attachment_type_12) AS attachment_type_12
		,MAX(attachment_type_13) AS attachment_type_13
		,MAX(attachment_type_14) AS attachment_type_14
		,MAX(attachment_type_15) AS attachment_type_15
		,MAX(attachment_type_16) AS attachment_type_16
		,MAX(attachment_type_17) AS attachment_type_17
		,MAX(attachment_si_1) AS attachment_si_1
		,MAX(attachment_si_2) AS attachment_si_2
		,MAX(attachment_si_3) AS attachment_si_3
		,MAX(attachment_si_4) AS attachment_si_4
		,MAX(attachment_si_5) AS attachment_si_5
		,MAX(attachment_si_6) AS attachment_si_6
		,MAX(attachment_si_7) AS attachment_si_7
		,MAX(attachment_si_8) AS attachment_si_8
		,MAX(attachment_si_9) AS attachment_si_9
		,MAX(attachment_si_10) AS attachment_si_10
		,MAX(attachment_si_11) AS attachment_si_11
		,MAX(attachment_si_12) AS attachment_si_12
		,MAX(attachment_si_13) AS attachment_si_13
		,MAX(attachment_si_14) AS attachment_si_14
		,MAX(attachment_si_15) AS attachment_si_15
		,MAX(attachment_si_16) AS attachment_si_16
		,MAX(attachment_si_17) AS attachment_si_17
		,MAX(attachment_type_cnt) AS attachment_type_cnt
		,MAX(attachment_si) AS attachment_si_total
FROM

(
SELECT	va.exposureCharacteristicsLocator,
		va.sum_insured AS attachment_sum_insured,
		va.attachment_type AS attachment_type,
		COUNT(1) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS attachment_type_cnt,
		SUM(va.sum_insured) OVER (PARTITION BY va.exposureCharacteristicsLocator) AS attachment_si,
		'attachment_SI_' + CAST(RANK() OVER (PARTITION BY va.exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS attachmentsisequence ,
		'attachment_type_' + CAST(RANK() OVER (PARTITION BY va.exposureCharacteristicsLocator ORDER BY va.groupLocator) AS VARCHAR(3)) AS attachmenttypesequence
FROM	socotra.vehicle_attachments_group va WITH(NOLOCK)
) p
PIVOT
(SUM(attachment_sum_insured)
 FOR attachmentsisequence IN 
		(attachment_SI_1,attachment_SI_2,attachment_SI_3,attachment_SI_4,attachment_SI_5,attachment_SI_6,attachment_SI_7,attachment_SI_8,attachment_SI_9,attachment_SI_10,attachment_SI_11,attachment_SI_12,attachment_SI_13,attachment_SI_14,attachment_SI_15,attachment_SI_16,attachment_SI_17)
) AS pvt

PIVOT
(MAX(attachment_type)
 FOR attachmenttypesequence IN 
		(attachment_type_1,attachment_type_2,attachment_type_3,attachment_type_4,attachment_type_5,attachment_type_6,attachment_type_7,attachment_type_8,attachment_type_9,attachment_type_10,attachment_type_11,attachment_type_12,attachment_type_13,attachment_type_14,attachment_type_15,attachment_type_16,attachment_type_17)
) AS pvt2
GROUP BY
		exposureCharacteristicsLocator


