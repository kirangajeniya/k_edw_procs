

CREATE VIEW dbo.V_API_TDS_JOINS
AS
select /* joins from tds to map tables with no role */
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	c.map_table_name map_table_name,
      'MAP_'+dbo.uf_identifier_value(isnull(c.csd_id,c.dimension_oid),'$SYS_LBL') friendly_mt_name,
      'C_'+dbo.uf_identifier_value(c.cbe_id,'$SYS_LBL') friendly_col_name,
       CASE t.role_id 
	  WHEN '$NO_ROLE'
	  THEN t.role_id
	 ELSE
	 (
	  SELECT r.sys_lbl 
	  FROM   v_api_map_table_roles AS r
	  WHERE  r.table_id=c.map_table_id
	  AND    r.oid=t.role_id
	  AND    r.start_date <= getdate()
	  AND    r.end_date  > getdate()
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
	v_api_tran_datasets_cols AS t
	JOIN v_api_cbe AS c
	ON   c.cbe_id=t.object_id
	AND  c.start_date <= getdate()
	AND  c.end_date  > getdate()	
UNION ALL
SELECT /* joins from tds to variant map tables with role */
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	dbo.uf_identifier_value(c.table_id,'$SYS_LBL') map_table_name,
      'MAP_'+dbo.uf_identifier_value(c.csd_id,'$SYS_LBL') friendly_mt_name,
      'C_'+dbo.uf_identifier_value(c.csd_id,'$SYS_LBL') friendly_col_name,
	r.sys_lbl role,
	c.table_id,
	c.csi_id object_id,
	'$CSD' obj_typ,
	t.tds_id,
	t.tds_type,
	t.start_date,
	t.end_date
FROM 
	v_api_tran_datasets_cols AS t
	JOIN v_api_csi AS c
	ON   c.csd_id=t.object_id
	AND  c.start_date <= getdate()
	AND  c.end_date  > getdate()	
	JOIN v_api_map_table_roles AS r
	ON   r.table_id=c.table_id
	AND  r.oid=t.role_id
	AND  r.start_date <= getdate()
	AND  r.end_date  > getdate()	
UNION ALL
SELECT /* joins from tds to variant map tables with no role */ 
	case when t.tds_type = '$TDS_CUST' THEN t.custom_table collate database_default
	else t.system_label
	end tds_name,
	t.column_label,
	dbo.uf_identifier_value(c.table_id,'$SYS_LBL') map_table_name,
      'MAP_'+dbo.uf_identifier_value(c.csd_id,'$SYS_LBL') friendly_mt_name,
      'C_'+dbo.uf_identifier_value(c.csd_id,'$SYS_LBL') friendly_col_name,
	'$NO_ROLE' role,
	c.table_id,
	c.csd_id object_id,
	'$CSD' obj_typ,
	t.tds_id,
	t.tds_type,
	t.start_date,
	t.end_date
FROM 
	v_api_tran_datasets_cols AS t
	JOIN v_api_csd AS	c
	ON   c.csd_id=t.object_id
	AND  c.start_date <= getdate()
	AND  c.end_date  > getdate()	
WHERE
	t.role_id='$NO_ROLE'

