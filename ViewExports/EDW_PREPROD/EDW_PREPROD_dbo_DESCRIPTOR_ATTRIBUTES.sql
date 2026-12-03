
	CREATE VIEW [DESCRIPTOR_ATTRIBUTES] AS 
	(SELECT
		att.object_id,
		att.subject,
		att.class_id,
		att.start_date,
		att.end_date,
   		att.value_type,
		att.record_creation,
		att.record_termination,
		att.display_order,
		att.edit_level,
		att.value_id,
		att.pty,
		att.text_value,
		att.int_value,
		att.real_value_1,
		att.real_value_2,
		att.date_value_1,
		att.date_value_2,
		att.memo_value
	FROM
		attributet att
	WHERE att.value_type IN ('T','W','I','F','V','R','D','P','M')
	)

