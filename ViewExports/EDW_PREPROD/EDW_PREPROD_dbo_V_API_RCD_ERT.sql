

CREATE VIEW dbo.V_API_RCD_ERT AS
SELECT
	a.p_wo 		oid,
	e.oid		 ert,
	e.default_name 	ert_name,
	e.dt_on_or_after  start_date,
	e.dt_before		end_date
FROM 
	abos AS a
	JOIN wos_all AS e
	ON   e.oid = a.c_wo
	AND  e.dt_on_or_after <= getdate()
	AND  e.dt_before > getdate()
WHERE 
	a.ass_typ='$RCD_XRATE'
AND   a.dt_on_or_after <= getdate()
AND   a.dt_before  > getdate()	

