
CREATE VIEW dbo.V_API_ATT_TABLE_ROLES_ALL AS
SELECT DISTINCT
	m.table_name,
	m.table_id,
	r.default_name,
	r.sys_lbl,
	r.oid,
	r.dimension_default_name,
	r.dimension_oid,
	m.start_date,
	m.end_date
FROM
	abos AS cbe_dim
	JOIN (
SELECT
	roles.oid			oid,
	roles.default_name 	default_name,
	dims.oid			dimension_oid,
	dims.default_name 	dimension_default_name,
	dbo.uf_identifier_value_as_at(roles.oid,
			 			'$SYS_LBL',
						CASE WHEN roles.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
						ELSE roles.dt_before
						END								    
				) sys_lbl,
	roles.dt_on_or_after start_date,
	roles.dt_before end_date
FROM
	wos_all_history roles,
	abos dim_role,
	wos_all dims
WHERE
	    roles.obj_typ	= '$ROLE'
	AND dim_role.c_wo = roles.oid
	AND dim_role.ass_typ = '$DIM_ROLE'
	AND dims.oid = dim_role.p_wo
	AND dims.obj_typ	= '$DIMENSION'
	) r
	ON   r.dimension_oid=cbe_dim.p_wo
	JOIN wos_all AS cbe
	ON   cbe.oid=cbe_dim.c_wo
	JOIN abos AS cbe_map
	ON   cbe_map.c_wo=cbe.oid
	JOIN v_api_att_tables_all AS m
	ON   m.table_id=cbe_map.p_wo
WHERE
	    cbe_dim.ass_typ='$CMP_DIM'
	AND cbe.obj_typ='$CBE'
	AND cbe_map.ass_typ='$CMP_ATT'

