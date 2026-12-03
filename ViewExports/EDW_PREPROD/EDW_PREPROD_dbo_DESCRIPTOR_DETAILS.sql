
	CREATE VIEW [DESCRIPTOR_DETAILS] AS ( 
		SELECT
		att.object_id OID,
		att.subject OBJ,
		att.class_id CLS,
		att.start_date DT_ON_OR_AFTER,
		att.end_date DT_BEFORE,
		att.start_date CLS_DT_ON_OR_AFTER,
		att.end_date CLS_DT_BEFORE,
   		CASE att.value_type
			WHEN 'T' THEN '$TEXT_IC'
			WHEN 'W' THEN '$PWD_IC'
			WHEN 'I' THEN '$COUNT_IC'
			WHEN 'F' THEN '$REAL_IC'
 			WHEN 'V' THEN '$CVF_IC'
			WHEN 'R' THEN '$RANGE_IC'
			WHEN 'D' THEN '$DATE_IC'
			WHEN 'P' THEN '$PERIOD_IC'
			WHEN 'M' THEN '$MEMO_IC'
   		ELSE
			'UNKNOWN'
   		END	TYPE,
		att.text_value TEXT_VAL,
		att.int_value INT_VAL,
		att.real_value_1 REAL_VAL1,
		att.real_value_2 REAL_VAL2,
		att.date_value_1 DATE_VAL1,
		att.date_value_2 DATE_VAL2,
		att.memo_value MEMO_VAL
		FROM
			attributet att
		WHERE att.value_type IN ('T','W','I','F','V','R','D','P','M')
		)

