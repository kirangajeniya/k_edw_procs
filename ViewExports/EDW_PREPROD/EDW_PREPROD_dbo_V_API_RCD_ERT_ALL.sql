

CREATE VIEW dbo.V_API_RCD_ERT_ALL
 AS /* if a measure is converted, what ert */
SELECT
	a.p_wo 		oid,
	e.oid		 ert,
	e.default_name 	ert_name,
	e.dt_on_or_after  start_date,
	e.dt_before		end_date
FROM 
	abos AS a
	JOIN wos_all_history AS e
	ON   e.oid = a.c_wo
WHERE 
	    a.ass_typ='$RCD_XRATE'

