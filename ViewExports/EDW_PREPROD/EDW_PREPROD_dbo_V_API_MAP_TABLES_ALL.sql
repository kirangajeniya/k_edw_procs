
/********************************************/
/*       V26. Map Tables                    */
/********************************************/
/*

Description:

Information on Map Tables
*/


CREATE VIEW dbo.V_API_MAP_TABLES_ALL
 AS
SELECT 
	map_tbl.oid 		table_id,
	REPLACE(map_tbl.default_name,'Mapping Table - ','') table_desc,
	map_tbl.default_name 	table_default_name,
	dbo.uf_identifier_value_as_at(map_tbl.oid,
						'$SYS_LBL',
				     		CASE WHEN map_tbl.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			           		ELSE map_tbl.dt_before
				     		END) table_name,
	CASE map_tbl.status
		WHEN 352321538 THEN 'STRUCTURE_CHANGED'
		WHEN 352321537 THEN 'UP_TO_DATE'
	ELSE	'REBUILD_REQUIRED' 
	END   map_table_status,
	map_tbl.dt_on_or_after start_date,
	map_tbl.dt_before	 end_date
FROM 
	wos_all_history			map_tbl
WHERE
	    map_tbl.obj_typ='$MAPTBL'
	AND exists 	(SELECT 'x' /* extra validation to check if child object actually exists */
			FROM abos AS abo
			     JOIN wos_all AS w
			     ON   w.oid = abo.c_wo
			WHERE abo.ass_typ='$MAP_COMP'
			AND   abo.p_wo=map_tbl.oid
			)

