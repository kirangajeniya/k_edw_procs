
/* now the view*/


CREATE VIEW dbo.V_API_ACLS_AND_USERS_ALL
AS
SELECT 
	SUBSTRING(acl.default_name,0,30) acl_name,
	acl.oid acl_id,
	SUBSTRING(acl_member.default_name,0,30) acl_member_name,
	acl_member.oid acl_member_id,
	CASE cmp_acl.ass_typ
			WHEN '$CACL_RD' THEN 'Read'
			WHEN '$CACL_CI' THEN 'Create Instance'
			WHEN '$CACL_A'  THEN 'Amend'
			WHEN '$CACL_D'  THEN 'Delete'
	END  access_right,
	CASE cmp_acl.ass_typ
			WHEN '$CACL_RD' THEN 'RACL'
	ELSE 		'WACL' 
	END  access_type,
	SUBSTRING(user_code.user_code,0,30) user_code,
	cmp_acl.dt_on_or_after start_date,
	cmp_acl.dt_before end_date
FROM
	abos AS cmp_acl
	JOIN wos_all AS acl_member
	ON   acl_member.oid=cmp_acl.c_wo
	JOIN wos_all AS acl
	ON   acl.oid=cmp_acl.p_wo
	LEFT OUTER JOIN v_api_user_codes_all user_code
	ON acl_member.oid=user_code.user_obj_id
WHERE 
		cmp_acl.ass_typ IN ('$CACL_RD','$CACL_CI','$CACL_A','$CACL_D')
	AND 	acl.obj_typ='$ACL'

