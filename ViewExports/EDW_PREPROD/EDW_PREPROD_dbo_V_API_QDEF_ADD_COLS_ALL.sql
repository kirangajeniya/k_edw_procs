


CREATE VIEW dbo.V_API_QDEF_ADD_COLS_ALL
AS /* Additional columns */
SELECT 
	q.oid				oid,
	q.default_name		default_name,
	dbo.uf_identifier_value_as_at(q.oid,
						'$SYS_LBL',
						CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						 	THEN convert(datetime,'9999-12-30',20)
			          		ELSE q.dt_before
						END) default_table_name,
	add_col.default_name	add_col_default_name,
	dbo.uf_identifier_value_as_at(add_col.oid,
						'$SYS_LBL',
						CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						 	THEN convert(datetime,'9999-12-30',20)
			          		ELSE q.dt_before
						END) add_col_name,
	dbo.uf_property_of_class_as_at(add_col.oid,
						 '$IFF_ROLE',
						CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						 	THEN convert(datetime,'9999-12-30',20)
			          		ELSE q.dt_before
						END) pty,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all_history AS q
	JOIN abos AS a
	ON   a.p_wo = q.oid
	AND  a.ass_typ       = '$REP_OBJ'
	JOIN wos_all AS add_col
	ON   add_col.oid=a.c_wo
	AND  add_col.obj_typ = '$QD_COL'
WHERE
	    q.obj_typ       = '$QDEF'

