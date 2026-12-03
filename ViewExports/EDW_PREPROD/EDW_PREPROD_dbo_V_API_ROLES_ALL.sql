

/*
Roles for each dimension
*/


CREATE VIEW dbo.V_API_ROLES_ALL AS /* dimensions*/
SELECT
	roles.oid			oid,
	roles.default_name 	default_name,
	dbo.uf_identifier_value_as_at(roles.oid,
						'$SYS_LBL',
						CASE WHEN roles.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          		ELSE roles.dt_before
						END) sys_lbl,
	dims.oid			dimension_oid,
	dims.default_name 	dimension_default_name,
	dbo.uf_identifier_value_as_at(dims.oid,
						'$SYS_LBL',
						CASE WHEN roles.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          		ELSE roles.dt_before
						END) dimension_sys_lbl,
	roles.dt_on_or_after start_date,
	roles.dt_before end_date
FROM
	wos_all_history AS roles
	JOIN abos AS dim_role
	ON   dim_role.c_wo=roles.oid
	AND  dim_role.ass_typ = '$DIM_ROLE'
	JOIN wos_all AS dims
	ON   dims.oid=dim_role.p_wo
	AND  dims.obj_typ	= '$DIMENSION'
WHERE
	roles.obj_typ	= '$ROLE'

