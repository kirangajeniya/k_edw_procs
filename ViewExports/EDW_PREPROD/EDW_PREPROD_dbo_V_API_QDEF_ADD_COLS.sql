	

CREATE VIEW dbo.V_API_QDEF_ADD_COLS
 AS
SELECT 
	q.oid				oid,
	q.default_name		default_name,
	dbo.uf_identifier_value(q.oid,'$SYS_LBL') default_table_name,
	add_col.default_name	add_col_default_name,
	dbo.uf_identifier_value(add_col.oid,'$SYS_LBL') add_col_name,
	dbo.uf_property_of_class(add_col.oid,'$IFF_ROLE') pty,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all AS q
	JOIN abos AS a
	ON   a.p_wo = q.oid
	AND  a.ass_typ       = '$REP_OBJ'
	AND  a.dt_on_or_after <= getdate()
	AND  a.dt_before  >  getdate()	
	JOIN wos_all AS add_col
	ON   add_col.oid=a.c_wo
	AND  add_col.obj_typ = '$QD_COL'
	AND  add_col.dt_on_or_after <= getdate()
	AND  add_col.dt_before  >  getdate()	
WHERE
	q.obj_typ       = '$QDEF'
AND   q.dt_on_or_after <= getdate()
AND   q.dt_before > getdate()

