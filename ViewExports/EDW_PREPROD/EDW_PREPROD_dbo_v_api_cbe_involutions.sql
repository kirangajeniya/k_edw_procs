
CREATE VIEW dbo.v_api_cbe_involutions AS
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
	AND   dsc.start_date <= getdate()
	AND   dsc.end_date > getdate()
	AND   asstyp.object_id = dsc.subject
	AND	asstyp.entity_type = '$ASS_TYP'
	AND   asstyp.start_date <= getdate()
	AND   asstyp.end_date > getdate()
	AND   abcbe.object_id = asstyp.thing3
	AND   abcbe.thing1 = '$ABCBE'
	AND   abcbe.start_date <= getdate()
	AND   abcbe.end_date > getdate()

