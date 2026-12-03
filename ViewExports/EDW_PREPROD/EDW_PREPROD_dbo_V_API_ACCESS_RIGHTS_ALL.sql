
/********************************************/
/*	v37. Rights on an object        */
/********************************************/
/*

Description:

states whether a user has rights to an object

*/

CREATE VIEW dbo.V_API_ACCESS_RIGHTS_ALL 
AS /* access rights*/
SELECT 
	users.oid user_oid,
	users.default_name user_name,
	s.p_wo acl_oid,
	secured_objects.default_name secured_object_name,
	secured_objects.oid secured_object_oid,
	s.ass_typ restriction_type,
	'' group_name,
	'' group_oid,
	users.dt_on_or_after start_date,
	users.dt_before end_date
FROM  abos AS s
	JOIN wos_all_history AS users
	ON   users.oid=s.c_wo
	JOIN wos_all AS secured_objects
	ON   secured_objects.wacl=s.p_wo
WHERE  
	s.ass_typ like '$CACL%'
	and users.oid NOT IN (SELECT c_wo from abos where p_wo='$CBE_GRP')
UNION ALL
SELECT 
	users.oid user_oid,
	users.default_name user_name,
	s.p_wo acl_oid,
	secured_objects.default_name secured_object_name,
	secured_objects.oid secured_object_oid,
	s.ass_typ restriction_type,
	user_groups.default_name group_name,
	user_groups.oid group_oid,
	users.dt_on_or_after start_date,
	users.dt_before end_date
FROM   
	abos AS s
	JOIN wos_all AS secured_objects
	ON   secured_objects.wacl=s.p_wo
	JOIN wos_all AS user_groups
	ON  user_groups.oid = s.c_wo
	JOIN abos AS via_group
	ON   via_group.p_wo=user_groups.oid
	JOIN wos_all_history AS users
	ON   users.oid=via_group.c_wo
WHERE  
	s.ass_typ like '$CACL%'
	and via_group.ass_typ='$__GRP_USR'

