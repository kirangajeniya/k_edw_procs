

CREATE VIEW dbo.V_API_NR_RECS AS
	SELECT 
		att.subject 	oid,
		att.int_value nr_recs,
		att.start_date,
		att.end_date
	FROM
	      attributet att
	WHERE 
		att.class_id='$NR_RECS'
	AND	att.end_date > getdate()
	AND   att.start_date <= getdate()

