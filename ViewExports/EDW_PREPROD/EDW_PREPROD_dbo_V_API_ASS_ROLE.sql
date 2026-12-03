

CREATE VIEW dbo.V_API_ASS_ROLE
 AS
SELECT
	rl.oid 		oid,
	rl.default_name default_name,
	a.p_wo		obj,
	rl.dt_on_or_after start_date,
	rl.dt_before	end_date
FROM
	abos AS a
	JOIN wos_all AS rl
	ON   rl.oid     = a.c_wo
	AND  rl.obj_typ = '$ROLE'
	AND  rl.dt_on_or_after <= getdate()
	AND  rl.dt_before > getdate()
WHERE
	    a.ass_typ  = '$ASS_ROLE'
	AND a.dt_on_or_after <= getdate()
	AND a.dt_before  > getdate()	

