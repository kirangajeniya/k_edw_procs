
/* Now for the main views */


CREATE VIEW dbo.V_API_QDEF_ALL
AS /* Query Definitions */
SELECT
	q.oid			oid,
	q.default_name		default_name,
	dbo.uf_identifier_value_as_at(q.oid,
						'$SYS_LBL',
					 	CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          	 	ELSE q.dt_before
					 	END) sys_lbl,
	dbo.uf_descriptor_value_string_as_at(q.oid,
							 '$DEFN',
					 		 CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  		 THEN convert(datetime,'9999-12-30',20)
			          	 		 ELSE q.dt_before
					 		 END) defn,	
	dbo.uf_property_of_class_as_at(q.oid,
						'$TIMELINE',
					 	CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          	 	ELSE q.dt_before
					 	END) historic_basis,
	ert.ert			default_ert_oid,
	ert.ert_name		default_ert_name,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all_history AS q
	JOIN v_api_rcd_ert_all AS ert
	ON   ert.oid = q.oid
WHERE
	    q.obj_typ='$QDEF'
UNION ALL
SELECT
	q.oid			oid,
	q.default_name		default_name,
	dbo.uf_identifier_value_as_at(q.oid,
					      '$SYS_LBL',
					 	CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          	 	ELSE q.dt_before
					 	END) sys_lbl,
	dbo.uf_descriptor_value_string_as_at(q.oid,
							 '$DEFN',
					 		 CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  		 THEN convert(datetime,'9999-12-30',20)
			          	 		 ELSE q.dt_before
					 		 END) defn,	
	dbo.uf_property_of_class_as_at(q.oid,
						 '$TIMELINE',
					 	 CASE WHEN q.dt_before > convert(datetime,'9999-12-30',20) 
						  	 THEN convert(datetime,'9999-12-30',20)
			          	 	 ELSE q.dt_before
					 	 END) historic_basis,
	NULL		default_ert_oid,
	NULL		default_ert_name,
	q.dt_on_or_after start_date,
	q.dt_before	 end_date
FROM
	wos_all_history q
WHERE
	    q.obj_typ='$QDEF'
	AND NOT EXISTS
	(SELECT NULL
	 FROM   v_api_rcd_ert_all ert
	 WHERE  ert.oid = q.oid
	)

