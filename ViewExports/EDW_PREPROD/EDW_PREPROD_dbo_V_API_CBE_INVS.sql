

CREATE VIEW dbo.V_API_CBE_INVS
 AS
SELECT 
		dsc.subject cbe_id,
		dsc.int_value no_inv,
		dsc.start_date,
		dsc.end_date
	FROM
		attributet dsc
	WHERE 
		dsc.class_id   = '$NR_INVS'
	AND   dsc.start_date <= getdate()
	AND   dsc.end_date > getdate()

