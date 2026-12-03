
/* 8.1 KIR 10846 */
CREATE VIEW dbo.v_api_cbe_involutions_all AS
SELECT 
		abcbe.thing2 cbe_id,
		dsc.subject assoc_typ_id,
		dsc.int_value no_inv,
		dsc.start_date,
		dsc.end_date
	FROM
		attributet dsc,
		thingt asstyp,
		thingt abcbe
	WHERE 
		dsc.class_id   = '$NR_INVS'
	AND   asstyp.object_id = dsc.subject
	AND	asstyp.entity_type = '$ASS_TYP'
	AND   abcbe.object_id = asstyp.thing3
	AND   abcbe.thing1 = '$ABCBE'

