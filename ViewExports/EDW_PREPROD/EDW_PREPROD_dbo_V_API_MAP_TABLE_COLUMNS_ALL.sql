

/************************************************/
/*	v42. Extended Map table columns		*/
/************************************************/
/*

Description:

Base data for joins

*/
/* 15/01/02 Friendly map table name */

CREATE VIEW dbo.V_API_MAP_TABLE_COLUMNS_ALL 
AS 
SELECT DISTINCT /* distinct to remove the multiple CBE types */
	map.default_name map_table_description,
		CASE a.system_label
		     WHEN 'BE_NAME' THEN v.cbe_system_label
		ELSE a.system_label
	      END  column_name,
	a.attrib_name,
	v.map_table_name map_table_name,
	v.cbe_id,
	a.attrib_id,
	a.attrib_datatype,
	v.map_table_id,
	v.csd_id,
	v.cbe_name,
	v.dimension_name,
	v.dimension_oid,
-- KP      'MAP_'+isnull(csi1.csi_id,
-- KP      dbo.uf_identifier_value(v.dimension_oid,'$SYS_LBL')) friendly_mt_name,
	CASE isnull(csi1.csi_id,'NULL')
	 WHEN 'NULL' THEN 'MAP_'+dbo.uf_identifier_value_as_at(v.dimension_oid,
										'$SYS_LBL',
										CASE WHEN v.end_date > convert(datetime,'9999-12-30',20) 
											THEN convert(datetime,'9999-12-30',20)
			          						ELSE v.end_date
										END)
	 ELSE 'MAP_'+csi1.csi_id
        end  friendly_mt_name,
      'C_'+dbo.uf_identifier_value_as_at(v.cbe_id,
							'$SYS_LBL',
							CASE WHEN v.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE v.end_date
							END) friendly_col_name,
      csi1.csi_id,
	v.start_date,
	v.end_date
FROM
v_api_cbe_all AS v
JOIN v_api_attributes_all AS a
ON   a.cbe_id=v.cbe_id
JOIN wos_all AS map
ON   map.oid=v.map_table_id
LEFT OUTER JOIN v_api_csi_all AS csi1
ON   csi1.csd_id = v.csd_id

