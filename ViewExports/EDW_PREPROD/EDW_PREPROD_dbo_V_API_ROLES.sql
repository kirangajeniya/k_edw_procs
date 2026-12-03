

CREATE VIEW dbo.V_API_ROLES AS
SELECT
	roles.oid			oid,
	roles.default_name 	default_name,
	dbo.uf_identifier_value(roles.oid,'$SYS_LBL') sys_lbl,
	dims.oid			dimension_oid,
	dims.default_name 	dimension_default_name,
	dbo.uf_identifier_value(dims.oid,'$SYS_LBL') dimension_sys_lbl,
	roles.dt_on_or_after start_date,
	roles.dt_before end_date
FROM
	wos_all AS roles
	JOIN abos AS dim_role
	ON   dim_role.c_wo=roles.oid
	AND  dim_role.ass_typ = '$DIM_ROLE'
	JOIN wos_all AS dims
	ON   dims.oid=dim_role.p_wo
	AND  dims.obj_typ	= '$DIMENSION'
WHERE
	roles.obj_typ	= '$ROLE'
AND   roles.dt_on_or_after <= getdate()
AND   roles.dt_before > getdate()

