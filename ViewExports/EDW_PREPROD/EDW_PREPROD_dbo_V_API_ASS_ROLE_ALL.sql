
CREATE VIEW dbo.V_API_ASS_ROLE_ALL
AS /* if a role is asigned to a column */
SELECT
	rl.oid 		oid,
	rl.default_name default_name,
	a.p_wo		obj,
	rl.dt_on_or_after start_date,
	rl.dt_before	end_date
FROM
	abos AS a
	JOIN wos_all_history AS rl
	ON   rl.oid     = a.c_wo
	AND  rl.obj_typ = '$ROLE'
WHERE
	    a.ass_typ  = '$ASS_ROLE'

