
	CREATE VIEW [PROPERTY_ATTRIBUTES] AS 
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
		att.pty,
		att.text_value
	from attributet att
	WHERE VALUE_TYPE = 'Y')

