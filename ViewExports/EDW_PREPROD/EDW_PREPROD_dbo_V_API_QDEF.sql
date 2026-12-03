

CREATE VIEW dbo.V_API_QDEF
AS
SELECT
	q.oid			oid,
	q.default_name		default_name,
	dbo.uf_identifier_value(q.oid,'$SYS_LBL') sys_lbl,
	dbo.uf_descriptor_value_string(q.oid,'$DEFN') defn,	
	dbo.uf_property_of_class(q.oid,'$TIMELINE') historic_basis,
	ert.ert			default_ert_oid,
	ert.ert_name		default_ert_name,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all AS q
	JOIN v_api_rcd_ert AS ert
	ON   ert.oid = q.oid
WHERE
	    q.obj_typ='$QDEF'
AND   q.dt_on_or_after <= getdate()
AND   q.dt_before > getdate()
UNION ALL
SELECT
	q.oid			oid,
	q.default_name		default_name,
	dbo.uf_identifier_value(q.oid,'$SYS_LBL') sys_lbl,
	dbo.uf_descriptor_value_string(q.oid,'$DEFN') defn,	
	dbo.uf_property_of_class(q.oid,'$TIMELINE') historic_basis,
	NULL		default_ert_oid,
	NULL		default_ert_name,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all q
WHERE
	    q.obj_typ='$QDEF'
	AND NOT EXISTS
	(SELECT NULL
	 FROM   v_api_rcd_ert ert
	 WHERE  ert.oid = q.oid
	 AND    ert.start_date <= getdate()
	 AND    ert.end_date  > getdate()
      )

