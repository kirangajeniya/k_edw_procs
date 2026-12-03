

CREATE VIEW dbo.V_API_ATT_TABLE_ROLES AS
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
	v_api_att_tables m,
	v_api_roles r,
	wos_all cbe,
	abos cbe_map,
	abos cbe_dim
WHERE
	    cbe_dim.ass_typ='$CMP_DIM'
	AND cbe_dim.dt_on_or_after <= getdate()
	AND cbe_dim.dt_before  > getdate()
	AND r.dimension_oid=cbe_dim.p_wo
	AND cbe.oid=cbe_dim.c_wo
	AND cbe.obj_typ='$CBE'
	AND cbe_map.ass_typ='$CMP_ATT'
	AND cbe_map.dt_on_or_after <= getdate()
	AND cbe_map.dt_before  > getdate()
	AND cbe.oid=cbe_map.c_wo
	AND cbe_map.p_wo=m.table_id

