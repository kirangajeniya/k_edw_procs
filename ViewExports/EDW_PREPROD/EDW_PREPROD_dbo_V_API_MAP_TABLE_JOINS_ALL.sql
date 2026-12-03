
/***********************************************/
/*	v39. Joins between map and att tables  */
/***********************************************/
/*

Description:

Base data for joins

*/

CREATE VIEW dbo.V_API_MAP_TABLE_JOINS_ALL 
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
	dbo.uf_identifier_value_as_at(v.cbe_id,
						'$SYS_LBL',
						CASE WHEN m.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE m.end_date
						END) cbe_system_label,
	v.attrib_datatype,
	v.attr_definition,
	v.attrib_id,
	m.start_date,
	m.end_date
FROM
	v_api_map_tables_all m
	JOIN abos AS mc
	ON   mc.p_wo=m.table_id
	JOIN v_api_attributes_all AS v
	ON   v.cbe_id=mc.c_wo
	JOIN v_api_att_tables_all AS j
	ON   j.table_id=v.table_id
WHERE
	    mc.ass_typ='$MAP_COMP'

