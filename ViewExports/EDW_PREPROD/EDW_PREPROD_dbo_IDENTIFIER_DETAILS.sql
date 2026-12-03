
	CREATE VIEW [IDENTIFIER_DETAILS] AS ( 
	SELECT 	
		att.object_id OID,
	  	att.class_id CLS,
		att.subject OBJ,
		att.value_id VAL,
		att.text_value VALUE,
		att.start_date DT_ON_OR_AFTER,
		att.end_date DT_BEFORE
	FROM  attributet att
	WHERE att.value_type = 'X')

