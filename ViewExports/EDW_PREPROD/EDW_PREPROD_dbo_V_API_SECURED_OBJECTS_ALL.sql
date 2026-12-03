
/********************************************/
/*        v32 Objects secured by an ACL      */
/********************************************/
/* 
security views
*/


CREATE VIEW dbo.V_API_SECURED_OBJECTS_ALL
AS
SELECT 
	'RACL' access_type,
	obj.racl thing_acl,
	obj.default_name thing_name,
	obj.oid thing_object_id,
	obj.obj_typ thing_class,
	obj.dt_on_or_after start_date,
	obj.dt_before end_date
FROM
	wos_all obj
WHERE 
	obj.racl IS NOT NULL 
UNION
SELECT 
	'WACL' access_type,
	obj.wacl thing_acl,
	obj.default_name thing_name,
	obj.oid thing_object_id,
	obj.obj_typ thing_class,
	obj.dt_on_or_after start_date,
	obj.dt_before end_date
FROM
	wos_all obj
WHERE 
	obj.wacl IS NOT NULL

