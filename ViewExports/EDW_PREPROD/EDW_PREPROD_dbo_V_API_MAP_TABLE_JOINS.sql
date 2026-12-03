


CREATE VIEW dbo.V_API_MAP_TABLE_JOINS
 AS
SELECT 	
	m.table_id,
	m.table_desc,
	m.table_default_name,
	m.table_name,
	m.map_table_status,
	j.table_id att_table_id,
	j.table_desc att_table_desc,
	j.table_name att_table_name,
	j.att_table_status att_table_status,
	v.attrib_name,
	v.system_label attrib_system_label,
	v.cbe_name,
	v.cbe_id,
	dbo.uf_identifier_value(v.cbe_id,'$SYS_LBL') cbe_system_label,
	v.attrib_datatype,
	v.attr_definition,
	v.attrib_id,
	m.start_date,
	m.end_date
FROM
	v_api_map_tables m
	JOIN abos AS mc
	ON   mc.p_wo=m.table_id
	AND  mc.dt_on_or_after <= getdate()
	AND  mc.dt_before  > getdate()	
	JOIN v_api_attributes AS v
	ON   v.cbe_id=mc.c_wo
	AND  v.start_date <= getdate()
	AND  v.end_date  > getdate()	
	JOIN v_api_att_tables AS j
	ON   j.table_id=v.table_id
	AND  j.start_date <= getdate()
	AND  j.end_date  > getdate()	
WHERE
	    mc.ass_typ='$MAP_COMP'

