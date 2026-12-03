
/*
Roles are treated as alias' on  mapping tables by KALIDO and external reporting tools
*/

/* 15/01/02 Friendly map table name */


CREATE VIEW dbo.V_API_MAP_TABLE_ROLES_ALL
AS
SELECT
	m.table_name,
      'MAP_'+dbo.uf_identifier_value_as_at(r.dimension_oid,
							 '$SYS_LBL',
				     			CASE WHEN m.end_date > convert(datetime,'9999-12-30',20) 
						  		THEN convert(datetime,'9999-12-30',20)
			           			ELSE m.end_date
				     			END) friendly_mt_name,
	m.table_id,
	r.default_name,
	r.sys_lbl,
	r.oid,
	r.dimension_default_name,
	r.dimension_oid,
	m.start_date,
	m.end_date
FROM
	v_api_map_tables_all m,
(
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
	wos_all roles,
	abos dim_role,
	wos_all dims
WHERE
	    roles.obj_typ	= '$ROLE'
	AND dim_role.c_wo = roles.oid
	AND dim_role.ass_typ = '$DIM_ROLE'
	AND dims.oid = dim_role.p_wo
	AND dims.obj_typ	= '$DIMENSION'
) r
WHERE   
   EXISTS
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
	AND cbe.obj_typ		= '$CBE'
	AND cbe_map.ass_typ	= '$MAP_COMP'
	AND cbe_map.p_wo 	= m.table_id
)

