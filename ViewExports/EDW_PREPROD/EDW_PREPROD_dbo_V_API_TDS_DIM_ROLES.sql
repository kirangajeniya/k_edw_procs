
CREATE VIEW dbo.V_API_TDS_DIM_ROLES
 AS
SELECT DISTINCT /* dim objects with roles */
	v.map_table_description table_description,
	v.map_table_name collate latin1_general_cs_as map_table_name,
	v.column_name,
	v.attrib_name column_description,
	v.attrib_datatype column_type,
	dbo.uf_descriptor_value_string(v.cbe_id,'$DEFN') defn,
	a.oid role,
	a.default_name collate latin1_general_cs_as role_name,
	a.sys_lbl role_label,
	cs.c_wo csi_id,
	cbe_id object_id,	
	v.attrib_datatype datatype,
	v.attrib_id 	attrib_id,
	v.cbe_name 	collate latin1_general_cs_as cbe_name,
	v.dimension_name,
	v.dimension_oid,
      v.friendly_mt_name,
      v.friendly_col_name,
	'' tds_id,
	'' tds_type,
	v.start_date,
	v.end_date
FROM 
	v_api_map_table_columns v
	JOIN 
      (SELECT r.sys_lbl,r.oid,r.default_name,a.c_wo, r.start_date, r.end_date 
	 FROM   v_api_roles  r, abos a
	 WHERE  r.dimension_oid=a.p_wo
	 AND   a.ass_typ='$CMP_DIM') AS a
	ON a.c_wo=v.cbe_id
	AND  a.start_date <= getdate()
	AND  a.end_date  > getdate()	
	LEFT OUTER JOIN
		(SELECT * FROM abos 
		 WHERE ass_typ='$DRVN_CSI' 
		) cs
	ON  cs.p_wo=v.csd_id
	AND cs.dt_on_or_after <= getdate()
	AND cs.dt_before  > getdate()	

