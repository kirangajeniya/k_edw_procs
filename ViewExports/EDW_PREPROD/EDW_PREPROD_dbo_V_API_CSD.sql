
CREATE VIEW dbo.V_API_CSD AS
SELECT
	csd.default_name	csd_name,
	csd.oid			csd_id,	
	dbo.uf_identifier_value(csd.oid,'$SYS_LBL') csd_system_label,
	map_abo.p_wo		table_id,
	dbo.uf_descriptor_value_string(csd.oid,'$DEFN') csd_definition,
	dbo.uf_getparentname('$CMP_DIM',csd.oid) dimension_name,
	dbo.uf_getparent('$CMP_DIM',csd.oid) dimension_oid,
	csd.dt_on_or_after start_date,
	csd.dt_before	 end_date
FROM
	wos_all csd 
	  LEFT OUTER JOIN
		(SELECT * FROM abos WHERE ass_typ='$MAP_COMP')  map_abo
   	  ON csd.oid = map_abo.c_wo
  	AND map_abo.dt_on_or_after <= getdate()
	AND map_abo.dt_before  > getdate()	
WHERE
	    csd.obj_typ='$CSD'
	AND csd.dt_on_or_after <= getdate()
	AND csd.dt_before > getdate()

