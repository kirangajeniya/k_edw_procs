
	CREATE VIEW [NAMING_SCHEME_DETAILS] AS ( 
	SELECT 	
		att.class_id OID, 
		att.subject BE_OID, 
		att.text_value CODE, 
		att.start_date DT_ON_OR_AFTER, 
		att.end_date DT_BEFORE 
	FROM 
		thingt t,
		attributet att
	WHERE   
	      t.thing1 = '$NAM_SCM'
	AND   att.class_id = t.object_id)

