

/********************************************/
/*        v31  User Groups and Users        */
/********************************************/
/* 
Users And Groups
*/

CREATE VIEW dbo.V_API_USER_GROUPS_ALL AS
SELECT 
	SUBSTRING(user_group.default_name,0,30) group_name,
	user_group.oid group_id,
	SUBSTRING(Kalido_user.default_name,0,30) user_name,
	Kalido_user.oid user_id,
	SUBSTRING(user_code.user_code,0,30) user_code,
	cmp_grp.dt_on_or_after start_date,
	cmp_grp.dt_before end_date
FROM
	abos AS cmp_grp
	JOIN wos_all AS user_group
	ON   user_group.oid   = cmp_grp.p_wo
	JOIN wos_all Kalido_user 
	ON   kalido_user.oid  = cmp_grp.c_wo
	LEFT OUTER JOIN v_api_user_codes_all user_code
	ON   user_code.user_obj_id = kalido_user.oid
WHERE 
	cmp_grp.ass_typ  = '$__GRP_USR'

