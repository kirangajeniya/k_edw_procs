
/* 15/01/02 Friendly map table name */

CREATE VIEW dbo.V_API_TDS_DIM_ALL
AS 
SELECT /* dim objects without roles */
	v.map_table_description table_description,
	v.map_table_name collate latin1_general_cs_as map_table_name,
	v.column_name,
	v.attrib_name column_description,
	v.attrib_datatype column_type,
	dbo.uf_descriptor_value_string_as_at(v.cbe_id,
							'$DEFN',
					  		CASE WHEN v.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          	  		ELSE v.end_date
					  		END) defn,
	'$NO_ROLE' role,
	'' collate latin1_general_cs_as role_name,
	'' role_label,
	'' csi_id,
	cbe_id object_id,
	v.attrib_datatype datatype,
	v.attrib_id 	attrib_id,
	v.cbe_name	collate latin1_general_cs_as cbe_name,
	v.dimension_name,
	v.dimension_oid,
      v.friendly_mt_name,
      v.friendly_col_name,
	'' tds_id,
	'' tds_type,
	v.start_date,
	v.end_date
FROM 
	v_api_map_table_columns_all v
WHERE	
	NOT EXISTS 	(SELECT 'x'
			FROM v_api_roles_all r,
			abos a
			WHERE v.cbe_id=a.c_wo
			AND r.dimension_oid=a.p_wo
			AND a.ass_typ='$CMP_DIM'
			)

