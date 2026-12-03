

CREATE VIEW dbo.V_API_MAP_TABLE_ROLES
 AS
SELECT
	m.table_name,
      'MAP_'+dbo.uf_identifier_value(r.dimension_oid,'$SYS_LBL') friendly_mt_name,
	m.table_id,
	r.default_name,
	r.sys_lbl,
	r.oid,
	r.dimension_default_name,
	r.dimension_oid,
	m.start_date,
	m.end_date
FROM
	v_api_map_tables m,
(
SELECT
	roles.oid			oid,
	roles.default_name 	default_name,
	dims.oid			dimension_oid,
	dims.default_name 	dimension_default_name,
	dbo.uf_identifier_value(roles.oid,'$SYS_LBL') sys_lbl,
	roles.dt_on_or_after start_date,
	roles.dt_before end_date
FROM
	wos_all roles,
	abos dim_role,
	wos_all dims
WHERE
	    roles.obj_typ	= '$ROLE'
	AND dim_role.c_wo = roles.oid
	AND dim_role.ass_typ = '$DIM_ROLE'
	AND dims.oid = dim_role.p_wo
	AND dims.obj_typ	= '$DIMENSION'
	AND dims.dt_before > getdate()
	AND dims.dt_on_or_after <= getdate()
) r
WHERE   
	r.start_date <= getdate()
AND 	r.end_date  > getdate()
AND EXISTS
(SELECT 'x'
 FROM    
	abos AS cbe_dim
	JOIN wos_all AS cbe
	ON   cbe.oid = cbe_dim.c_wo
	JOIN abos AS cbe_map
	ON   cbe_map.c_wo	= cbe.oid
WHERE
	    cbe_dim.p_wo	= r.dimension_oid
	AND cbe_dim.ass_typ	= '$CMP_DIM'
	AND cbe_dim.dt_on_or_after <= getdate()
	AND cbe_dim.dt_before  > getdate()
	AND cbe.obj_typ		= '$CBE'
	AND cbe_map.ass_typ	= '$MAP_COMP'
	AND cbe_map.p_wo 	= m.table_id
	AND cbe_map.dt_on_or_after <= getdate()
	AND cbe_map.dt_before  > getdate()
)

