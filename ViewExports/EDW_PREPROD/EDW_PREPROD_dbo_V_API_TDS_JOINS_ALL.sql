
/***********************************************/
/*	v40. Joins between tds and map tables  */
/***********************************************/
/*

Description:

Base data for joins

*/

/* 15/01/02 Friendly map table name */


CREATE VIEW dbo.V_API_TDS_JOINS_ALL 
AS
select /* joins from tds to map tables with no role */
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	c.map_table_name map_table_name,
      'MAP_'+dbo.uf_identifier_value_as_at(isnull(c.csd_id,c.dimension_oid),
							'$SYS_LBL',
							CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE t.end_date
							END) friendly_mt_name,
      'C_'+dbo.uf_identifier_value_as_at(c.cbe_id,
						     '$SYS_LBL',
						     CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          		     ELSE t.end_date
						     END) friendly_col_name,
       CASE t.role_id 
	  WHEN '$NO_ROLE'
	  THEN t.role_id
	 ELSE
	 (
	  SELECT r.sys_lbl 
	  FROM   v_api_map_table_roles AS r
	  WHERE  r.table_id=c.map_table_id
	  AND    r.oid=t.role_id
	  AND    r.start_date <= t.end_date
	  AND    r.end_date  > CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			           ELSE t.end_date
				     END	
	  )
	END role,
	c.map_table_id,
	c.cbe_id object_id,
	'$CBE' obj_typ,
	t.tds_id,
	t.tds_type,
	t.start_date,
	t.end_date
FROM 
	v_api_tran_datasets_cols_all AS t
	JOIN v_api_cbe_all AS c
	ON   c.cbe_id=t.object_id
UNION ALL
SELECT /* joins from tds to variant map tables with role */
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	dbo.uf_identifier_value_as_at(c.table_id,
						'$SYS_LBL',
						CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE t.end_date
						END) map_table_name,
      'MAP_'+dbo.uf_identifier_value_as_at(c.csd_id,
						       '$SYS_LBL',
							CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE t.end_date
							END) friendly_mt_name,
      'C_'+dbo.uf_identifier_value_as_at(c.csd_id,
							'$SYS_LBL',
						CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE t.end_date
						END) friendly_col_name,
	r.sys_lbl role,
	c.table_id,
	c.csi_id object_id,
	'$CSD' obj_typ,
	t.tds_id,
	t.tds_type,
	t.start_date,
	t.end_date
FROM 
	v_api_tran_datasets_cols_all AS t
	JOIN v_api_csi_all AS c
	ON   c.csd_id=t.object_id
	JOIN v_api_map_table_roles_all AS r
	ON   r.table_id=c.table_id
	AND  r.oid=t.role_id
UNION ALL
SELECT /* joins from tds to variant map tables with no role */ 
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	dbo.uf_identifier_value_as_at(c.table_id,
						'$SYS_LBL',
						CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE t.end_date
						END) map_table_name,
      'MAP_'+dbo.uf_identifier_value_as_at(c.csd_id,
							'$SYS_LBL',
							CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE t.end_date
							END) friendly_mt_name,
      'C_'+dbo.uf_identifier_value_as_at(c.csd_id,
						     '$SYS_LBL',
							CASE WHEN t.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE t.end_date
							END) friendly_col_name,
	'$NO_ROLE' role,
	c.table_id,
	c.csd_id object_id,
	'$CSD' obj_typ,
	t.tds_id,
	t.tds_type,
	t.start_date,
	t.end_date
FROM 
	v_api_tran_datasets_cols_all AS t
	JOIN v_api_csd_all AS	c
	ON   c.csd_id=t.object_id
WHERE
	t.role_id='$NO_ROLE'

