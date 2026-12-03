

CREATE VIEW dbo.V_API_CSI_MAP_JOINS
 AS
SELECT 
	c.csd_name,
	c.csd_id,
	c.csd_system_label,
	c.csd_definition,
	dbo.uf_identifier_value(c.table_id,'$SYS_LBL') csd_table_name,
  	'MAP_'+dbo.uf_identifier_value(c.dimension_oid,'$SYS_LBL') friendly_mt_name,
	i.csi_name,
	i.csi_id,
	dbo.uf_identifier_value(i.table_id,'$SYS_LBL') csi_table_name,
	c.start_date,
	c.end_date
FROM
	v_api_csd AS c
	JOIN v_api_csi AS i
	ON   i.csd_id=c.csd_id
	AND  i.start_date <= getdate()
	AND  i.end_date  > getdate()	

